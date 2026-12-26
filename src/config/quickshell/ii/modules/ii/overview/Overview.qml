import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import Qt.labs.synchronizer
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: overviewScope
    property bool dontAutoCancelSearch: false

    Process {
        id: preCaptureProc
        command: ["bash", "-c", "spectacle -b -n -f -o /tmp/qs-desktop-cache.png 2>/dev/null"]
        onRunningChanged: {
            if (!running) {
                GlobalStates.overviewOpen = true;
            }
        }
    }

    function openOverview() {
        if (!GlobalStates.overviewOpen) {
            preCaptureProc.running = false;
            preCaptureProc.running = true;
        }
    }

    function toggleOverview() {
        if (GlobalStates.overviewOpen) {
            GlobalStates.overviewOpen = false;
        } else {
            openOverview();
        }
    }


    PanelWindow {
        id: panelWindow
        BackgroundEffect.blurRegion: Config.options.appearance.transparency.enable && GlobalStates.overviewOpen ? nativeBlur : null
        readonly property Region nativeBlur: Region {
            item: searchWidget.blurSurface
            radius: Math.max(0, searchWidget.blurSurface.radius)
            Region {
                item: overviewLoader.item?.visible ? overviewLoader.item.blurSurface : null
                radius: Math.max(0, overviewLoader.item?.blurSurface?.radius ?? 0)
            }
        }
        property string searchingText: ""
        readonly property HyprlandMonitor monitor: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ? Hyprland.monitorFor(panelWindow.screen) : null
        property bool monitorIsFocused: !Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || (Hyprland.focusedMonitor?.id == monitor?.id)
        visible: GlobalStates.overviewOpen

        WlrLayershell.namespace: "quickshell:overview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: GlobalStates.overviewOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"

        mask: Region {
            item: GlobalStates.overviewOpen ? columnLayout : null
        }

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Connections {
            target: GlobalStates
            function onOverviewOpenChanged() {
                if (!GlobalStates.overviewOpen) {
                    searchWidget.disableExpandAnimation();
                    overviewScope.dontAutoCancelSearch = false;
                    GlobalFocusGrab.dismiss();
                } else {
                    if (!overviewScope.dontAutoCancelSearch) {
                        searchWidget.cancelSearch();
                    }
                    GlobalFocusGrab.addDismissable(panelWindow);
                }
            }
        }

        Connections {
            target: GlobalFocusGrab
            function onDismissed() {
                GlobalStates.overviewOpen = false;
            }
        }
        implicitWidth: columnLayout.implicitWidth
        implicitHeight: columnLayout.implicitHeight

        function setSearchingText(text) {
            searchWidget.setSearchingText(text);
            searchWidget.focusFirstItem();
        }

        Column {
            id: columnLayout
            visible: GlobalStates.overviewOpen
            anchors {
                horizontalCenter: parent.horizontalCenter
                top: parent.top
            }
            spacing: -8

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    GlobalStates.overviewOpen = false;
                }
            }

            SearchWidget {
                id: searchWidget
                anchors.horizontalCenter: parent.horizontalCenter
                Synchronizer on searchingText {
                    property alias source: panelWindow.searchingText
                }
            }

            Loader {
                id: overviewLoader
                anchors.horizontalCenter: parent.horizontalCenter
                active: GlobalStates.overviewOpen && (Config?.options.overview.enable ?? true)
                sourceComponent: OverviewWidget {
                    screen: panelWindow.screen
                    visible: (panelWindow.searchingText == "")
                }
            }
        }
    }

    function toggleClipboard() {
        if (GlobalStates.overviewOpen && overviewScope.dontAutoCancelSearch) {
            GlobalStates.overviewOpen = false;
            return;
        }
        overviewScope.dontAutoCancelSearch = true;
        panelWindow.setSearchingText(Config.options.search.prefix.clipboard);
        openOverview();
    }

    function toggleEmojis() {
        if (GlobalStates.overviewOpen && overviewScope.dontAutoCancelSearch) {
            GlobalStates.overviewOpen = false;
            return;
        }
        overviewScope.dontAutoCancelSearch = true;
        panelWindow.setSearchingText(Config.options.search.prefix.emojis);
        openOverview();
    }

    IpcHandler {
        target: "overviewWorkspaces"

        function toggle() {
            toggleOverview();
        }
        function close() {
            GlobalStates.overviewOpen = false;
        }
        function open() {
            openOverview();
        }
    }

    IpcHandler {
        target: "search"

        function toggle() {
            toggleOverview();
        }
        function workspacesToggle() {
            toggleOverview();
        }
        function close() {
            GlobalStates.overviewOpen = false;
        }
        function open() {
            openOverview();
        }
        function toggleReleaseInterrupt() {
            GlobalStates.superReleaseMightTrigger = false;
        }
        function clipboardToggle() {
            overviewScope.toggleClipboard();
        }
    }

    LazyLoader {
        active: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        component: GlobalShortcut {
            name: "searchToggle"
            description: "Toggles search on press"

            onPressed: {
                toggleOverview();
            }
        }
    }
    LazyLoader {
        active: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        component: GlobalShortcut {
            name: "overviewWorkspacesClose"
            description: "Closes overview on press"

            onPressed: {
                GlobalStates.overviewOpen = false;
            }
        }
    }
    LazyLoader {
        active: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        component: GlobalShortcut {
            name: "overviewWorkspacesToggle"
            description: "Toggles overview on press"

            onPressed: {
                toggleOverview();
            }
        }
    }
    LazyLoader {
        active: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        component: GlobalShortcut {
            name: "searchToggleRelease"
            description: "Toggles search on release"

            onPressed: {
                GlobalStates.superReleaseMightTrigger = true;
            }

            onReleased: {
                if (!GlobalStates.superReleaseMightTrigger) {
                    GlobalStates.superReleaseMightTrigger = true;
                    return;
                }
                toggleOverview();
            }
        }
    }
    LazyLoader {
        active: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        component: GlobalShortcut {
            name: "searchToggleReleaseInterrupt"
            description: "Interrupts possibility of search being toggled on release. " + "This is necessary because GlobalShortcut.onReleased in quickshell triggers whether or not you press something else while holding the key. " + "To make sure this works consistently, use binditn = MODKEYS, catchall in an automatically triggered submap that includes everything."

            onPressed: {
                GlobalStates.superReleaseMightTrigger = false;
            }
        }
    }
    LazyLoader {
        active: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        component: GlobalShortcut {
            name: "overviewClipboardToggle"
            description: "Toggle clipboard query on overview widget"

            onPressed: {
                overviewScope.toggleClipboard();
            }
        }
    }

    LazyLoader {
        active: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        component: GlobalShortcut {
            name: "overviewEmojiToggle"
            description: "Toggle emoji query on overview widget"

            onPressed: {
                overviewScope.toggleEmojis();
            }
        }
    }
}
