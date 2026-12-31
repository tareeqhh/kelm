//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root

    Component.onCompleted: {
        // Strict zero-inotify contract: reloads happen strictly via IPC.
        Quickshell.watchFiles = false;
    }

    IpcHandler {
        target: "theme"

        function reload(): string {
            Theme.reload();
            return "ok";
        }

        function status(): string {
            return Theme.statusJson();
        }
    }
}
