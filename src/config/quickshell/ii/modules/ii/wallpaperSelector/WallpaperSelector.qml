import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root

    Loader {
        id: wallpaperSelectorLoader
        active: GlobalStates.wallpaperSelectorOpen

        sourceComponent: PanelWindow {
            id: panelWindow
            readonly property HyprlandMonitor monitor: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ? Hyprland.monitorFor(panelWindow.screen) : null
            property bool monitorIsFocused: !Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || (Hyprland.focusedMonitor?.id == monitor?.id)

            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:wallpaperSelector"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            color: "transparent"

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // mask: Region {
            //     item: content
            // }

            Component.onCompleted: {
                GlobalFocusGrab.addDismissable(panelWindow);
            }
            Component.onDestruction: {
                GlobalFocusGrab.removeDismissable(panelWindow);
            }
            Connections {
                target: GlobalFocusGrab
                function onDismissed() {
                    GlobalStates.wallpaperSelectorOpen = false;
                }
            }

            WallpaperSelectorContent {
                id: content
                anchors.centerIn: parent
                width: Appearance.sizes.wallpaperSelectorWidth
                height: Appearance.sizes.wallpaperSelectorHeight
            }
        }
    }

    function toggleWallpaperSelector() {
        if (Config.options.wallpaperSelector.useSystemFileDialog) {
            Wallpapers.openFallbackPicker(Appearance.m3colors.darkmode);
            return;
        }
        GlobalStates.wallpaperSelectorOpen = !GlobalStates.wallpaperSelectorOpen
    }

    IpcHandler {
        target: "wallpaperSelector"

        function toggle(): void {
            root.toggleWallpaperSelector();
        }

        function random(): void {
            Wallpapers.randomFromCurrentFolder();
        }
    }

    LazyLoader {
        active: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        component: GlobalShortcut {
            name: "wallpaperSelectorToggle"
            description: "Toggle wallpaper selector"
            onPressed: {
                root.toggleWallpaperSelector();
            }
        }
    }

    LazyLoader {
        active: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        component: GlobalShortcut {
            name: "wallpaperSelectorRandom"
            description: "Select random wallpaper in current folder"
            onPressed: {
                Wallpapers.randomFromCurrentFolder();
            }
        }
    }
}
