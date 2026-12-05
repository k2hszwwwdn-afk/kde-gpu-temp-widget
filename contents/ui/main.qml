import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    // Session-only history: { gpu: °C }
    property var history: []
    readonly property int maxPoints: 120
    readonly property int tickStep: 20
    readonly property bool transparent: plasmoid.configuration.transparentBackground
    readonly property string textCol: plasmoid.configuration.textColor
    property var graphItem: null
    property int currentGpu: 0

    Plasmoid.backgroundHints: transparent
        ? PlasmaCore.Types.NoBackground
        : PlasmaCore.Types.DefaultBackground

    function repaintGraph() {
        if (graphItem)
            graphItem.requestPaint();
    }

    preferredRepresentation: fullRepresentation

    Plasma5Support.DataSource {
        id: temp
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            // Output: "<GPU temp C>"
            const gpu = parseFloat(String(data["stdout"]).trim());
            if (!isNaN(gpu)) {
                root.currentGpu = Math.round(gpu);
                const h = root.history.slice();
                h.push({ gpu: gpu });
                if (h.length > root.maxPoints)
                    h.shift();
                root.history = h;
                root.repaintGraph();
            }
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
        implicitWidth: 420
        implicitHeight: 260

        // Dark backing like the app; only drawn when transparency is off
        Rectangle {
            anchors.fill: parent
            visible: !root.transparent
            color: "#1c1c1e"
            radius: 6
        }

        Column {
            id: legend
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 12
            spacing: 2

            PlasmaComponents.Label {
                id: legendLabel
                text: i18n("<font color='#4f5bff'>■</font> Temp (GPU): %1°C", root.currentGpu)
                textFormat: Text.RichText
                color: root.textCol
                style: root.transparent ? Text.Raised : Text.Normal
                styleColor: "#000000"
            }
        }

        Canvas {
            id: graph
            readonly property real leftPad: 84
            readonly property real topPad: 10
            readonly property real bottomPad: 24
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: legend.bottom
            anchors.bottom: parent.bottom
            anchors.topMargin: 6
            anchors.rightMargin: 14
            anchors.bottomMargin: 4
            Component.onCompleted: root.graphItem = graph

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.font = "bold " + Math.round(legendLabel.font.pixelSize) + "px \"" + legendLabel.font.family + "\"";
                ctx.textBaseline = "middle";
                ctx.fillStyle = root.textCol;
                if (root.transparent) {
                    ctx.shadowColor = "#000000";
                    ctx.shadowBlur = 2;
                }

                const plotW = width - leftPad;
                const plotH = height - topPad - bottomPad;
                const data = root.history;

                let maxVal = root.tickStep * 5;
                for (let i = 0; i < data.length; i++)
                    maxVal = Math.max(maxVal, data[i].gpu);
                const top = Math.ceil(maxVal / root.tickStep) * root.tickStep;
                const yAt = v => topPad + plotH - (v / top) * plotH;

                // Horizontal °C labels; gridlines only when not transparent
                ctx.textAlign = "left";
                for (let v = 0; v <= top; v += root.tickStep) {
                    const y = yAt(v);
                    if (!root.transparent) {
                        ctx.strokeStyle = "rgba(255,255,255,0.15)";
                        ctx.lineWidth = 1;
                        ctx.beginPath();
                        ctx.moveTo(leftPad, y);
                        ctx.lineTo(width, y);
                        ctx.stroke();
                    }
                    ctx.fillText(v + "°C", 12, y);
                }

                if (data.length < 2)
                    return;

                const colStep = plotW / (root.maxPoints - 1);
                const xAt = i => width - (data.length - 1 - i) * colStep;

                ctx.strokeStyle = "#4f5bff";
                ctx.lineWidth = 2;
                ctx.beginPath();
                for (let i = 0; i < data.length; i++) {
                    const y = yAt(data[i].gpu);
                    if (i === 0)
                        ctx.moveTo(xAt(i), y);
                    else
                        ctx.lineTo(xAt(i), y);
                }
                ctx.stroke();
            }
        }
    }
}
