pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
Singleton {
    id: state
    property var snapshot: ({current: 1, count: 0, windows: []})
    Process {
        running: true
        command: ["/usr/bin/python3", Quickshell.env("HOME") + "/end-4dots-kde/src/config/quickshell/ii/scripts/eavendano/bridge.py"]
        stdout: SplitParser {
            onRead: line => {
                try { state.snapshot = JSON.parse(line) }
                catch (e) { console.warn("KdeWindows", e) }
            }
        }
        onExited: (code, status) => console.warn("KdeWindows bridge stopped", code)
    }
}
