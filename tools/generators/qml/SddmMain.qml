// Tomo OS / Kokoro login screen for SDDM (Qt 6). Animated background, rounded card, shake on wrong password.
import QtQuick
import QtQuick.Controls

Item {
    id: root
    width: 1920; height: 1080

    // ---- SDDM context objects (fallbacks let the theme render outside SDDM for previews)
    readonly property bool inSddm: typeof sddm !== "undefined"
    property var users: typeof userModel !== "undefined" ? userModel : fallbackUsers
    property var sessions: typeof sessionModel !== "undefined" ? sessionModel : fallbackSessions
    ListModel { id: fallbackUsers; ListElement { name: "tomo"; realName: "Tomo" } ListElement { name: "guest"; realName: "Guest" } }
    ListModel { id: fallbackSessions; ListElement { name: "Plasma (Wayland)" } ListElement { name: "Plasma (X11)" } }
    function cfg(key, def) { return (typeof config !== "undefined" && config[key] !== undefined && config[key] !== "") ? config[key] : def }
    readonly property bool animate: cfg("Animate", "true") !== "false"
    readonly property string mode: cfg("Mode", "auto")        // auto | light | dark

    KokoroBackground {
        id: bg
        anchors.fill: parent
        timeOfDay: root.mode === "auto"
        dark: root.mode === "dark"
        animate: root.animate
        intensity: 1.0
    }
    readonly property bool night: bg.pal.night > 0.5
    readonly property color fg: night ? "#E3E8F7" : "#3E4863"
    readonly property color fgDim: night ? "#A9B3D6" : "#6C7798"
    readonly property color card: night ? "#C61E2334" : "#CCF3F6FC"
    readonly property color cardLine: night ? "#26FFFFFF" : "#99FFFFFF"

    // ---- clock
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.10
        spacing: 6
        Text { id: clock; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 112; font.weight: Font.Light; color: root.fg
               text: Qt.formatTime(new Date(), "hh:mm") }
        Text { id: dateText; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 26; color: root.fgDim
               text: Qt.formatDate(new Date(), "dddd, d MMMM") }
        Timer { interval: 1000; running: true; repeat: true; onTriggered: { clock.text = Qt.formatTime(new Date(), "hh:mm"); dateText.text = Qt.formatDate(new Date(), "dddd, d MMMM") } }
    }

    // ---- brand
    Image { source: root.night ? "images/wordmark-light.png" : "images/wordmark-dark.png"; x: 40; y: 32; width: 132; fillMode: Image.PreserveAspectFit; smooth: true }

    // ---- login card
    Item {
        id: cardHolder
        width: 440; height: card.height
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(parent.height * 0.34, Math.min(parent.height * 0.40, parent.height - card.height - 110))
        transform: Translate { id: shake }
        opacity: 0; scale: 0.94
        Component.onCompleted: appear.start()
        ParallelAnimation { id: appear
            NumberAnimation { target: cardHolder; property: "opacity"; to: 1; duration: 650; easing.type: Easing.OutCubic }
            NumberAnimation { target: cardHolder; property: "scale"; to: 1; duration: 750; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
        SequentialAnimation { id: shakeAnim
            NumberAnimation { target: shake; property: "x"; to: -18; duration: 60 }
            NumberAnimation { target: shake; property: "x"; to: 16; duration: 80 }
            NumberAnimation { target: shake; property: "x"; to: -10; duration: 70 }
            NumberAnimation { target: shake; property: "x"; to: 6; duration: 60 }
            NumberAnimation { target: shake; property: "x"; to: 0; duration: 60 } }

        Rectangle {
            id: card
            width: parent.width; height: col.implicitHeight + 64
            radius: 36; color: root.card; border.width: 1; border.color: root.cardLine

            Column {
                id: col
                width: parent.width - 64; anchors.horizontalCenter: parent.horizontalCenter
                y: 32; spacing: 18

                // avatar with animated ring
                Item {
                    width: 104; height: 104; anchors.horizontalCenter: parent.horizontalCenter
                    Rectangle { anchors.fill: parent; radius: width / 2; gradient: Gradient { GradientStop { position: 0; color: "#F4A6BA" } GradientStop { position: 0.55; color: "#8E96E6" } GradientStop { position: 1; color: "#6FC3DA" } }
                        RotationAnimator on rotation { from: 0; to: 360; duration: 14000; loops: Animation.Infinite; running: root.animate } }
                    Rectangle { anchors.centerIn: parent; width: 92; height: 92; radius: 46; color: root.night ? "#232836" : "#F3F6FC"
                        Text { anchors.centerIn: parent; font.pixelSize: 40; font.weight: Font.DemiBold; color: root.fg
                               text: userList.currentItem ? userList.currentItem.display.charAt(0).toUpperCase() : "?" } }
                }

                // user selector
                Item {
                    width: parent.width; height: 34
                    Text { id: prevU; text: "‹"; font.pixelSize: 30; color: root.fgDim; anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; visible: userList.count > 1
                        MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: userList.currentIndex = (userList.currentIndex + userList.count - 1) % userList.count } }
                    Text { id: nextU; text: "›"; font.pixelSize: 30; color: root.fgDim; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; visible: userList.count > 1
                        MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: userList.currentIndex = (userList.currentIndex + 1) % userList.count } }
                    ListView {
                        id: userList
                        anchors.fill: parent; anchors.leftMargin: 34; anchors.rightMargin: 34
                        model: root.users; orientation: ListView.Horizontal; interactive: false; clip: true
                        currentIndex: typeof userModel !== "undefined" && userModel.lastIndex >= 0 ? userModel.lastIndex : 0
                        highlightMoveDuration: 320; snapMode: ListView.SnapOneItem; highlightRangeMode: ListView.StrictlyEnforceRange
                        delegate: Item { width: userList.width; height: userList.height
                            property string userName: model.name
                            property string display: (model.realName && model.realName.length) ? model.realName : model.name
                            Text { anchors.centerIn: parent; text: parent.display; font.pixelSize: 24; font.weight: Font.Medium; color: root.fg } }
                        onCurrentIndexChanged: { passwordField.text = ""; msg.text = "" }
                    }
                }

                // password field
                Rectangle {
                    id: field
                    width: parent.width; height: 56; radius: 28
                    color: root.night ? "#33141A2C" : "#99FFFFFF"
                    border.width: passwordField.activeFocus ? 2 : 1
                    border.color: passwordField.activeFocus ? "#8E96E6" : (root.night ? "#33FFFFFF" : "#22000000")
                    Behavior on border.color { ColorAnimation { duration: 180 } }
                    TextInput {
                        id: passwordField
                        anchors.fill: parent; anchors.leftMargin: 26; anchors.rightMargin: 64
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password; passwordCharacter: "●"
                        font.pixelSize: 20; color: root.fg; selectionColor: "#8E96E6"; clip: true
                        focus: true
                        Keys.onReturnPressed: root.attempt()
                        Keys.onEnterPressed: root.attempt()
                    }
                    Text { anchors.left: parent.left; anchors.leftMargin: 26; anchors.verticalCenter: parent.verticalCenter
                           text: "Password"; font.pixelSize: 20; color: root.fgDim; opacity: passwordField.text.length ? 0 : 0.8
                           Behavior on opacity { NumberAnimation { duration: 150 } } }
                    Rectangle {
                        id: go
                        width: 44; height: 44; radius: 22; anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#8E96E6" } GradientStop { position: 1; color: "#6FC3DA" } }
                        scale: goMouse.pressed ? 0.92 : (goMouse.containsMouse ? 1.08 : 1.0)
                        Behavior on scale { NumberAnimation { duration: 120 } }
                        Text { anchors.centerIn: parent; text: "→"; font.pixelSize: 24; color: "white" }
                        MouseArea { id: goMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.attempt() }
                    }
                }
                Text { id: msg; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 16; color: "#E8707C"; text: ""; height: text.length ? implicitHeight : 0 }

                // session
                Item {
                    width: parent.width; height: 24
                    Text { id: sessLabel; anchors.centerIn: parent; font.pixelSize: 15; color: root.fgDim
                           text: sessionList.currentItem ? sessionList.currentItem.sname : ""
                           MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: sessionList.currentIndex = (sessionList.currentIndex + 1) % Math.max(1, sessionList.count) } }
                    ListView { id: sessionList; visible: false; width: 10; height: 10; model: root.sessions
                        currentIndex: typeof sessionModel !== "undefined" && sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
                        delegate: Item { width: 10; height: 10; property string sname: model.name } }
                }
            }
        }
    }

    // ---- power buttons
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 42
        spacing: 16
        Repeater {
            model: [ { label: "Sleep", act: "suspend", can: "canSuspend" }, { label: "Restart", act: "reboot", can: "canReboot" }, { label: "Shut down", act: "powerOff", can: "canPowerOff" } ]
            Rectangle {
                visible: !root.inSddm || sddm[modelData.can]
                width: pl.implicitWidth + 40; height: 42; radius: 21
                color: pm.containsMouse ? (root.night ? "#44FFFFFF" : "#CCFFFFFF") : (root.night ? "#22FFFFFF" : "#88FFFFFF")
                border.width: 1; border.color: root.cardLine
                scale: pm.pressed ? 0.95 : 1
                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on scale { NumberAnimation { duration: 100 } }
                Text { id: pl; anchors.centerIn: parent; text: modelData.label; font.pixelSize: 16; color: root.fg }
                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: { if (root.inSddm) sddm[modelData.act]() } }
            }
        }
    }

    function attempt() {
        if (!userList.currentItem) return
        msg.text = ""
        if (root.inSddm) sddm.login(userList.currentItem.userName, passwordField.text, sessionList.currentIndex)
        else { shakeAnim.start(); msg.text = "Preview: login is disabled" }
    }
    Connections {
        target: root.inSddm ? sddm : null
        function onLoginFailed() { passwordField.text = ""; msg.text = "That password didn't work"; shakeAnim.start(); passwordField.forceActiveFocus() }
        function onLoginSucceeded() { fadeOut.start() }
    }
    NumberAnimation { id: fadeOut; target: root; property: "opacity"; to: 0; duration: 500 }
    Component.onCompleted: passwordField.forceActiveFocus()
}
