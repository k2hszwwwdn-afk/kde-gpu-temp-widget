import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    readonly property bool transparent: plasmoid.configuration.transparentBackground
    readonly property string textCol: plasmoid.configuration.textColor
    readonly property bool fahrenheit: plasmoid.configuration.temperatureUnit === "fahrenheit"
    property real currentC: 0

    readonly property string displayTemp: {
        const v = fahrenheit ? currentC * 9 / 5 + 32 : currentC;
        return Math.round(v) + (fahrenheit ? "°F" : "°C");
    }

    Plasmoid.backgroundHints: transparent
        ? PlasmaCore.Types.NoBackground
        : PlasmaCore.Types.DefaultBackground

    preferredRepresentation: fullRepresentation

    Plasma5Support.DataSource {
        id: temp
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            // Output: "<GPU temp C>"
            const gpu = parseFloat(String(data["stdout"]).trim());
            if (!isNaN(gpu))
                root.currentC = gpu;
            disconnectSource(source);
        }
        function poll() {
            connectSource("nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits");
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: temp.poll()
    }

    fullRepresentation: Item {
        implicitWidth: 200
        implicitHeight: 120

        // Dark backing like the app; only drawn when transparency is off
        Rectangle {
            anchors.fill: parent
            visible: !root.transparent
            color: "#1c1c1e"
            radius: 6
        }

        Column {
            anchors.centerIn: parent
            spacing: 4

            PlasmaComponents.Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: i18n("GPU temp")
                color: root.textCol
                font.bold: true
                style: root.transparent ? Text.Raised : Text.Normal
                styleColor: "#000000"
            }

            PlasmaComponents.Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.displayTemp
                color: root.textCol
                font.pixelSize: Math.round(root.height * 0.4)
                font.bold: true
                style: root.transparent ? Text.Raised : Text.Normal
                styleColor: "#000000"
            }
        }
    }
}
