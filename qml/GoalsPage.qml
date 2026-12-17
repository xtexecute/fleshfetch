import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "CurrencyFormat.js" as CurrencyFormat
import "StableList.js" as StableList

ColumnLayout {
    id: page
    required property var theme
    spacing: 10
    ListModel { id: goals; dynamicRoles: true }
    Component.onCompleted: StableList.sync(goals, game.live.runGoals || [])
    Connections {
        target: game
        function onLiveChanged() { StableList.sync(goals, game.live.runGoals || []) }
    }

    SectionTitle { theme: page.theme; text: "Run goals" }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 8
        clip: true
        model: goals
        ScrollBar.vertical: ScrollBar {}
        delegate: PixelFrame {
            id: goalRow
            required property var model
            readonly property var modelData: model
            theme: page.theme
            width: ListView.view.width - 12
            height: details.implicitHeight + 28
            RowLayout {
                id: details
                width: parent.width
                spacing: 10
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    Text {
                        Layout.fillWidth: true
                        text: goalRow.modelData.name
                        color: page.theme.text
                        font.pixelSize: 15
                        font.bold: true
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: goalRow.modelData.description
                        color: page.theme.muted
                        font.pixelSize: 13
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }
                    ProgressBar {
                        id: progressBar
                        Layout.fillWidth: true
                        implicitHeight: 8
                        from: 0
                        to: goalRow.modelData.target
                        value: Math.min(to, goalRow.modelData.progress)
                        Accessible.name: goalRow.modelData.name
                        background: Rectangle { color: page.theme.line }
                        contentItem: Item {
                            Rectangle {
                                width: Math.round(parent.width * progressBar.visualPosition)
                                height: parent.height
                                color: page.theme.accent
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: goalRow.modelData.unavailable ? "Progress unavailable"
                            : CurrencyFormat.format(goalRow.modelData.progress, game.preferences.show_full_numbers)
                              + " / " + CurrencyFormat.format(goalRow.modelData.target, game.preferences.show_full_numbers)
                        color: page.theme.muted
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                    }
                }
                PixelButton {
                    objectName: "claimRunGoal:" + goalRow.modelData.id
                    theme: page.theme
                    text: goalRow.modelData.claimed ? "Claimed" : "Claim"
                    enabled: goalRow.modelData.canClaim
                    onClicked: game.claimRunGoal(goalRow.modelData.id)
                }
            }
        }
    }
}
