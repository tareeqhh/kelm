pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Singleton {
    id: root

    readonly property string statePath: {
        const stateHome = Quickshell.env("XDG_STATE_HOME");
        const base = (stateHome && stateHome.length > 0)
            ? stateHome
            : (Quickshell.env("HOME") + "/.local/state");
        return base + "/kelm/launcher-state.json";
    }

    property int stateRevision: 0
    property var _desktopFileMap: ({})
    property bool _desktopIndexed: false

    readonly property var pinnedIds: stateData.pinned
    readonly property var hiddenIds: stateData.hidden
    readonly property var renamesMap: stateData.renames
    readonly property var frecencyMap: stateData.frecency

    function ensureDesktopIndex() {
        if (_desktopIndexed || desktopScanProc.running)
            return;
        desktopScanBuf = "";
        desktopScanProc.command = [
            "sh", "-c",
            "for d in \"${XDG_DATA_HOME:-$HOME/.local/share}/applications\" /usr/local/share/applications /usr/share/applications; do [ -d \"$d\" ] || continue; find \"$d\" -maxdepth 2 -type f -name \"*.desktop\" -printf \"%f\\n\" 2>/dev/null; done | sort -u"
        ];
        desktopScanProc.running = true;
    }

    function _persist() {
        stateRevision += 1;
        stateFile.writeAdapter();
    }

    function isPinned(appId) {
        return Array.isArray(stateData.pinned) && stateData.pinned.indexOf(appId) !== -1;
    }

    function isHidden(appId) {
        return Array.isArray(stateData.hidden) && stateData.hidden.indexOf(appId) !== -1;
    }

    function displayNameFor(entry) {
        if (!entry)
            return "";
        const custom = stateData.renames ? stateData.renames[entry.id] : "";
        return (custom && String(custom).trim().length > 0) ? String(custom).trim() : String(entry.name || entry.id || "");
    }

    function hasCustomName(appId) {
        return Boolean(stateData.renames && stateData.renames[appId] && String(stateData.renames[appId]).trim().length > 0);
    }

    function togglePin(appId) {
        const list = Array.isArray(stateData.pinned) ? stateData.pinned.slice() : [];
        const idx = list.indexOf(appId);
        if (idx !== -1) {
            list.splice(idx, 1);
            stateData.pinned = list;
            _persist();
            ActionReceipt.show("Unpinned", "info");
            return false;
        }
        list.push(appId);
        stateData.pinned = list;
        _persist();
        ActionReceipt.show("Pinned", "accent");
        return true;
    }

    function movePin(appId, delta) {
        const list = Array.isArray(stateData.pinned) ? stateData.pinned.slice() : [];
        const idx = list.indexOf(appId);
        if (idx === -1)
            return false;
        const nextIdx = idx + delta;
        if (nextIdx < 0 || nextIdx >= list.length)
            return false;
        const tmp = list[nextIdx];
        list[nextIdx] = list[idx];
        list[idx] = tmp;
        stateData.pinned = list;
        _persist();
        return true;
    }

    function setRename(appId, customName) {
        const clean = String(customName || "").trim();
        const copy = Object.assign({}, stateData.renames || {});
        if (clean.length === 0)
            delete copy[appId];
        else
            copy[appId] = clean;
        stateData.renames = copy;
        _persist();
        ActionReceipt.show(clean.length > 0 ? "Renamed" : "Name reset", "info");
    }

    function setHidden(appId, hideFlag) {
        const list = Array.isArray(stateData.hidden) ? stateData.hidden.slice() : [];
        const idx = list.indexOf(appId);
        if (hideFlag && idx === -1) {
            list.push(appId);
            stateData.hidden = list;
            // Also unpin if hidden
            if (isPinned(appId)) {
                const pl = stateData.pinned.slice();
                const pi = pl.indexOf(appId);
                if (pi !== -1) {
                    pl.splice(pi, 1);
                    stateData.pinned = pl;
                }
            }
            _persist();
            ActionReceipt.show("App hidden", "info");
        } else if (!hideFlag && idx !== -1) {
            list.splice(idx, 1);
            stateData.hidden = list;
            _persist();
            ActionReceipt.show("App restored", "ok");
        }
    }

    function unhideAll() {
        stateData.hidden = [];
        _persist();
        ActionReceipt.show("Hidden apps restored", "ok");
    }

    // 7-day exponential decay frecency
    function frecencyScore(appId) {
        const rec = stateData.frecency ? stateData.frecency[appId] : null;
        if (!rec)
            return 0;
        const score = Number(rec.score) || 0;
        const last = Number(rec.last) || 0;
        const elapsed = Math.max(0, Date.now() - last);
        const halfLifeMs = 7 * 24 * 60 * 60 * 1000;
        return score * Math.pow(0.5, elapsed / halfLifeMs);
    }

    function recordLaunch(appId) {
        if (!appId)
            return;
        const copy = Object.assign({}, stateData.frecency || {});
        const decayed = frecencyScore(appId);
        copy[appId] = {
            score: Math.round((decayed + 1.0) * 1000) / 1000,
            last: Date.now()
        };
        stateData.frecency = copy;
        _persist();
    }

    function scoreText(queryLower, targetText) {
        const t = String(targetText || "").toLowerCase();
        if (!t || !queryLower)
            return 0;
        if (t === queryLower)
            return 100;
        if (t.indexOf(queryLower) === 0)
            return 90;
        // Word-boundary prefix
        const words = t.split(/[\s\-_.\/]+/);
        for (let i = 0; i < words.length; ++i) {
            if (words[i].indexOf(queryLower) === 0)
                return 80;
        }
        if (t.indexOf(queryLower) !== -1)
            return 70;
        // Fuzzy subsequence with gap penalty
        let qi = 0;
        let gaps = 0;
        let lastMatch = -1;
        for (let ti = 0; ti < t.length && qi < queryLower.length; ++ti) {
            if (t[ti] === queryLower[qi]) {
                if (lastMatch !== -1 && ti > lastMatch + 1)
                    gaps += (ti - lastMatch - 1);
                lastMatch = ti;
                qi += 1;
            }
        }
        if (qi === queryLower.length)
            return Math.max(1, 40 - gaps);
        return 0;
    }

    function scoreEntry(queryLower, entry) {
        const disp = displayNameFor(entry);
        const nameScore = scoreText(queryLower, disp);
        if (nameScore >= 70)
            return nameScore;

        const origScore = scoreText(queryLower, entry.name);
        let best = Math.max(nameScore, origScore);

        const metaParts = [
            String(entry.genericName || ""),
            String(entry.id || ""),
            String(entry.comment || ""),
            Array.isArray(entry.keywords) ? entry.keywords.join(" ") : ""
        ];
        const metaBlob = metaParts.join(" ").toLowerCase();
        if (metaBlob.indexOf(queryLower) !== -1)
            best = Math.max(best, 50);

        return best;
    }

    function _cleanCommandTokens(rawCmd) {
        const out = [];
        if (!rawCmd || rawCmd.length === 0)
            return out;
        const fieldRe = /^%[fFuUdDnNickvm]$/;
        for (let i = 0; i < rawCmd.length; ++i) {
            let tok = String(rawCmd[i] || "");
            if (fieldRe.test(tok))
                continue;
            tok = tok.replace(/%[fFuUdDnNickvm]/g, "").trim();
            if (tok.length > 0)
                out.push(tok);
        }
        return out;
    }

    function resolveDesktopId(rawId) {
        const id = String(rawId || "").trim();
        if (!id)
            return "";
        if (_desktopIndexed) {
            if (_desktopFileMap[id])
                return id;
            if (_desktopFileMap[id + ".desktop"])
                return id + ".desktop";
        }
        return id.endsWith(".desktop") ? id : (id + ".desktop");
    }

    function _execUwsm(argv, workingDir) {
        const wd = String(workingDir || "").trim();
        if (wd.length > 0) {
            Quickshell.execDetached({
                command: argv,
                workingDirectory: wd
            });
        } else {
            Quickshell.execDetached(argv);
        }
    }

    // Strictly spawns via uwsm-app -- (never uses DesktopEntry launch methods)
    function launchApp(entry) {
        if (!entry)
            return false;
        const id = String(entry.id || "");
        const wd = String(entry.workingDirectory || "").trim();
        const cleaned = _cleanCommandTokens(entry.command);

        if (entry.runInTerminal) {
            const cmd = cleaned.length > 0 ? cleaned : [id];
            const termArgv = ["uwsm-app", "--", "kitty", "-e"].concat(cmd);
            _execUwsm(termArgv, wd);
        } else {
            const resolved = resolveDesktopId(id);
            if (_desktopIndexed && !_desktopFileMap[resolved] && cleaned.length > 0) {
                _execUwsm(["uwsm-app", "--"].concat(cleaned), wd);
            } else if (resolved.length > 0) {
                _execUwsm(["uwsm-app", "--", resolved], wd);
            } else if (cleaned.length > 0) {
                _execUwsm(["uwsm-app", "--"].concat(cleaned), wd);
            } else {
                _execUwsm(["uwsm-app", "--", "gtk-launch", id], wd);
            }
        }

        recordLaunch(id);
        return true;
    }

    function runShellCommand(cmdText, inTerminal) {
        const cmd = String(cmdText || "").trim();
        if (!cmd)
            return false;
        if (inTerminal) {
            Quickshell.execDetached(["uwsm-app", "--", "kitty", "--hold", "sh", "-c", cmd]);
        } else {
            Quickshell.execDetached(["uwsm-app", "--", "/bin/sh", "-c", cmd]);
        }
        return true;
    }

    property string desktopScanBuf: ""
    Process {
        id: desktopScanProc
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => { root.desktopScanBuf += data; }
        }
        onExited: (code, status) => {
            const map = {};
            const lines = String(root.desktopScanBuf || "").split("\n");
            for (let i = 0; i < lines.length; ++i) {
                const f = lines[i].trim();
                if (f.length > 0)
                    map[f] = true;
            }
            root._desktopFileMap = map;
            root._desktopIndexed = true;
        }
    }

    FileView {
        id: stateFile
        path: root.statePath
        watchChanges: false
        blockLoading: true
        atomicWrites: true
        printErrors: false

        adapter: JsonAdapter {
            id: stateData
            property var pinned: []
            property var hidden: []
            property var renames: ({})
            property var frecency: ({})
        }
    }
}
