import QtQuick
import Quickshell
import Quickshell.Io

Rectangle {
    id: root
    implicitWidth: row.implicitWidth + 16
    implicitHeight: 28
    radius: 8
    color: isNvidia ? "#243b2a" : "#252a34"
    border.width: 1
    border.color: isNvidia ? "#76b900" : "#4c566a"

    property bool isNvidia: false
    property string powerState: "D0"
    property bool pendingRelogin: false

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
    FileView {
        id: powerStateFile
        path: "/sys/bus/pci/devices/0000:01:00.0/power_state"
        onLoaded: root.powerState = text().trim()
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: powerStateFile.reload()
    }

    Process {
        id: toggleProc
        command: [Qt.resolvedUrl("scripts/gpu.sh").toString().replace("file://", ""), "toggle"]
        onExited: {
            gpuConfFile.reload();
            powerStateFile.reload();
            root.pendingRelogin = true;
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Text {
            text: root.isNvidia ? "NV" : "iGPU"
            color: root.isNvidia ? "#76b900" : "#88c0d0"
            font.bold: true
            font.pixelSize: 12
        }

        Text {
            text: root.pendingRelogin ? "(reinicia sesión)" : root.powerState
            color: "#d8dee9"
            font.pixelSize: 11
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: toggleProc.running = true
    }
}
