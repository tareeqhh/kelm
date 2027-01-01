pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Singleton {
    id: root

    property var items: []
    property bool loading: false
    property string prevWindowAddr: ""
    property string prevWindowClass: ""

    // Private $XDG_RUNTIME_DIR/kelm/clip-preview (0700, never /tmp, deleted on row change/close)
    property string previewPath: ""
    property string previewForId: ""
    property bool previewSupported: true
    property string previewNote: ""
    property int _previewSeq: 0
    property string _pendingPreviewId: ""
    property string _pendingPreviewMime: ""
    property string _pasteAddr: ""
    property string _pasteClass: ""

    readonly property string runtimePreviewDir: {
        const rt = Quickshell.env("XDG_RUNTIME_DIR");
        const base = (rt && rt.length > 0) ? rt : (Quickshell.env("HOME") + "/.cache");
        return base + "/kelm";
    }

    function capturePreviousWindow() {
        prevWindowAddr = "";
        prevWindowClass = "";
        activeWinBuf = "";
        activeWinProc.running = false;
        activeWinProc.command = ["hyprctl", "activewindow", "-j"];
        activeWinProc.running = true;
    }

    function refresh() {
        if (listProc.running)
            listProc.running = false;
        loading = true;
        listBuf = "";
        listProc.command = ["sh", "-c", "cliphist list 2>/dev/null | head -n 200"];
        listProc.running = true;
    }

    function _parseItems(raw) {
        const out = [];
        const lines = String(raw || "").split("\n");
        const idRe = /^\d+$/;
        const binRe = /^\[\[\s*binary data\s+([^\]]+)\]\]$/i;
        const hexRe = /^#([0-9A-Fa-f]{3}|[0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$/;

        for (let i = 0; i < lines.length; ++i) {
            const line = lines[i];
            if (!line || line.length === 0)
                continue;
            const tab = line.indexOf("\t");
            if (tab <= 0)
                continue;
            const id = line.slice(0, tab).trim();
            if (!idRe.test(id))
                continue;
            const body = line.slice(tab + 1);
            const clean = body.replace(/[\r\n\t]+/g, " ").trim();
            const bm = binRe.exec(clean);

            if (bm) {
                const meta = bm[1].trim();
                const lower = meta.toLowerCase();
                let fmt = "BINARY";
                let mime = "";
                let qtDecodable = false;
                if (lower.indexOf("png") !== -1) {
                    fmt = "PNG"; mime = "image/png"; qtDecodable = true;
                } else if (lower.indexOf("jpg") !== -1 || lower.indexOf("jpeg") !== -1) {
                    fmt = "JPEG"; mime = "image/jpeg"; qtDecodable = true;
                } else if (lower.indexOf("bmp") !== -1) {
                    fmt = "BMP"; mime = "image/bmp"; qtDecodable = true;
                } else if (lower.indexOf("gif") !== -1) {
                    fmt = "GIF"; mime = "image/gif"; qtDecodable = true;
                } else if (lower.indexOf("webp") !== -1) {
                    fmt = "WEBP"; mime = "image/webp"; qtDecodable = false;
                } else if (lower.indexOf("svg") !== -1) {
                    fmt = "SVG"; mime = "image/svg+xml"; qtDecodable = false;
                }
                const dimMatch = /(\d+\s*x\s*\d+)/i.exec(meta);
                const dims = dimMatch ? dimMatch[1].replace(/\s+/g, "") : "";
                const label = mime.length > 0
                    ? ("Image · " + fmt + (dims.length > 0 ? (" · " + dims) : ""))
                    : ("Binary · " + meta);
                out.push({
                    id: id,
                    preview: label,
                    searchText: (label + " " + meta + " image").toLowerCase(),
                    isImage: mime.length > 0,
                    qtDecodable: qtDecodable,
                    mime: mime,
                    format: fmt,
                    dims: dims,
                    meta: meta,
                    isColor: false,
                    hexColor: ""
                });
            } else {
                const isHex = hexRe.test(clean);
                out.push({
                    id: id,
                    preview: clean.length > 0 ? clean : "(whitespace)",
                    searchText: clean.toLowerCase(),
                    isImage: false,
                    qtDecodable: false,
                    mime: "",
                    format: "",
                    dims: "",
                    meta: "",
                    isColor: isHex,
                    hexColor: isHex ? clean.toUpperCase() : ""
                });
            }
        }
        return out;
    }

    function requestPreview(entry) {
        previewDebounce.stop();
        if (!entry || !entry.isImage || !/^\d+$/.test(String(entry.id || ""))) {
            clearPreview();
            return;
        }
        if (previewForId === entry.id && previewPath.length > 0)
            return;

        clearPreview();
        previewForId = entry.id;

        if (!entry.qtDecodable) {
            previewSupported = false;
            previewNote = entry.format + " preview skipped (native PNG/JPEG only)";
            return;
        }

        previewSupported = true;
        previewNote = "Decoding preview...";
        _pendingPreviewId = entry.id;
        _pendingPreviewMime = entry.mime;
        previewDebounce.restart();
    }

    function clearPreview() {
        previewDebounce.stop();
        if (decodePreviewProc.running)
            decodePreviewProc.running = false;
        previewPath = "";
        previewForId = "";
        previewSupported = true;
        previewNote = "";
        _pendingPreviewId = "";
        _pendingPreviewMime = "";
        Quickshell.execDetached([
            "sh", "-c",
            "rm -f \"$1\"/clip-preview* 2>/dev/null || true",
            "_", root.runtimePreviewDir
        ]);
    }

    function copyItem(entry, pasteAfter) {
        if (!entry || !/^\d+$/.test(String(entry.id || "")))
            return;
        const id = String(entry.id);
        const mime = entry.isImage ? String(entry.mime || "") : "";
        _pasteAddr = pasteAfter ? prevWindowAddr : "";
        _pasteClass = pasteAfter ? prevWindowClass : "";

        if (copyProc.running)
            copyProc.running = false;
        copyProc.pasteAfter = Boolean(pasteAfter);
        copyProc.command = [
            "sh", "-c",
            "id=\"$1\"; mime=\"$2\"; if [ -n \"$mime\" ]; then cliphist decode \"$id\" | wl-copy --type \"$mime\"; else cliphist decode \"$id\" | wl-copy; fi",
            "_", id, mime
        ];
        copyProc.running = true;

        if (pasteAfter) {
            ModalController.close("clip-paste");
            ActionReceipt.show("Pasted", "accent");
        } else {
            ModalController.close("clip-copy");
            ActionReceipt.show("Copied", "accent");
        }
    }

    function deleteItem(entry) {
        if (!entry || !/^\d+$/.test(String(entry.id || "")))
            return;
        const id = String(entry.id);
        if (previewForId === id)
            clearPreview();
        // Strictly via stdin (never positional argv)
        Quickshell.execDetached([
            "sh", "-c",
            "printf \"%s\\n\" \"$1\" | cliphist delete",
            "_", id
        ]);
        const next = [];
        for (let i = 0; i < items.length; ++i) {
            if (items[i].id !== id)
                next.push(items[i]);
        }
        items = next;
        ActionReceipt.show("Clip deleted", "info");
    }

    function wipeAll() {
        clearPreview();
        Quickshell.execDetached(["sh", "-c", "cliphist wipe && wl-copy --clear"]);
        items = [];
        ActionReceipt.show("Clipboard cleared", "warn");
    }

    function _isTerminalClass(cls) {
        const c = String(cls || "").toLowerCase();
        return c === "kitty" || c === "alacritty" || c === "foot" || c === "org.wezfurlong.wezterm";
    }

    Timer {
        id: previewDebounce
        interval: 120
        repeat: false
        running: false
        onTriggered: {
            if (!root._pendingPreviewId || root._pendingPreviewId.length === 0)
                return;
            root._previewSeq += 1;
            const outPath = root.runtimePreviewDir + "/clip-preview-" + root._previewSeq;
            decodePreviewProc.targetPath = outPath;
            decodePreviewProc.targetId = root._pendingPreviewId;
            decodePreviewProc.command = [
                "sh", "-c",
                "dir=\"$1\"; out=\"$2\"; id=\"$3\"; mkdir -p \"$dir\" && chmod 700 \"$dir\" && rm -f \"$dir\"/clip-preview* && cliphist decode \"$id\" > \"$out\" && chmod 600 \"$out\"",
                "_", root.runtimePreviewDir, outPath, root._pendingPreviewId
            ];
            decodePreviewProc.running = true;
        }
    }

    Timer {
        id: pasteTimer
        interval: 110
        repeat: false
        running: false
        onTriggered: {
            const addr = root._pasteAddr;
            const mods = root._isTerminalClass(root._pasteClass) ? "CTRL SHIFT" : "CTRL";
            if (addr && addr.length > 0) {
                Quickshell.execDetached([
                    "sh", "-c",
                    "hyprctl dispatch focuswindow \"address:$1\" >/dev/null 2>&1; hyprctl dispatch sendshortcut \"$2, V, address:$1\" >/dev/null 2>&1 || true",
                    "_", addr, mods
                ]);
            } else {
                Quickshell.execDetached([
                    "hyprctl", "dispatch", "sendshortcut", mods + ", V, activewindow"
                ]);
            }
        }
    }

    property string listBuf: ""
    Process {
        id: listProc
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => { root.listBuf += data; }
        }
        onExited: (code, status) => {
            root.items = root._parseItems(root.listBuf);
            root.loading = false;
        }
    }

    property string activeWinBuf: ""
    Process {
        id: activeWinProc
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => { root.activeWinBuf += data; }
        }
        onExited: (code, status) => {
            try {
                const obj = JSON.parse(root.activeWinBuf || "{}");
                root.prevWindowAddr = String(obj.address || "");
                root.prevWindowClass = String(obj["class"] || "");
            } catch (e) {
                root.prevWindowAddr = "";
                root.prevWindowClass = "";
            }
        }
    }

    Process {
        id: decodePreviewProc
        property string targetPath: ""
        property string targetId: ""
        onExited: (code, status) => {
            if (code === 0 && root.previewForId === targetId) {
                root.previewPath = "file://" + targetPath;
                root.previewNote = "";
            } else if (root.previewForId === targetId) {
                root.previewPath = "";
                root.previewNote = "Preview unavailable";
            }
        }
    }

    Process {
        id: copyProc
        property bool pasteAfter: false
        onExited: (code, status) => {
            if (code === 0 && pasteAfter) {
                pasteTimer.restart();
            }
        }
    }
}
