import QtQuick
import QtQuick.Dialogs

// Loaded on demand (Loader). Save-as dialog for notes.
FileDialog {
    id: dlg
    signal chosen(string path)
    title: "Save note as…"
    fileMode: FileDialog.SaveFile
    nameFilters: ["Text files (*.txt)", "Markdown (*.md)", "All files (*)"]
    onAccepted: dlg.chosen(decodeURIComponent(String(selectedFile).replace(/^file:\/\//, "")))
}
