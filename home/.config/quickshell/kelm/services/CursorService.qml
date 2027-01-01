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
        return base + "/kelm/cursor-state.json";
    }

    readonly property var cursors: [
        { id: "Lumen",                   label: "Lumen",                   subtitle: "Sharp monochrome · default" },
        { id: "Bibata-Modern-Classic",   label: "Bibata Modern Classic",   subtitle: "Black · rounded" },
        { id: "Bibata-Modern-Ice",       label: "Bibata Modern Ice",       subtitle: "White · rounded" },
        { id: "Bibata-Original-Classic", label: "Bibata Original Classic", subtitle: "Black · sharp" },
        { id: "Bibata-Original-Ice",     label: "Bibata Original Ice",     subtitle: "White · sharp" },
        { id: "Adwaita",                 label: "Adwaita",                 subtitle: "System default" }
    ]

    readonly property var sizes: [20, 24, 28, 32]

    readonly property string activeTheme: stateData.cursor_theme
    readonly property int activeSize: stateData.cursor_size

    function hasCursor(themeId) {
        for (let i = 0; i < cursors.length; ++i) {
            if (cursors[i].id === themeId)
                return true;
        }
        return false;
    }

    function apply(themeId, sizePx) {
        const nextTheme = hasCursor(themeId) ? themeId : stateData.cursor_theme;
        const n = Number(sizePx);
        const nextSize = (n >= 16 && n <= 48) ? Math.round(n) : stateData.cursor_size;

        stateData.cursor_theme = nextTheme;
        stateData.cursor_size = nextSize;
        stateFile.writeAdapter();

        // XCursor-only parity: live Hyprland setcursor + GTK gsettings + gtk ini + uwsm/env
        const script = [
            "theme=\"$1\"; size=\"$2\";",
            "hyprctl setcursor \"$theme\" \"$size\" >/dev/null 2>&1 || true;",
            "if command -v gsettings >/dev/null 2>&1; then",
            "  gsettings set org.gnome.desktop.interface cursor-theme \"$theme\" >/dev/null 2>&1 || true;",
            "  gsettings set org.gnome.desktop.interface cursor-size \"$size\" >/dev/null 2>&1 || true;",
            "fi;",
            "for f in \"$HOME/.config/gtk-3.0/settings.ini\" \"$HOME/.config/gtk-4.0/settings.ini\"; do",
            "  [ -f \"$f\" ] || continue;",
            "  sed -i -E \"s/^gtk-cursor-theme-name=.*/gtk-cursor-theme-name=$theme/\" \"$f\";",
            "  sed -i -E \"s/^gtk-cursor-theme-size=.*/gtk-cursor-theme-size=$size/\" \"$f\";",
            "done;",
            "uenv=\"$HOME/.config/uwsm/env\";",
            "if [ -f \"$uenv\" ]; then",
            "  grep -q \"^export XCURSOR_THEME=\" \"$uenv\" && sed -i -E \"s/^export XCURSOR_THEME=.*/export XCURSOR_THEME=$theme/\" \"$uenv\" || true;",
            "  grep -q \"^export XCURSOR_SIZE=\" \"$uenv\" && sed -i -E \"s/^export XCURSOR_SIZE=.*/export XCURSOR_SIZE=$size/\" \"$uenv\" || true;",
            "fi"
        ].join(" ");

        Quickshell.execDetached(["sh", "-c", script, "_", nextTheme, String(nextSize)]);
        ActionReceipt.show("Cursor · " + nextTheme + " " + nextSize + "px", "accent");
        return true;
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
            property string cursor_theme: "Lumen"
            property int cursor_size: 24
        }

        onLoaded: {
            if (!root.hasCursor(stateData.cursor_theme))
                stateData.cursor_theme = "Lumen";
            if (stateData.cursor_size < 16 || stateData.cursor_size > 48)
                stateData.cursor_size = 24;
        }
    }
}
