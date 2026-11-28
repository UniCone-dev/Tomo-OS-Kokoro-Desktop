import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

// Slider + number box that stay in sync.
RowLayout {
    id: ctl
    property alias value: spin.value
    property int minimum: 0
    property int maximum: 100
    property int step: 1
    spacing: 8

    QQC2.Slider {
        Layout.preferredWidth: 160
        from: ctl.minimum
        to: ctl.maximum
        stepSize: ctl.step
        value: spin.value
        onMoved: spin.value = Math.round(value)
    }
    QQC2.SpinBox {
        id: spin
        from: ctl.minimum
        to: ctl.maximum
        stepSize: ctl.step
        editable: true
    }
}
