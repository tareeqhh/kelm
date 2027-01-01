import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

Item {
    id: root

    property bool isCompactHost: true
    property string initialMode: "apps"

    // Active mode: apps | kelm | bar | cat | cursor | theme | clip | walls | files | windows | run | web | symbols | actions
    property string mode: "apps"
    property string query: ""
    property int selectedIndex: 0
    property bool showingContextMenu: false
    property var contextEntry: null
    property bool renamingApp: false
    property bool reorderPinMode: false
    property bool confirmClipWipe: false

    // External async data caches (fetched strictly on-demand, zero idle polling)
    property var fileResults: []
    property bool fileSearchBusy: false
    property var windowResults: []
    property bool windowListBusy: false

    readonly property int rowHeight: isCompactHost ? 38 : 40
    readonly property int fontSizePrimary: isCompactHost ? 13 : 14
    readonly property int fontSizeSecondary: isCompactHost ? 11 : 12

    readonly property var themePresets: [
        { id: "silver", label: "Silver",  hex: "#D4D4D8", subtitle: "Default neutral silver" },
        { id: "ice",    label: "Ice",     hex: "#80A8F8", subtitle: "Cool slate blue" },
        { id: "lime",   label: "Lime",    hex: "#B4D45C", subtitle: "Muted botanical lime" },
        { id: "brass",  label: "Brass",   hex: "#C9A86A", subtitle: "Warm satin brass" },
        { id: "teal",   label: "Teal",    hex: "#6FA8B8", subtitle: "Subdued mineral teal" },
        { id: "violet", label: "Violet",  hex: "#A78BFA", subtitle: "Soft obsidian violet" }
    ]

    readonly property var keywordRegistry: [
        {
            id: "bar",
            label: "Bar Style",
            subtitle: "Switch pluggable top bar with schematic previews",
            triggers: ["bar", "style"],
            icon: Icons.panelTop,
            stateFn: function() { return BarRegistry.descriptorFor(BarState.barStyle).label; }
        },
        {
            id: "clip",
            label: "Clipboard",
            subtitle: "Search, preview, paste, or delete clipboard history",
            triggers: ["clip", "clipboard"],
            icon: Icons.clipboardList,
            stateFn: function() { return ClipboardService.items.length > 0 ? (ClipboardService.items.length + " items") : "cliphist"; }
        },
        {
            id: "cursor",
            label: "Cursor",
            subtitle: "Switch XCursor theme and size across Hyprland & GTK",
            triggers: ["cursor", "cursors"],
            icon: Icons.mousePointer2,
            stateFn: function() { return CursorService.activeTheme + " · " + CursorService.activeSize + "px"; }
        },
        {
            id: "theme",
            label: "Theme Accent",
            subtitle: "Apply static presets, custom #RRGGBB, or rollback",
            triggers: ["theme", "accent"],
            icon: Icons.palette,
            stateFn: function() { return Theme.accentName; }
        },
        {
            id: "cat",
            label: "Waycat",
            subtitle: "Toggle reactive hover/music vs always-running mode",
            triggers: ["cat", "waycat"],
            icon: Icons.cat,
            stateFn: function() { return BarState.waycatMode === "always" ? "Always" : "Reactive"; }
        },
        {
            id: "walls",
            label: "Wallpapers",
            subtitle: "Wallpaper Island Carousel (Chat 6 skwd-walld hook)",
            triggers: ["walls", "wall", "wallpaper"],
            icon: Icons.image,
            stateFn: function() { return "Chat 6"; }
        }
    ]

    readonly property var emojiCatalog: [
        "😀","😁","😂","🤣","😊","😉","😍","🥰","😎","🤩",
        "🤔","🤨","😐","😑","🙄","😏","😌","😴","🤤","🤯",
        "🥳","😤","😠","😭","🥺","😱","😬","🫡","🫠","🤝",
        "👍","👎","👏","🙌","🙏","✌️","🤞","🫶","💪","👀",
        "🔥","✨","⚡","💥","💯","🎯","🚀","🎉","🏆","💎",
        "❤️","🖤","🤍","💜","💙","💚","💛","🧡","💔","⭐",
        "🌙","☀️","☁️","🌧️","❄️","🌊","🌿","🌸","🐱","🦊",
        "💻","⌨️","🖥️","📱","🎧","🎮","📷","🔧","🔒","📌",
        "→","←","↑","↓","↔","↵","⌘","⌥","⇧","⌃",
        "•","·","—","…","✓","✕","⚠","★","◆","●"
    ]

    readonly property var webBangs: [
        { key: "g",   name: "Google",     url: "https://www.google.com/search?q=" },
        { key: "ddg", name: "DuckDuckGo", url: "https://duckduckgo.com/?q=" },
        { key: "yt",  name: "YouTube",    url: "https://www.youtube.com/results?search_query=" },
        { key: "gh",  name: "GitHub",     url: "https://github.com/search?q=" },
        { key: "aw",  name: "Arch Wiki",  url: "https://wiki.archlinux.org/index.php?search=" },
        { key: "pkg", name: "Arch Pkgs",  url: "https://archlinux.org/packages/?q=" }
    ]

    readonly property var modeMeta: {
        const map = {
            apps:    { badge: "",        icon: Icons.search,        placeholder: "Search..." },
            kelm:    { badge: "Kelm",    icon: Icons.sparkles,      placeholder: "Filter kelm modules..." },
            bar:     { badge: "Bar",     icon: Icons.panelTop,      placeholder: "Filter bar styles..." },
            cat:     { badge: "Waycat",  icon: Icons.cat,           placeholder: "Select Waycat mode..." },
            cursor:  { badge: "Cursor",  icon: Icons.mousePointer2, placeholder: "Filter cursors..." },
            theme:   { badge: "Theme",   icon: Icons.palette,       placeholder: "Preset or #RRGGBB..." },
            clip:    { badge: "Clip",    icon: Icons.clipboardList, placeholder: "Filter clipboard..." },
            walls:   { badge: "Walls",   icon: Icons.image,         placeholder: "Wallpapers..." },
            files:   { badge: "Files",   icon: Icons.folder,        placeholder: "Search home files..." },
            windows: { badge: "Windows", icon: Icons.appWindow,     placeholder: "Focus window..." },
            run:     { badge: "Run",     icon: Icons.terminal,      placeholder: "Run command via UWSM..." },
            web:     { badge: "Web",     icon: Icons.globe,         placeholder: "Search the web (g, yt, gh, aw)..." },
            symbols: { badge: "Symbols", icon: Icons.hash,          placeholder: "Select symbol..." },
            actions: { badge: "Actions", icon: Icons.sliders,       placeholder: "Toggle shell action..." }
        };
        return map[mode] || map.apps;
    }

    function activateWithMode(targetMode) {
        showingContextMenu = false;
        contextEntry = null;
        renamingApp = false;
        reorderPinMode = false;
        confirmClipWipe = false;
        LauncherState.ensureDesktopIndex();

        mode = targetMode || "apps";
        query = "";
        searchInput.text = "";
        selectedIndex = 0;

        _onModeEntered(mode);
        focusSearch();
    }

    function focusSearch() {
        if (renamingApp) {
            renameInput.forceActiveFocus();
        } else {
            searchInput.forceActiveFocus();
        }
    }

    function _onModeEntered(m) {
        ClipboardService.clearPreview();
        fileSearchTimer.stop();
        if (m === "clip") {
            ClipboardService.refresh();
        } else if (m === "windows") {
            _refreshWindows();
        } else if (m === "files") {
            fileResults = [];
            if (query.trim().length > 0)
                fileSearchTimer.restart();
        } else if (m === "bar") {
            const styles = BarRegistry.styles || [];
            for (let i = 0; i < styles.length; ++i) {
                if (styles[i].id === BarState.barStyle) {
                    selectedIndex = i;
                    break;
                }
            }
        }
    }

    function enterMode(targetMode, initialQuery) {
        showingContextMenu = false;
        contextEntry = null;
        renamingApp = false;
        reorderPinMode = false;
        confirmClipWipe = false;
        mode = targetMode || "apps";
        ModalController.setLauncherMode(mode);
        query = initialQuery || "";
        searchInput.text = query;
        selectedIndex = 0;
        _onModeEntered(mode);
        focusSearch();
    }

    function _matchKeywordTrigger(word) {
        const w = String(word || "").toLowerCase().trim();
        if (!w) return null;
        if (w === "kelm" || w === "tune" || w === "cfg")
            return { id: "kelm", label: "Kelm Hub", subtitle: "Browse all kelm modes & controls", icon: Icons.sparkles, stateText: keywordRegistry.length + " modes" };
        for (let i = 0; i < keywordRegistry.length; ++i) {
            const kw = keywordRegistry[i];
            if (kw.triggers.indexOf(w) !== -1) {
                return {
                    id: kw.id,
                    label: kw.label,
                    subtitle: kw.subtitle,
                    icon: kw.icon,
                    stateText: kw.stateFn ? kw.stateFn() : ""
                };
            }
        }
        return null;
    }

    function _handleQueryTyped(raw) {
        confirmClipWipe = false;

        // In apps mode, check explicit prefixes and trailing-space keyword entry
        if (mode === "apps") {
            if (raw.startsWith(">")) {
                enterMode("run", raw.slice(1).trimStart());
                return;
            }
            if (raw.startsWith("?")) {
                enterMode("web", raw.slice(1).trimStart());
                return;
            }
            if (raw.startsWith(":")) {
                enterMode("symbols", raw.slice(1).trimStart());
                return;
            }
            if (raw.startsWith("@")) {
                enterMode("windows", raw.slice(1).trimStart());
                return;
            }
            if (raw.startsWith("/")) {
                enterMode("files", raw.slice(1).trimStart());
                return;
            }
            if (raw.startsWith("!")) {
                enterMode("actions", raw.slice(1).trimStart());
                return;
            }
            if (raw.startsWith(";")) {
                const rest = raw.slice(1);
                const sp = rest.indexOf(" ");
                const tok = (sp === -1 ? rest : rest.slice(0, sp)).toLowerCase().trim();
                const hit = _matchKeywordTrigger(tok);
                if (hit && (sp !== -1 || tok.length >= 3)) {
                    enterMode(hit.id, sp === -1 ? "" : rest.slice(sp + 1));
                    return;
                }
            }
            // Trailing space after exact registered keyword enters inline mode cleanly
            const kwSpace = /^([a-zA-Z]+)\s(.*)$/.exec(raw);
            if (kwSpace) {
                const hit = _matchKeywordTrigger(kwSpace[1]);
                if (hit) {
                    enterMode(hit.id, kwSpace[2]);
                    return;
                }
            }
        }

        query = raw;
        selectedIndex = 0;

        if (mode === "files") {
            fileSearchTimer.restart();
        }
    }

    // Build flat row model for ListView modes (apps, kelm, cat, cursor, theme, clip, files, windows, run, web, actions)
    readonly property var rows: {
        // Explicit reactive dependencies
        const _rev = LauncherState.stateRevision;
        const _apps = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        const _clip = ClipboardService.items;
        const _bar = BarState.barStyle;
        const _cat = BarState.waycatMode;
        const _dnd = BarState.dnd;
        const _blur = BlurController.userBlurEnabled;
        const _gm = GameModeService.active;
        const _nl = NightLightService.active;
        const _caf = CaffeineService.active;
        const _pp = PowerProfileService.profile;
        const _curTheme = CursorService.activeTheme;
        const _curSize = CursorService.activeSize;
        const _accent = Theme.accentName;
        const _files = fileResults;
        const _wins = windowResults;
        const q = query.trim();
        const ql = q.toLowerCase();

        if (mode === "bar" || mode === "symbols" || mode === "walls")
            return [];

        const out = [];

        if (mode === "apps") {
            // 1. Offline Calc / Unit / Date / World Clock top hit
            const calcRes = ql.length >= 2 ? Calc.evaluate(q) : null;
            if (calcRes && calcRes.ok) {
                out.push({
                    section: "Top hit",
                    kind: "calc",
                    title: calcRes.display,
                    subtitle: calcRes.detail,
                    rightHint: "Copy",
                    glyph: Icons.calculator,
                    copyValue: calcRes.copyValue
                });
            }

            // 2. Collision-safe exact keyword pin (never traps apps underneath)
            if (ql.length >= 2) {
                const kwHit = _matchKeywordTrigger(ql.startsWith(";") ? ql.slice(1) : ql);
                if (kwHit) {
                    out.push({
                        section: "Top hit",
                        kind: "mode",
                        targetMode: kwHit.id,
                        title: kwHit.label,
                        subtitle: kwHit.subtitle,
                        rightHint: kwHit.stateText || "Kelm",
                        glyph: kwHit.icon
                    });
                }
            }

            // 3. Installed desktop applications (filtered + scored + frecency)
            const pinnedRows = [];
            const regularRows = [];
            for (let i = 0; i < _apps.length; ++i) {
                const entry = _apps[i];
                if (!entry || entry.noDisplay)
                    continue;
                if (LauncherState.isHidden(entry.id))
                    continue;

                const pinned = LauncherState.isPinned(entry.id);
                const disp = LauncherState.displayNameFor(entry);
                const freq = LauncherState.frecencyScore(entry.id);

                if (ql.length === 0) {
                    const obj = {
                        kind: "app",
                        entry: entry,
                        title: disp,
                        subtitle: String(entry.genericName || ""),
                        rightHint: pinned ? "Pinned" : "App",
                        iconName: String(entry.icon || ""),
                        pinned: pinned,
                        pinOrder: pinned ? LauncherState.pinnedIds.indexOf(entry.id) : 9999,
                        score: 0,
                        frecency: freq
                    };
                    if (pinned) pinnedRows.push(obj);
                    else regularRows.push(obj);
                } else {
                    const sc = LauncherState.scoreEntry(ql, entry);
                    if (sc > 0) {
                        regularRows.push({
                            kind: "app",
                            entry: entry,
                            title: disp,
                            subtitle: String(entry.genericName || ""),
                            rightHint: pinned ? "Pinned" : "App",
                            iconName: String(entry.icon || ""),
                            pinned: pinned,
                            pinOrder: 0,
                            score: sc,
                            frecency: freq
                        });
                    }
                }
            }

            if (ql.length === 0) {
                pinnedRows.sort((a, b) => a.pinOrder - b.pinOrder);
                regularRows.sort((a, b) => {
                    if (Math.abs(b.frecency - a.frecency) > 0.001)
                        return b.frecency - a.frecency;
                    return a.title.localeCompare(b.title);
                });
                for (let i = 0; i < pinnedRows.length; ++i) {
                    pinnedRows[i].section = "Pinned";
                    out.push(pinnedRows[i]);
                }
                const maxApps = Math.min(regularRows.length, 60);
                for (let i = 0; i < maxApps; ++i) {
                    regularRows[i].section = "Apps";
                    out.push(regularRows[i]);
                }
            } else {
                regularRows.sort((a, b) => {
                    if (b.score !== a.score) return b.score - a.score;
                    if (Math.abs(b.frecency - a.frecency) > 0.001) return b.frecency - a.frecency;
                    return a.title.localeCompare(b.title);
                });
                const maxMatch = Math.min(regularRows.length, 30);
                for (let i = 0; i < maxMatch; ++i) {
                    regularRows[i].section = (i === 0 && out.length === 0 && regularRows[i].score >= 80) ? "Top hit" : "Apps";
                    out.push(regularRows[i]);
                }

                // 4. Smart auto fallbacks at bottom (no mandatory prefix)
                out.push({
                    section: "Search in apps",
                    kind: "fallback-files",
                    title: "Search Files (Home)",
                    subtitle: "Find \"" + q + "\" in ~",
                    rightHint: "Files",
                    glyph: Icons.folder,
                    payload: q
                });
                out.push({
                    section: "Search in apps",
                    kind: "fallback-run",
                    title: "Run \"" + q + "\"",
                    subtitle: "Execute via uwsm-app",
                    rightHint: "Run",
                    glyph: Icons.terminal,
                    payload: q
                });
                out.push({
                    section: "Web",
                    kind: "fallback-web",
                    title: "Search the web for \"" + q + "\"",
                    subtitle: "Open in default browser",
                    rightHint: "Web",
                    glyph: Icons.globe,
                    payload: q
                });
            }
            return out;
        }

        if (mode === "kelm") {
            for (let i = 0; i < keywordRegistry.length; ++i) {
                const kw = keywordRegistry[i];
                const blob = (kw.label + " " + kw.subtitle + " " + kw.triggers.join(" ")).toLowerCase();
                if (ql.length > 0 && blob.indexOf(ql) === -1)
                    continue;
                out.push({
                    section: "Kelm",
                    kind: "mode",
                    targetMode: kw.id,
                    title: kw.label,
                    subtitle: kw.subtitle,
                    rightHint: kw.stateFn ? kw.stateFn() : "",
                    glyph: kw.icon
                });
            }
            out.push({
                section: "Kelm",
                kind: "mode",
                targetMode: "actions",
                title: "Quick Toggles",
                subtitle: "Blur, Game Mode, DND, Night Light, Caffeine",
                rightHint: "!",
                glyph: Icons.sliders
            });
            if (LauncherState.hiddenIds && LauncherState.hiddenIds.length > 0) {
                out.push({
                    section: "Kelm",
                    kind: "unhide-all",
                    title: "Restore Hidden Apps",
                    subtitle: LauncherState.hiddenIds.length + " hidden app(s)",
                    rightHint: "Reset",
                    glyph: Icons.eye
                });
            }
            return out;
        }

        if (mode === "cat") {
            const opts = [
                { id: "reactive", title: "Hover + Music (Reactive)", subtitle: "Static idle glyph · 0% idle CPU", glyph: Icons.cat },
                { id: "always",   title: "Always Running",           subtitle: "Continuous animated Waycat cycle", glyph: Icons.cat }
            ];
            for (let i = 0; i < opts.length; ++i) {
                if (ql.length > 0 && (opts[i].title + " " + opts[i].id).toLowerCase().indexOf(ql) === -1)
                    continue;
                out.push({
                    section: "Waycat",
                    kind: "waycat-set",
                    value: opts[i].id,
                    title: opts[i].title,
                    subtitle: opts[i].subtitle,
                    rightHint: _cat === opts[i].id ? "Active" : "",
                    glyph: opts[i].glyph,
                    isActive: _cat === opts[i].id
                });
            }
            return out;
        }

        if (mode === "cursor") {
            const list = CursorService.cursors;
            for (let i = 0; i < list.length; ++i) {
                const c = list[i];
                if (ql.length > 0 && (c.label + " " + c.id + " " + c.subtitle).toLowerCase().indexOf(ql) === -1)
                    continue;
                out.push({
                    section: "Cursors",
                    kind: "cursor-set",
                    value: c.id,
                    title: c.label,
                    subtitle: c.subtitle,
                    rightHint: _curTheme === c.id ? ("Active · " + _curSize + "px") : (_curSize + "px"),
                    glyph: Icons.mousePointer2,
                    isActive: _curTheme === c.id
                });
            }
            return out;
        }

        if (mode === "theme") {
            const hexMatch = /^#?([0-9A-Fa-f]{6})$/.exec(q);
            if (hexMatch) {
                const hex = "#" + hexMatch[1].toUpperCase();
                out.push({
                    section: "Custom Hex",
                    kind: "theme-hex",
                    value: hex,
                    title: "Apply " + hex,
                    subtitle: "Live accent swap via kelm-theme",
                    rightHint: "Apply",
                    swatchColor: hex
                });
            }
            for (let i = 0; i < themePresets.length; ++i) {
                const p = themePresets[i];
                if (ql.length > 0 && (p.label + " " + p.id + " " + p.hex).toLowerCase().indexOf(ql) === -1)
                    continue;
                out.push({
                    section: "Presets",
                    kind: "theme-preset",
                    value: p.id,
                    title: p.label,
                    subtitle: p.subtitle + " · " + p.hex,
                    rightHint: _accent.toLowerCase() === p.id ? "Active" : "",
                    swatchColor: p.hex,
                    isActive: _accent.toLowerCase() === p.id
                });
            }
            if (ql.length === 0 || "rollback revert undo".indexOf(ql) !== -1) {
                out.push({
                    section: "History",
                    kind: "theme-rollback",
                    title: "Rollback Previous Accent",
                    subtitle: "Atomic kelm-theme rollback",
                    rightHint: "Undo",
                    glyph: Icons.rotateCcw
                });
            }
            return out;
        }

        if (mode === "clip") {
            for (let i = 0; i < _clip.length; ++i) {
                const item = _clip[i];
                if (ql.length > 0 && item.searchText.indexOf(ql) === -1)
                    continue;
                out.push({
                    section: "Clipboard",
                    kind: "clip-item",
                    clipEntry: item,
                    title: item.preview,
                    subtitle: "",
                    rightHint: item.isImage ? item.format : (item.isColor ? "HEX" : ("#" + item.id)),
                    glyph: item.isImage ? Icons.image : Icons.clipboard,
                    swatchColor: item.isColor ? item.hexColor : ""
                });
            }
            return out;
        }

        if (mode === "files") {
            for (let i = 0; i < _files.length; ++i) {
                const fp = _files[i];
                const base = fp.split("/").pop() || fp;
                const rel = fp.replace(Quickshell.env("HOME"), "~");
                out.push({
                    section: "Files",
                    kind: "file-open",
                    path: fp,
                    title: base,
                    subtitle: rel,
                    rightHint: "Open",
                    glyph: Icons.fileText
                });
            }
            return out;
        }

        if (mode === "windows") {
            for (let i = 0; i < _wins.length; ++i) {
                const w = _wins[i];
                const blob = (w.title + " " + w.cls).toLowerCase();
                if (ql.length > 0 && blob.indexOf(ql) === -1)
                    continue;
                out.push({
                    section: "Windows",
                    kind: "window-focus",
                    address: w.address,
                    title: w.title || w.cls || "Window",
                    subtitle: w.cls,
                    rightHint: "WS " + w.workspace,
                    glyph: Icons.appWindow
                });
            }
            return out;
        }

        if (mode === "run") {
            if (q.length > 0) {
                out.push({
                    section: "Command",
                    kind: "run-cmd",
                    cmd: q,
                    inTerminal: false,
                    title: q,
                    subtitle: "uwsm-app -- /bin/sh -c",
                    rightHint: "Enter",
                    glyph: Icons.terminal
                });
                out.push({
                    section: "Command",
                    kind: "run-cmd",
                    cmd: q,
                    inTerminal: true,
                    title: "Run in Kitty: " + q,
                    subtitle: "uwsm-app -- kitty --hold",
                    rightHint: "Ctrl+Enter",
                    glyph: Icons.terminal
                });
            }
            return out;
        }

        if (mode === "web") {
            const bangMatch = /^([a-zA-Z]+)\s+(.+)$/.exec(q);
            if (bangMatch) {
                const bk = bangMatch[1].toLowerCase();
                const term = bangMatch[2].trim();
                for (let i = 0; i < webBangs.length; ++i) {
                    if (webBangs[i].key === bk) {
                        out.push({
                            section: "Web",
                            kind: "web-open",
                            url: webBangs[i].url + encodeURIComponent(term),
                            title: webBangs[i].name + ": " + term,
                            subtitle: "Open in browser",
                            rightHint: "?" + bk,
                            glyph: Icons.globe
                        });
                        return out;
                    }
                }
            }
            const term = q.length > 0 ? q : "";
            for (let i = 0; i < webBangs.length; ++i) {
                const b = webBangs[i];
                out.push({
                    section: "Web",
                    kind: "web-open",
                    url: term.length > 0 ? (b.url + encodeURIComponent(term)) : b.url.split("?")[0],
                    title: term.length > 0 ? (b.name + " · " + term) : b.name,
                    subtitle: "?" + b.key + " <query>",
                    rightHint: "?" + b.key,
                    glyph: Icons.globe
                });
            }
            return out;
        }

        if (mode === "actions") {
            // Safe shell toggles ONLY (no power actions, no light mode)
            const acts = [
                { id: "blur",       title: "Session Blur",   subtitle: "Toggle frosted blur & 1px border",       state: _blur ? "On" : "Off",           glyph: Icons.droplets },
                { id: "gamemode",   title: "Game Mode",      subtitle: "Disable blur, shadows & animations",     state: _gm ? "On" : "Off",             glyph: Icons.gamepad },
                { id: "dnd",        title: "Do Not Disturb", subtitle: "Silence notification popups",            state: _dnd ? "On" : "Off",            glyph: Icons.bellOff },
                { id: "nightlight", title: "Night Light",    subtitle: "Warm display color temperature",         state: _nl ? "On" : "Off",             glyph: Icons.moon },
                { id: "caffeine",   title: "Caffeine",       subtitle: "Inhibit idle lock & suspend",            state: _caf ? "On" : "Off",            glyph: Icons.coffee },
                { id: "powerprof",  title: "Power Profile",  subtitle: "Cycle power-saver / balanced / perf",    state: _pp,                            glyph: Icons.gauge },
                { id: "barstyle",   title: "Toggle Bar",     subtitle: "Switch between Orbit and Single bar",    state: _bar,                           glyph: Icons.panelTop }
            ];
            for (let i = 0; i < acts.length; ++i) {
                const a = acts[i];
                if (ql.length > 0 && (a.title + " " + a.subtitle + " " + a.id).toLowerCase().indexOf(ql) === -1)
                    continue;
                out.push({
                    section: "Shell Toggles",
                    kind: "shell-action",
                    actionId: a.id,
                    title: a.title,
                    subtitle: a.subtitle,
                    rightHint: a.state,
                    glyph: a.glyph
                });
            }
            return out;
        }

        return out;
    }

    readonly property var barStylesFiltered: {
        const list = BarRegistry.styles || [];
        const ql = query.trim().toLowerCase();
        if (ql.length === 0)
            return list;
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const s = list[i];
            if ((String(s.label || "") + " " + String(s.id || "") + " " + String(s.subtitle || "")).toLowerCase().indexOf(ql) !== -1)
                out.push(s);
        }
        return out;
    }

    onRowsChanged: {
        if (selectedIndex >= rows.length)
            selectedIndex = Math.max(0, rows.length - 1);
        _syncClipPreview();
    }

    onSelectedIndexChanged: {
        if (mode === "clip")
            _syncClipPreview();
    }

    function _syncClipPreview() {
        if (mode !== "clip") {
            ClipboardService.clearPreview();
            return;
        }
        const row = (selectedIndex >= 0 && selectedIndex < rows.length) ? rows[selectedIndex] : null;
        if (row && row.kind === "clip-item" && row.clipEntry && row.clipEntry.isImage)
            ClipboardService.requestPreview(row.clipEntry);
        else
            ClipboardService.clearPreview();
    }

    function _runKelmTheme(args) {
        const script = "bin=$(command -v kelm-theme 2>/dev/null || true); "
            + "if [ -z \"$bin\" ] && [ -x \"$HOME/.local/bin/kelm-theme\" ]; then bin=\"$HOME/.local/bin/kelm-theme\"; fi; "
            + "if [ -z \"$bin\" ] && [ -x \"$HOME/kelm/bin/kelm-theme\" ]; then bin=\"$HOME/kelm/bin/kelm-theme\"; fi; "
            + "[ -n \"$bin\" ] && \"$bin\" \"$@\"";
        Quickshell.execDetached(["sh", "-c", script, "_"].concat(args));
    }

    function _copyTextToClipboard(text, receiptMsg) {
        Quickshell.execDetached([
            "sh", "-c",
            "printf \"%s\" \"$1\" | wl-copy",
            "_", String(text)
        ]);
        ActionReceipt.show(receiptMsg || "Copied", "accent");
    }

    function executeSelected(modifiers) {
        const mods = modifiers || 0;
        const altHeld = (mods & Qt.AltModifier) !== 0;
        const ctrlHeld = (mods & Qt.ControlModifier) !== 0;

        if (mode === "bar") {
            const list = barStylesFiltered;
            if (selectedIndex >= 0 && selectedIndex < list.length) {
                BarState.setStyle(list[selectedIndex].id, false);
                ModalController.close("bar-switch");
            }
            return;
        }

        if (mode === "symbols") {
            if (selectedIndex >= 0 && selectedIndex < emojiCatalog.length) {
                const sym = emojiCatalog[selectedIndex];
                _copyTextToClipboard(sym, "Copied " + sym);
                ModalController.close("symbol-copy");
            }
            return;
        }

        if (mode === "walls") {
            ActionReceipt.show("Wallpapers · Chat 6", "info");
            ModalController.close("walls-stub");
            return;
        }

        if (selectedIndex < 0 || selectedIndex >= rows.length)
            return;

        const row = rows[selectedIndex];
        if (!row)
            return;

        if (row.kind === "calc") {
            _copyTextToClipboard(row.copyValue, "Copied · " + row.copyValue);
            ModalController.close("calc-copy");
            return;
        }
        if (row.kind === "mode") {
            enterMode(row.targetMode, "");
            return;
        }
        if (row.kind === "app") {
            LauncherState.launchApp(row.entry);
            ModalController.close("app-launch");
            return;
        }
        if (row.kind === "fallback-files") {
            enterMode("files", row.payload);
            return;
        }
        if (row.kind === "fallback-run") {
            LauncherState.runShellCommand(row.payload, ctrlHeld);
            ModalController.close("run-cmd");
            return;
        }
        if (row.kind === "fallback-web") {
            Quickshell.execDetached(["uwsm-app", "--", "xdg-open", "https://www.google.com/search?q=" + encodeURIComponent(row.payload)]);
            ModalController.close("web-open");
            return;
        }
        if (row.kind === "unhide-all") {
            LauncherState.unhideAll();
            return;
        }
        if (row.kind === "waycat-set") {
            BarState.setWaycatMode(row.value, false);
            ModalController.close("waycat-set");
            return;
        }
        if (row.kind === "cursor-set") {
            CursorService.apply(row.value, CursorService.activeSize);
            ModalController.close("cursor-set");
            return;
        }
        if (row.kind === "theme-preset") {
            _runKelmTheme(["preset", row.value]);
            ModalController.close("theme-preset");
            return;
        }
        if (row.kind === "theme-hex") {
            _runKelmTheme(["hex", row.value]);
            ModalController.close("theme-hex");
            return;
        }
        if (row.kind === "theme-rollback") {
            _runKelmTheme(["rollback"]);
            ModalController.close("theme-rollback");
            return;
        }
        if (row.kind === "clip-item") {
            ClipboardService.copyItem(row.clipEntry, !altHeld);
            return;
        }
        if (row.kind === "file-open") {
            Quickshell.execDetached(["uwsm-app", "--", "xdg-open", row.path]);
            ModalController.close("file-open");
            return;
        }
        if (row.kind === "window-focus") {
            Quickshell.execDetached(["hyprctl", "dispatch", "focuswindow", "address:" + row.address]);
            ModalController.close("window-focus");
            return;
        }
        if (row.kind === "run-cmd") {
            LauncherState.runShellCommand(row.cmd, row.inTerminal || ctrlHeld);
            ModalController.close("run-cmd");
            return;
        }
        if (row.kind === "web-open") {
            Quickshell.execDetached(["uwsm-app", "--", "xdg-open", row.url]);
            ModalController.close("web-open");
            return;
        }
        if (row.kind === "shell-action") {
            const id = row.actionId;
            if (id === "blur") BlurController.toggleUserBlur(false);
            else if (id === "gamemode") GameModeService.toggle(false);
            else if (id === "dnd") BarState.toggleDnd();
            else if (id === "nightlight") NightLightService.toggle(false);
            else if (id === "caffeine") CaffeineService.toggle(false);
            else if (id === "powerprof") PowerProfileService.cycle(false);
            else if (id === "barstyle") BarState.toggleStyle();
            ModalController.close("shell-action");
            return;
        }
    }

    function handleStepBack(forceClose) {
        if (forceClose) {
            ModalController.close("shift-escape");
            return;
        }
        if (confirmClipWipe) {
            confirmClipWipe = false;
            return;
        }
        if (renamingApp) {
            renamingApp = false;
            focusSearch();
            return;
        }
        if (showingContextMenu) {
            showingContextMenu = false;
            contextEntry = null;
            focusSearch();
            return;
        }
        if (reorderPinMode) {
            reorderPinMode = false;
            return;
        }
        if (mode !== "apps") {
            enterMode("apps", "");
            return;
        }
        ModalController.close("escape");
    }

    function moveSelection(delta) {
        if (reorderPinMode && mode === "apps" && selectedIndex >= 0 && selectedIndex < rows.length) {
            const row = rows[selectedIndex];
            if (row && row.kind === "app" && row.pinned) {
                if (LauncherState.movePin(row.entry.id, delta)) {
                    selectedIndex = Math.max(0, Math.min(rows.length - 1, selectedIndex + delta));
                }
                return;
            }
        }

        if (mode === "bar") {
            const n = barStylesFiltered.length;
            if (n > 0)
                selectedIndex = (selectedIndex + delta + n) % n;
            return;
        }
        if (mode === "symbols") {
            const n = emojiCatalog.length;
            if (n > 0)
                selectedIndex = Math.max(0, Math.min(n - 1, selectedIndex + delta));
            return;
        }
        const n = rows.length;
        if (n === 0) return;
        selectedIndex = (selectedIndex + delta + n) % n;
        listView.positionViewAtIndex(selectedIndex, ListView.Contain);
    }

    function handleKey(event) {
        if (event.key === Qt.Key_Escape) {
            event.accepted = true;
            handleStepBack((event.modifiers & Qt.ShiftModifier) !== 0);
            return;
        }
        if (renamingApp)
            return;

        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            // Spec: no Tab focus pane
            event.accepted = true;
            return;
        }

        if (confirmClipWipe && mode === "clip") {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                event.accepted = true;
                confirmClipWipe = false;
                ClipboardService.wipeAll();
                return;
            }
        }

        if (mode === "clip") {
            const isDel = (event.key === Qt.Key_Delete)
                || ((event.modifiers & Qt.ControlModifier) !== 0 && event.key === Qt.Key_D);
            if (isDel) {
                event.accepted = true;
                if ((event.modifiers & Qt.ShiftModifier) !== 0 && event.key === Qt.Key_Delete) {
                    confirmClipWipe = true;
                } else if (selectedIndex >= 0 && selectedIndex < rows.length) {
                    const row = rows[selectedIndex];
                    if (row && row.kind === "clip-item")
                        ClipboardService.deleteItem(row.clipEntry);
                }
                return;
            }
        }

        if (mode === "symbols") {
            const cols = isCompactHost ? 10 : 12;
            if (event.key === Qt.Key_Right) { event.accepted = true; moveSelection(1); return; }
            if (event.key === Qt.Key_Left)  { event.accepted = true; moveSelection(-1); return; }
            if (event.key === Qt.Key_Down || ((event.modifiers & Qt.ControlModifier) !== 0 && event.key === Qt.Key_J)) {
                event.accepted = true; moveSelection(cols); return;
            }
            if (event.key === Qt.Key_Up || ((event.modifiers & Qt.ControlModifier) !== 0 && event.key === Qt.Key_K)) {
                event.accepted = true; moveSelection(-cols); return;
            }
        } else if (mode === "bar") {
            if (event.key === Qt.Key_Right || event.key === Qt.Key_Down || ((event.modifiers & Qt.ControlModifier) !== 0 && event.key === Qt.Key_J)) {
                event.accepted = true; moveSelection(1); return;
            }
            if (event.key === Qt.Key_Left || event.key === Qt.Key_Up || ((event.modifiers & Qt.ControlModifier) !== 0 && event.key === Qt.Key_K)) {
                event.accepted = true; moveSelection(-1); return;
            }
        } else {
            if (event.key === Qt.Key_Down || ((event.modifiers & Qt.ControlModifier) !== 0 && event.key === Qt.Key_J)) {
                event.accepted = true;
                moveSelection(1);
                return;
            }
            if (event.key === Qt.Key_Up || ((event.modifiers & Qt.ControlModifier) !== 0 && event.key === Qt.Key_K)) {
                event.accepted = true;
                moveSelection(-1);
                return;
            }
        }

        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            event.accepted = true;
            executeSelected(event.modifiers);
            return;
        }

        // Backspace on empty search in a submode returns cleanly to apps mode
        if (event.key === Qt.Key_Backspace && searchInput.text.length === 0 && mode !== "apps") {
            event.accepted = true;
            enterMode("apps", "");
            return;
        }
    }

    function _refreshWindows() {
        if (winProc.running) winProc.running = false;
        windowListBusy = true;
        winBuf = "";
        winProc.command = ["hyprctl", "clients", "-j"];
        winProc.running = true;
    }

    Timer {
        id: fileSearchTimer
        interval: 150
        repeat: false
        running: false
        onTriggered: {
            const q = root.query.trim();
            if (root.mode !== "files" || q.length === 0) {
                root.fileResults = [];
                root.fileSearchBusy = false;
                return;
            }
            if (fileProc.running) fileProc.running = false;
            root.fileSearchBusy = true;
            root.fileBuf = "";
            fileProc.command = [
                "sh", "-c",
                "q=\"$1\"; if command -v fd >/dev/null 2>&1; then fd --max-depth 4 --max-results 40 -i -F -- \"$q\" \"$HOME\" 2>/dev/null; else find \"$HOME\" -maxdepth 4 \\( -name .git -o -name .cache -o -name node_modules \\) -prune -o -iname \"*$q*\" -print 2>/dev/null | head -n 40; fi",
                "_", q
            ];
            fileProc.running = true;
        }
    }

    property string fileBuf: ""
    Process {
        id: fileProc
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => { root.fileBuf += data; }
        }
        onExited: (code, status) => {
            const lines = String(root.fileBuf || "").split("\n");
            const out = [];
            for (let i = 0; i < lines.length; ++i) {
                const l = lines[i].trim();
                if (l.length > 0) out.push(l);
            }
            root.fileResults = out;
            root.fileSearchBusy = false;
        }
    }

    property string winBuf: ""
    Process {
        id: winProc
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => { root.winBuf += data; }
        }
        onExited: (code, status) => {
            try {
                const arr = JSON.parse(root.winBuf || "[]");
                const out = [];
                for (let i = 0; i < arr.length; ++i) {
                    const c = arr[i];
                    if (!c || !c.mapped) continue;
                    out.push({
                        address: String(c.address || ""),
                        title: String(c.title || ""),
                        cls: String(c["class"] || ""),
                        workspace: (c.workspace && c.workspace.id !== undefined) ? c.workspace.id : 0
                    });
                }
                root.windowResults = out;
            } catch (e) {
                root.windowResults = [];
            }
            root.windowListBusy = false;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        // --- Minimal Search Header + Right-Aligned Mode Badge ---
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            radius: 11
            color: Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                spacing: 9

                Text {
                    text: root.modeMeta.icon
                    font.family: Theme.fontIcons
                    font.pixelSize: 15
                    color: root.mode === "apps" ? Theme.textMuted : Theme.accentPrimary
                }

                TextInput {
                    id: searchInput
                    Layout.fillWidth: true
                    color: Theme.textPrimary
                    selectionColor: Theme.accentPrimary
                    selectedTextColor: Theme.accentOn
                    font.family: Theme.fontSans
                    font.pixelSize: root.fontSizePrimary + 1
                    font.weight: Font.Normal
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    selectByMouse: true
                    activeFocusOnTab: false

                    onTextEdited: root._handleQueryTyped(text)
                    Keys.onPressed: event => root.handleKey(event)

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: root.modeMeta.placeholder
                        color: Theme.textDisabled
                        font.family: Theme.fontSans
                        font.pixelSize: root.fontSizePrimary + 1
                        visible: searchInput.text.length === 0
                    }
                }

                // Inline reorder-mode chip
                Rectangle {
                    visible: root.reorderPinMode
                    implicitHeight: 22
                    implicitWidth: reorderLbl.implicitWidth + 14
                    radius: 7
                    color: Theme.accentMuted
                    Text {
                        id: reorderLbl
                        anchors.centerIn: parent
                        text: "Reorder"
                        color: Theme.accentPrimary
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                }

                // Right-aligned active mode badge (clickable to return to Apps)
                Rectangle {
                    visible: root.modeMeta.badge.length > 0
                    implicitHeight: 24
                    implicitWidth: badgeRow.implicitWidth + 16
                    radius: 8
                    color: Theme.accentPrimary

                    Row {
                        id: badgeRow
                        anchors.centerIn: parent
                        spacing: 5
                        Text {
                            text: root.modeMeta.badge
                            color: Theme.accentOn
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.enterMode("apps", "")
                    }
                }
            }
        }

        // --- Cursor Size Selector Bar (only inside cursor mode) ---
        RowLayout {
            visible: root.mode === "cursor"
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: "Size"
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 11
                font.weight: Font.Medium
                Layout.leftMargin: 4
            }

            Repeater {
                model: CursorService.sizes
                delegate: Rectangle {
                    required property int modelData
                    readonly property bool activeSz: CursorService.activeSize === modelData
                    implicitHeight: 24
                    implicitWidth: 44
                    radius: 8
                    color: activeSz ? Theme.accentPrimary : Theme.surfaceCard

                    Text {
                        anchors.centerIn: parent
                        text: modelData + "px"
                        color: activeSz ? Theme.accentOn : Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: activeSz ? Font.DemiBold : Font.Medium
                        font.features: ({ "tnum": 1 })
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: CursorService.apply(CursorService.activeTheme, modelData)
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }

        // --- Clipboard Wipe 1-step inline confirm banner ---
        Rectangle {
            visible: root.mode === "clip" && root.confirmClipWipe
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            radius: 10
            color: Theme.withAlpha(Theme.semanticDanger, 0.16)
            border.width: 1
            border.color: Theme.semanticDanger

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                Text {
                    text: "Wipe all clipboard history?"
                    color: Theme.textPrimary
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    Layout.fillWidth: true
                }
                Rectangle {
                    implicitHeight: 22
                    implicitWidth: 64
                    radius: 6
                    color: Theme.semanticDanger
                    Text {
                        anchors.centerIn: parent
                        text: "Confirm"
                        color: Theme.surfaceVoid
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.confirmClipWipe = false;
                            ClipboardService.wipeAll();
                        }
                    }
                }
            }
        }

        // --- Main Fixed-Height Content Area ---
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            // VIEW A: BAR_STYLES_EXTENSIBLE schematic ghost previews (`bar` mode)
            Item {
                anchors.fill: parent
                visible: root.mode === "bar"

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 10

                    Text {
                        text: "Bar Styles"
                        color: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        Layout.leftMargin: 4
                    }

                    GridView {
                        id: barGrid
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        cellWidth: Math.floor(width / Math.max(2, Math.min(3, root.barStylesFiltered.length)))
                        cellHeight: 132
                        model: root.barStylesFiltered

                        delegate: Item {
                            required property var modelData
                            required property int index
                            width: barGrid.cellWidth
                            height: barGrid.cellHeight

                            readonly property bool isSel: index === root.selectedIndex
                            readonly property bool isCur: modelData.id === BarState.barStyle

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 5
                                radius: 12
                                color: isSel ? Theme.surfaceHover : Theme.surfaceCard
                                border.width: isSel ? 1 : 0
                                border.color: isSel ? Theme.accentPrimary : "transparent"

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 8

                                    BarSchematicPreview {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 68
                                        descriptor: modelData
                                        selected: isSel
                                        activeStyle: isCur
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Text {
                                                text: modelData.label
                                                color: Theme.textPrimary
                                                font.family: Theme.fontSans
                                                font.pixelSize: root.fontSizePrimary
                                                font.weight: Font.Medium
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                            Text {
                                                text: modelData.subtitle
                                                color: Theme.textMuted
                                                font.family: Theme.fontSans
                                                font.pixelSize: 11
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                        }

                                        Rectangle {
                                            visible: isCur
                                            implicitHeight: 20
                                            implicitWidth: 46
                                            radius: 6
                                            color: Theme.accentPrimary
                                            Text {
                                                anchors.centerIn: parent
                                                text: "Active"
                                                color: Theme.accentOn
                                                font.family: Theme.fontSans
                                                font.pixelSize: 10
                                                font.weight: Font.DemiBold
                                            }
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: root.selectedIndex = index
                                    onClicked: {
                                        root.selectedIndex = index;
                                        BarState.setStyle(modelData.id, false);
                                        ModalController.close("bar-switch");
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // VIEW B: Textless Phone-Style Symbol/Emoji Grid (`:` mode)
            GridView {
                id: symbolGrid
                anchors.fill: parent
                visible: root.mode === "symbols"
                clip: true
                readonly property int cols: root.isCompactHost ? 10 : 12
                cellWidth: Math.floor(width / cols)
                cellHeight: 44
                model: root.emojiCatalog
                currentIndex: root.selectedIndex

                delegate: Item {
                    required property string modelData
                    required property int index
                    width: symbolGrid.cellWidth
                    height: symbolGrid.cellHeight

                    readonly property bool isSel: index === root.selectedIndex

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: 10
                        color: isSel ? Theme.accentPrimary : (symMouse.containsMouse ? Theme.surfaceHover : "transparent")

                        Text {
                            anchors.centerIn: parent
                            text: modelData
                            font.pixelSize: 20
                            color: isSel ? Theme.accentOn : Theme.textPrimary
                        }

                        MouseArea {
                            id: symMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.selectedIndex = index
                            onClicked: {
                                root.selectedIndex = index;
                                root.executeSelected(0);
                            }
                        }
                    }
                }
            }

            // VIEW C: Wallpaper Island Carousel Clean Stub (`walls` mode -> Chat 6)
            Item {
                anchors.fill: parent
                visible: root.mode === "walls"

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 24, 380)
                    height: 112
                    radius: 12
                    color: Theme.surfaceCard

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Icons.image
                            font.family: Theme.fontIcons
                            font.pixelSize: 24
                            color: Theme.accentPrimary
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Wallpaper Island Carousel · Chat 6"
                            color: Theme.textPrimary
                            font.family: Theme.fontSans
                            font.pixelSize: root.fontSizePrimary
                            font.weight: Font.Medium
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Theme.wallpaperPath.length > 0 ? Theme.wallpaperPath : "Ready for skwd-walld integration"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            elide: Text.ElideMiddle
                            Layout.maximumWidth: 340
                        }
                    }
                }
            }

            // VIEW D: Standard Single-Line ListView (+ optional right-side lazy image preview in `clip` mode)
            RowLayout {
                anchors.fill: parent
                visible: root.mode !== "bar" && root.mode !== "symbols" && root.mode !== "walls"
                spacing: 10

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ListView {
                        id: listView
                        anchors.fill: parent
                        clip: true
                        spacing: 2
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.rows
                        currentIndex: root.selectedIndex

                        section.property: "section"
                        section.criteria: ViewSection.FullString
                        section.delegate: Item {
                            required property string section
                            width: listView.width
                            height: 22
                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 6
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 3
                                text: section
                                color: Theme.textMuted
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                        }

                        delegate: Rectangle {
                            id: rowRect
                            required property var modelData
                            required property int index

                            readonly property bool isSelected: index === root.selectedIndex
                            readonly property string resolvedIcon: (modelData.kind === "app" && modelData.iconName && modelData.iconName.length > 0)
                                ? Quickshell.iconPath(modelData.iconName, true)
                                : ""

                            width: listView.width
                            height: root.rowHeight
                            radius: 10
                            color: isSelected
                                ? Theme.accentPrimary
                                : (rowMouse.containsMouse ? Theme.surfaceHover : "transparent")

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 10

                                // Leading icon / swatch / app icon (20x20 crisp)
                                Item {
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20

                                    // Color swatch for theme presets or HEX clipboard entries
                                    Rectangle {
                                        visible: Boolean(modelData.swatchColor && modelData.swatchColor.length > 0)
                                        anchors.centerIn: parent
                                        width: 14
                                        height: 14
                                        radius: 4
                                        color: modelData.swatchColor || "transparent"
                                        border.width: 1
                                        border.color: isSelected ? Theme.accentOn : Theme.borderDefault
                                    }

                                    // App icon (Qt Image with explicit 20x20 sourceSize)
                                    Image {
                                        id: appImg
                                        visible: modelData.kind === "app" && rowRect.resolvedIcon.length > 0 && status === Image.Ready
                                        anchors.centerIn: parent
                                        width: 20
                                        height: 20
                                        source: rowRect.resolvedIcon
                                        sourceSize: Qt.size(20, 20)
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        mipmap: true
                                    }

                                    // Lucide glyph fallback / mode icon
                                    Text {
                                        visible: !(modelData.swatchColor && modelData.swatchColor.length > 0)
                                            && !(modelData.kind === "app" && appImg.visible)
                                        anchors.centerIn: parent
                                        text: modelData.glyph || Icons.appWindow
                                        font.family: Theme.fontIcons
                                        font.pixelSize: 15
                                        color: isSelected ? Theme.accentOn : Theme.textSecondary
                                    }
                                }

                                // Title (strictly PlainText for clipboard/app safety)
                                Text {
                                    Layout.fillWidth: true
                                    text: String(modelData.title || "")
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: isSelected ? Theme.accentOn : Theme.textPrimary
                                    font.family: modelData.kind === "calc" ? Theme.fontMono : Theme.fontSans
                                    font.pixelSize: root.fontSizePrimary
                                    font.weight: isSelected ? Font.Medium : Font.Normal
                                }

                                // Subtle right-aligned category / state hint
                                Text {
                                    visible: Boolean(modelData.rightHint && String(modelData.rightHint).length > 0)
                                    text: String(modelData.rightHint || "")
                                    textFormat: Text.PlainText
                                    color: isSelected ? Theme.withAlpha(Theme.accentOn, 0.78) : Theme.textMuted
                                    font.family: Theme.fontSans
                                    font.pixelSize: root.fontSizeSecondary
                                    font.weight: Font.Medium
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onEntered: {
                                    if (!root.showingContextMenu)
                                        root.selectedIndex = index;
                                }
                                onClicked: mouse => {
                                    root.selectedIndex = index;
                                    if (mouse.button === Qt.RightButton && modelData.kind === "app") {
                                        root.contextEntry = modelData.entry;
                                        root.showingContextMenu = true;
                                        return;
                                    }
                                    root.executeSelected(mouse.modifiers);
                                }
                            }
                        }
                    }

                    // Minimal empty state
                    Text {
                        anchors.centerIn: parent
                        visible: root.rows.length === 0
                        text: {
                            if (root.mode === "clip")
                                return ClipboardService.loading ? "Loading..." : "Clipboard empty";
                            if (root.mode === "files")
                                return root.fileSearchBusy ? "Searching..." : (root.query.trim().length === 0 ? "Type to search ~" : "No files found");
                            if (root.mode === "windows")
                                return root.windowListBusy ? "Loading windows..." : "No open windows";
                            if (root.mode === "run")
                                return "Type a command";
                            return "No results";
                        }
                        color: Theme.textDisabled
                        font.family: Theme.fontSans
                        font.pixelSize: root.fontSizePrimary
                    }
                }

                // Lazy single-selection clipboard image preview panel (native Qt6 PNG/JPEG/BMP/GIF)
                Rectangle {
                    visible: root.mode === "clip" && ClipboardService.previewForId.length > 0
                    Layout.preferredWidth: root.isCompactHost ? 210 : 240
                    Layout.fillHeight: true
                    radius: 11
                    color: Theme.surfaceCard

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 8

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Image {
                                anchors.fill: parent
                                visible: ClipboardService.previewPath.length > 0 && status === Image.Ready
                                source: ClipboardService.previewPath
                                asynchronous: true
                                cache: false
                                fillMode: Image.PreserveAspectFit
                                sourceSize: Qt.size(200, 140)
                            }

                            Text {
                                anchors.centerIn: parent
                                width: parent.width - 12
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap
                                visible: ClipboardService.previewPath.length === 0
                                text: ClipboardService.previewNote || "Preview"
                                color: Theme.textMuted
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: "Enter paste · Alt+Enter copy"
                            color: Theme.textDisabled
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                        }
                    }
                }
            }

            // Inline Right-Click App Context Menu (stays strictly inside fixed card bounds)
            Rectangle {
                visible: root.showingContextMenu && root.contextEntry !== null
                anchors.fill: parent
                radius: 11
                color: Theme.withAlpha(Theme.surfaceVoid, 0.72)

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        root.showingContextMenu = false;
                        root.renamingApp = false;
                        root.contextEntry = null;
                        root.focusSearch();
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 268
                    implicitHeight: ctxCol.implicitHeight + 20
                    radius: 12
                    color: Theme.surfacePopup
                    border.width: 1
                    border.color: Theme.borderDefault

                    MouseArea { anchors.fill: parent }

                    ColumnLayout {
                        id: ctxCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 10
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            Layout.leftMargin: 6
                            Layout.bottomMargin: 4
                            text: root.contextEntry ? LauncherState.displayNameFor(root.contextEntry) : ""
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }

                        // Inline rename input
                        Rectangle {
                            visible: root.renamingApp
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            radius: 8
                            color: Theme.surfaceCard
                            border.width: 1
                            border.color: Theme.accentPrimary

                            TextInput {
                                id: renameInput
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.textPrimary
                                font.family: Theme.fontSans
                                font.pixelSize: 13
                                clip: true
                                Keys.onReturnPressed: {
                                    if (root.contextEntry)
                                        LauncherState.setRename(root.contextEntry.id, text);
                                    root.renamingApp = false;
                                    root.showingContextMenu = false;
                                    root.contextEntry = null;
                                    root.focusSearch();
                                }
                                Keys.onEscapePressed: {
                                    root.renamingApp = false;
                                    root.focusSearch();
                                }
                            }
                        }

                        // Context Action 1: Pin / Unpin
                        Rectangle {
                            visible: !root.renamingApp
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            radius: 8
                            color: pinArea.containsMouse ? Theme.surfaceHover : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8
                                Text {
                                    text: (root.contextEntry && LauncherState.isPinned(root.contextEntry.id)) ? Icons.pinOff : Icons.pin
                                    font.family: Theme.fontIcons
                                    font.pixelSize: 14
                                    color: Theme.textSecondary
                                }
                                Text {
                                    text: (root.contextEntry && LauncherState.isPinned(root.contextEntry.id)) ? "Unpin app" : "Pin to top"
                                    color: Theme.textPrimary
                                    font.family: Theme.fontSans
                                    font.pixelSize: 13
                                    Layout.fillWidth: true
                                }
                            }
                            MouseArea {
                                id: pinArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.contextEntry)
                                        LauncherState.togglePin(root.contextEntry.id);
                                    root.showingContextMenu = false;
                                    root.contextEntry = null;
                                    root.focusSearch();
                                }
                            }
                        }

                        // Context Action 2: Reorder Pins (when pinned)
                        Rectangle {
                            visible: !root.renamingApp && root.contextEntry && LauncherState.isPinned(root.contextEntry.id)
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            radius: 8
                            color: reordArea.containsMouse ? Theme.surfaceHover : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8
                                Text {
                                    text: Icons.arrowUpDown
                                    font.family: Theme.fontIcons
                                    font.pixelSize: 14
                                    color: Theme.textSecondary
                                }
                                Text {
                                    text: root.reorderPinMode ? "Done reordering" : "Reorder pinned apps"
                                    color: Theme.textPrimary
                                    font.family: Theme.fontSans
                                    font.pixelSize: 13
                                    Layout.fillWidth: true
                                }
                            }
                            MouseArea {
                                id: reordArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.reorderPinMode = !root.reorderPinMode;
                                    root.showingContextMenu = false;
                                    root.contextEntry = null;
                                    root.focusSearch();
                                }
                            }
                        }

                        // Context Action 3: Rename (+ Reset)
                        Rectangle {
                            visible: !root.renamingApp
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            radius: 8
                            color: renArea.containsMouse ? Theme.surfaceHover : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8
                                Text {
                                    text: Icons.pencil
                                    font.family: Theme.fontIcons
                                    font.pixelSize: 14
                                    color: Theme.textSecondary
                                }
                                Text {
                                    text: "Rename"
                                    color: Theme.textPrimary
                                    font.family: Theme.fontSans
                                    font.pixelSize: 13
                                    Layout.fillWidth: true
                                }
                            }
                            MouseArea {
                                id: renArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    renameInput.text = root.contextEntry ? LauncherState.displayNameFor(root.contextEntry) : "";
                                    root.renamingApp = true;
                                    renameInput.forceActiveFocus();
                                    renameInput.selectAll();
                                }
                            }
                        }

                        Rectangle {
                            visible: !root.renamingApp && root.contextEntry && LauncherState.hasCustomName(root.contextEntry.id)
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            radius: 8
                            color: resetArea.containsMouse ? Theme.surfaceHover : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8
                                Text {
                                    text: Icons.rotateCcw
                                    font.family: Theme.fontIcons
                                    font.pixelSize: 14
                                    color: Theme.textSecondary
                                }
                                Text {
                                    text: "Reset name"
                                    color: Theme.textPrimary
                                    font.family: Theme.fontSans
                                    font.pixelSize: 13
                                    Layout.fillWidth: true
                                }
                            }
                            MouseArea {
                                id: resetArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.contextEntry)
                                        LauncherState.setRename(root.contextEntry.id, "");
                                    root.showingContextMenu = false;
                                    root.contextEntry = null;
                                    root.focusSearch();
                                }
                            }
                        }

                        // Context Action 4: Hide
                        Rectangle {
                            visible: !root.renamingApp
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            radius: 8
                            color: hideArea.containsMouse ? Theme.surfaceHover : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8
                                Text {
                                    text: Icons.eyeOff
                                    font.family: Theme.fontIcons
                                    font.pixelSize: 14
                                    color: Theme.semanticDanger
                                }
                                Text {
                                    text: "Hide app"
                                    color: Theme.semanticDanger
                                    font.family: Theme.fontSans
                                    font.pixelSize: 13
                                    Layout.fillWidth: true
                                }
                            }
                            MouseArea {
                                id: hideArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.contextEntry)
                                        LauncherState.setHidden(root.contextEntry.id, true);
                                    root.showingContextMenu = false;
                                    root.contextEntry = null;
                                    root.focusSearch();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
