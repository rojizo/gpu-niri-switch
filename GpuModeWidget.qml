import QtQuick
import Quickshell
import Quickshell.Io

Rectangle {
    id: root
    implicitWidth: row.implicitWidth + 20
    implicitHeight: 34
    radius: 10
    color: "#252a34"
    border.width: 1
    border.color: isNvidia ? "#76b900" : "#4c566a"

    property bool isNvidia: false
    property string powerState: "D0"
    property bool pendingRelogin: false
    property string errorMessage: ""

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
        command: ["bash", Qt.resolvedUrl("scripts/gpu.sh").toLocalFile(), "toggle"]
        onExited: (exitCode, exitStatus) => {
            gpuConfFile.reload();
            powerStateFile.reload();
            if (exitCode === 0) {
                root.pendingRelogin = true;
                root.errorMessage = "";
            } else {
                root.errorMessage = "Error al cambiar";
            }
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8

        Text {
            text: root.isNvidia ? "NVIDIA" : "Integrada"
            color: root.isNvidia ? "#76b900" : "#88c0d0"
            font.bold: true
            font.pixelSize: 11
        }

        Rectangle {
            width: 38
            height: 22
            radius: 11
            color: root.isNvidia ? "#76b900" : "#4c566a"
            opacity: toggleProc.running ? 0.55 : 1

            Rectangle {
                width: 18
                height: 18
                radius: 9
                y: 2
                x: root.isNvidia ? 18 : 2
                color: "#eceff4"

                Behavior on x {
                    NumberAnimation { duration: 140 }
                }
            }
        }

        Text {
            text: root.errorMessage || (root.pendingRelogin ? "reinicia sesión" : root.powerState)
            color: root.errorMessage ? "#bf616a" : "#d8dee9"
            font.pixelSize: 10
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: !toggleProc.running
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.errorMessage = "";
            toggleProc.running = true;
        }
    }
}
