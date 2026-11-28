import QtQuick
import QtQuick.Dialogs

// Loaded on demand (Loader) so a missing QtQuick.Dialogs module never breaks the settings page.
FolderDialog {
    id: dlg
    signal chosen(string path)
    title: "Choose a folder"
    onAccepted: dlg.chosen(decodeURIComponent(String(selectedFolder).replace(/^file:\/\//, "")))
}
