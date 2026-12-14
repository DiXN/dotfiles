import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets

RowLayout {
    id: root

    readonly property string query: search.text.trim().toLowerCase()
    property alias filters: chips.model
    property alias currentIndex: chips.currentIndex
    default property alias trailing: trailingRow.data

    spacing: Theme.spacingM

    DankTextField {
        id: search
        Layout.preferredWidth: 260
        Layout.preferredHeight: 40
        placeholderText: "Search games"
        leftIconName: "search"
        showClearButton: true
    }

    DankFilterChips {
        id: chips
        Layout.fillWidth: true
        showCheck: false
    }

    Row {
        id: trailingRow
        spacing: Theme.spacingM
    }
}
