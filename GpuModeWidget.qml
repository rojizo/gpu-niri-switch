import QtQuick
import Quickshell
import Quickshell.Io
import qs.Modules.Plugins

PluginComponent {
    id: root

    property bool isNvidia: false
    property bool pendingRelogin: false
    property string errorMessage: ""

    ccWidgetIcon: "developer_board"
    ccWidgetPrimaryText: "Modo GPU"
    ccWidgetSecondaryText: root.errorMessage || (root.pendingRelogin
        ? "Reinicia sesión para aplicar"
        : (root.isNvidia ? "NVIDIA" : "Integrada"))
    ccWidgetIsActive: root.isNvidia
    ccWidgetIsToggle: true

    function parseConfig(content) {
        const active = content.includes("nvidia") || content.includes("renderD129");
        root.isNvidia = active;
    }

    // Observa cambios en ~/.config/niri/includes/gpu.conf en tiempo real
    FileView {
        id: gpuConfFile
        path: Quickshell.env("HOME") + "/.config/niri/includes/gpu.conf"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.parseConfig(text())
    }

    // Lee el estado PCI sin despertar la GPU (no ejecuta nvidia-smi)
    Process {
        id: toggleProc
        command: ["bash", Qt.resolvedUrl("scripts/gpu.sh").toLocalFile(), "toggle"]
        onExited: (exitCode, exitStatus) => {
            gpuConfFile.reload();
            if (exitCode === 0) {
                root.pendingRelogin = true;
                root.errorMessage = "";
            } else {
                root.errorMessage = "Error al cambiar";
            }
        }
    }

    onCcWidgetToggled: {
        if (!toggleProc.running) {
            root.errorMessage = "";
            toggleProc.running = true;
        }
    }
}
