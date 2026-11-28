import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "Kokoro.js" as K

PlasmoidItem {
    id: root

    // The black box fix: do not let Plasma paint its own (dark) frame behind the card.
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    width: 282
    height: 330
    Layout.minimumWidth: 140
    Layout.minimumHeight: 120
    Layout.preferredWidth: 282
    Layout.preferredHeight: 330

    readonly property var cfg: plasmoid.configuration
    readonly property string family: cfg.fontFamily.length > 0 ? cfg.fontFamily : Qt.application.font.family
    readonly property color overlayText: cfg.textColor

    property var order: []
    property int pos: 0
    property bool showA: true
    property Item waiting: null
    property bool waitInstant: false
    property string caption: ""
    readonly property int orderMode: cfg.order
    onOrderModeChanged: rebuildOrder()

    readonly property string folderUrl: {
        var path = String(cfg.folderPath).trim();
        if (path.length === 0) return "file:///tmp";
        if (path.indexOf("file://") === 0) return path;
        if (path.charAt(0) === "/") return "file://" + path;
        return "file:///" + path;
    }

    FolderListModel {
        id: files
        folder: root.folderUrl
        showDirs: false
        showDotAndDotDot: false
        sortField: FolderListModel.Name
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp", "*.gif", "*.PNG", "*.JPG", "*.JPEG", "*.WEBP", "*.BMP", "*.GIF"]
        onCountChanged: root.rebuildOrder()
    }

    function rebuildOrder() {
        var n = files.count;
        var a = [];
        for (var i = 0; i < n; i++) a.push(i);
        if (cfg.order === 1) {
            for (var j = a.length - 1; j > 0; j--) {
                var k = Math.floor(Math.random() * (j + 1));
                var t = a[j]; a[j] = a[k]; a[k] = t;
            }
        }
        order = a;
        pos = 0;
        if (n > 0) go(a[0], true);
        else { imgA.source = ""; imgB.source = ""; caption = ""; }
    }

    function go(i, instant) {
        if (i < 0 || i >= files.count) return;
        var nxt = showA ? imgB : imgA;
        nxt.source = "";
        waiting = nxt;
        waitInstant = instant;
        caption = files.get(i, "fileBaseName");
        var u = files.get(i, "fileUrl");
        if (!u) u = files.get(i, "fileURL");
        nxt.source = u;
        if (nxt.status === Image.Ready) imageReady(nxt);
    }

    function step(d) {
        if (order.length < 2) return;
        pos = (pos + d + order.length) % order.length;
        go(order[pos], false);
    }

    function imageReady(img) {
        if (waiting !== img) return;
        waiting = null;
        transitionTo(img, img === imgA ? imgB : imgA, waitInstant);
    }

    function transitionTo(next, cur, instant) {
        fadeAnim.stop(); slideAnim.stop(); kenAnim.stop();
        var t = cfg.transition;
        var ms = Math.max(100, cfg.transitionMs);
        cur.x = 0; next.x = 0; next.scale = 1.0;
        next.z = 1; cur.z = 0;
        showA = (next === imgA);
        if (instant || t === 3 || cur.source.toString() === "") {
            next.opacity = 1; cur.opacity = 0; cur.scale = 1.0;
            return;
        }
        if (t === 1) {
            next.opacity = 1;
            slideAnim.inItem = next; slideAnim.outItem = cur; slideAnim.dur = ms;
            slideAnim.start();
        } else {
            fadeAnim.inItem = next; fadeAnim.outItem = cur; fadeAnim.dur = ms;
            fadeAnim.start();
            if (t === 2) {
                kenAnim.target = next;
                kenAnim.duration = Math.max(3, cfg.rotationSeconds) * 1000 + ms;
                kenAnim.start();
            }
        }
    }

    Timer {
        interval: Math.max(3, Number(cfg.rotationSeconds) || 8) * 1000
        running: files.count > 1 && !(cfg.pauseOnHover && hover.hovered)
        repeat: true
        onTriggered: root.step(1)
    }

    ParallelAnimation {
        id: fadeAnim
        property Item inItem: null
        property Item outItem: null
        property int dur: 700
        NumberAnimation { target: fadeAnim.inItem; property: "opacity"; from: 0; to: 1; duration: fadeAnim.dur; easing.type: Easing.InOutQuad }
        NumberAnimation { target: fadeAnim.outItem; property: "opacity"; from: 1; to: 0; duration: fadeAnim.dur; easing.type: Easing.InOutQuad }
        onFinished: if (outItem) outItem.scale = 1.0
    }
    ParallelAnimation {
        id: slideAnim
        property Item inItem: null
        property Item outItem: null
        property int dur: 700
        NumberAnimation { target: slideAnim.inItem; property: "x"; from: stage.width; to: 0; duration: slideAnim.dur; easing.type: Easing.OutCubic }
        NumberAnimation { target: slideAnim.outItem; property: "x"; from: 0; to: -stage.width * 0.35; duration: slideAnim.dur; easing.type: Easing.OutCubic }
        NumberAnimation { target: slideAnim.outItem; property: "opacity"; from: 1; to: 0; duration: slideAnim.dur; easing.type: Easing.InQuad }
        onFinished: if (outItem) outItem.x = 0
    }
    NumberAnimation { id: kenAnim; property: "scale"; from: 1.0; to: 1.10; easing.type: Easing.Linear }

    GlassCard {
        id: card
        anchors.fill: parent
        baseColor: cfg.backgroundColor
        gradientColor: cfg.backgroundColor2
        gradientEnabled: cfg.useGradient
        gradientDirection: cfg.gradientDirection
        fillOpacity: cfg.opacity / 100.0
        radius: cfg.cornerRadius
        borderWidth: cfg.borderWidth
        borderColor: cfg.borderColor
        borderOpacity: cfg.borderOpacity / 100.0
        shadowEnabled: cfg.shadowEnabled
        shadowStrength: cfg.shadowStrength / 100.0
        shineStyle: cfg.shineStyle
        shineStrength: cfg.shineStrength / 100.0
        shineOnTop: true

        Item {
            id: frame
            anchors.fill: parent
            anchors.margins: cfg.padding

            readonly property real photoRadius: Math.max(0, cfg.cornerRadius - cfg.padding)

            Item {
                id: stage
                anchors.fill: parent
                clip: true
                visible: !(maskLoader.status === Loader.Ready && maskLoader.active)

                Image {
                    id: imgA
                    width: stage.width; height: stage.height
                    fillMode: cfg.fillMode === 0 ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                    asynchronous: true
                    cache: true
                    smooth: true
                    clip: true
                    opacity: 0
                    onStatusChanged: if (status === Image.Ready) root.imageReady(imgA)
                }
                Image {
                    id: imgB
                    width: stage.width; height: stage.height
                    fillMode: cfg.fillMode === 0 ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                    asynchronous: true
                    cache: true
                    smooth: true
                    clip: true
                    opacity: 0
                    onStatusChanged: if (status === Image.Ready) root.imageReady(imgB)
                }
            }

            // rounded photo corners (optional, needs QtQuick.Effects)
            Loader {
                id: maskLoader
                anchors.fill: parent
                active: cfg.roundPhoto && frame.photoRadius > 0
                source: "PhotoMask.qml"
                onLoaded: { item.source = stage; item.radius = Qt.binding(function () { return frame.photoRadius; }); }
            }

            // empty state
            ColumnLayout {
                anchors.centerIn: parent
                visible: files.count === 0
                spacing: 6
                width: parent.width - 20
                Text { text: "▧"; color: "#34343B"; opacity: 0.5; font.pixelSize: 34; Layout.alignment: Qt.AlignHCenter }
                Text {
                    Layout.fillWidth: true
                    text: String(cfg.folderPath).length === 0
                        ? i18n("Choose an image folder in the widget settings")
                        : i18n("No images found in this folder")
                    color: "#34343B"
                    opacity: 0.72
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            // caption
            Rectangle {
                visible: cfg.showCaption && root.caption.length > 0
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.margins: 10
                radius: 9
                color: Qt.rgba(0.08, 0.10, 0.15, 0.48)
                width: Math.min(parent.width - 90, capText.implicitWidth + 16)
                height: capText.implicitHeight + 8
                Text {
                    id: capText
                    anchors.centerIn: parent
                    width: parent.width - 16
                    text: root.caption
                    color: root.overlayText
                    font.pixelSize: 11
                    font.family: root.family
                    elide: Text.ElideRight
                }
            }

            // counter
            Rectangle {
                visible: cfg.showCounter && root.order.length > 1
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 10
                radius: 9
                color: Qt.rgba(0.08, 0.10, 0.15, 0.48)
                width: counter.implicitWidth + 14
                height: counter.implicitHeight + 8
                Text {
                    id: counter
                    anchors.centerIn: parent
                    text: (root.pos + 1) + " / " + root.order.length
                    color: root.overlayText
                    font.pixelSize: 10
                    font.family: root.family
                }
            }

            HoverHandler { id: hover }
            TapHandler { onTapped: if (cfg.clickToAdvance) root.step(1) }
            WheelHandler {
                onWheel: (event) => { if (cfg.wheelToNavigate) root.step(event.angleDelta.y > 0 ? -1 : 1); }
            }
        }
    }
}
