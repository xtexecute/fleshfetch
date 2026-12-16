import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import "StableList.js" as StableList

Window {
    id: mainWindow
    objectName: "mainWindow"
    visible: true
    width: 390
    height: 844
    title: game.live.title || "fleshfetch"
    color: appTheme.canvas
    property string selectedTab: "click"
    ListModel { id: tabEntries; dynamicRoles: true }
    readonly property var tabs: {
        const builtins = game.catalog.builtinTabs || {}
        const vanilla = game.live.vanilla || {}
        let result = []
        if (vanilla.clicker !== false) result.push({id: "click", label: "Click"})
        const builtinPages = [
            {id: "upgrades", label: "Upgrades"},
            {id: "crates", label: "Crates"},
            {id: "rebirth", label: "Rebirth"},
            {id: "goals", label: "Goals"},
            {id: "achievements", label: "Achievements"},
            {id: "saves", label: "Saves"},
            {id: "stats", label: "Statistics"},
            {id: "settings", label: "Settings"},
            {id: "console", label: "Console"},
            {id: "leaderboard", label: "Leaderboard"},
        ].filter(function(t) {
            return t.id === "goals" ? builtins.goals === true : builtins[t.id] !== false
        })
        result = result.concat(builtinPages)
        for (const t of game.catalog.tabs || []) {
            if (t.visible !== false && !result.some(function(r) { return r.id === t.id })) result.push(t)
        }
        return result
    }
    function ensureSelectedTabVisible() {
        Qt.callLater(function() {
            for (let i = 0; i < tabButtons.count; ++i) {
                const button = tabButtons.itemAt(i)
                if (button && button.modelData.id === mainWindow.selectedTab)
                    tabsBar.ensureVisible(button.x, button.width)
            }
        })
    }
    Component.onCompleted: game.setSelectedTab(mainWindow.selectedTab)
    onTabsChanged: {
        StableList.sync(tabEntries, tabs.map(function(t) { return {id: t.id, label: t.label} }))
        if (!tabs.some(function(t) { return t.id === mainWindow.selectedTab }))
            selectedTab = tabs.length ? tabs[0].id : "saves"
    }
    onSelectedTabChanged: {
        game.setSelectedTab(mainWindow.selectedTab)
        mainWindow.ensureSelectedTabVisible()
    }
    onClosing: function(close) {
        const result = game.shutdown()
        if (result === false) close.accepted = false
    }
    Theme {
        id: appTheme
        dark: game.darkMode
        overrides: (game.catalog.tabThemes || {})[mainWindow.selectedTab] || ({})
    }
    Control {
        id: surface
        anchors.fill: parent
        font.family: appTheme.family
        font.pixelSize: 14
        palette.window: appTheme.canvas
        palette.windowText: appTheme.text
        palette.base: appTheme.surface
        palette.alternateBase: appTheme.canvas
        palette.text: appTheme.text
        palette.button: appTheme.raised
        palette.buttonText: appTheme.text
        palette.highlight: appTheme.accent
        palette.highlightedText: "#202020"
        palette.light: appTheme.hover
        palette.midlight: appTheme.raised
        palette.mid: appTheme.line
        palette.dark: appTheme.line
        palette.shadow: appTheme.line
        palette.toolTipBase: appTheme.surface
        palette.toolTipText: appTheme.text
        palette.placeholderText: appTheme.muted
        background: Rectangle { color: appTheme.canvas }
        ColumnLayout {
            id: mainLayout
            anchors.fill: parent
            anchors.topMargin: Qt.platform.os === "android" ? 16 : 6
            anchors.bottomMargin: Qt.platform.os === "android" ? 16 : 6
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 6
            PixelFrame {
                id: contentFrame
                theme: appTheme
                fillColor: appTheme.canvas
                inset: 10
                Layout.fillWidth: true
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 8
                    Loader {
                        id: workspace
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        sourceComponent: {
                            switch (mainWindow.selectedTab) {
                            case "click": return clickComponent
                            case "upgrades": return upgradesComponent
                            case "saves": return savesComponent
                            case "stats": return statsComponent
                            case "achievements": return achievementsComponent
                            case "settings": return settingsComponent
                            case "console": return consoleComponent
                            case "leaderboard": return leaderboardComponent
                            case "crates": return cratesComponent
                            case "rebirth": return rebirthComponent
                            case "goals": return goalsComponent
                            default: return modComponent
                            }
                        }
                    }
                    ModExtras {
                        theme: appTheme
                        tabId: mainWindow.selectedTab
                        Layout.fillWidth: true
                    }
                }
            }
            Text {
                text: game.status || "Ready"
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                color: appTheme.muted
                font.pixelSize: 12
                elide: Text.ElideRight
            }
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                Flickable {
                    id: tabsBar
                    objectName: "tabsBar"
                    anchors.fill: parent
                    contentWidth: tabRow.width
                    contentHeight: height
                    flickableDirection: Flickable.HorizontalFlick
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true
                    function ensureVisible(left, itemWidth) {
                        if (left < contentX) contentX = left
                        else if (left + itemWidth > contentX + width) contentX = left + itemWidth - width
                        contentX = Math.max(0, Math.min(contentX, Math.max(0, contentWidth - width)))
                    }
                    onWidthChanged: {
                        contentX = Math.max(0, Math.min(contentX, Math.max(0, contentWidth - width)))
                        mainWindow.ensureSelectedTabVisible()
                    }
                    WheelHandler {
                        onWheel: function(event) {
                            const delta = event.pixelDelta.x || event.pixelDelta.y
                                || (event.angleDelta.x || event.angleDelta.y) * 0.5
                            tabsBar.contentX = Math.max(0, Math.min(tabsBar.contentX - delta,
                                Math.max(0, tabsBar.contentWidth - tabsBar.width)))
                            event.accepted = true
                        }
                    }
                    Row {
                        id: tabRow
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Repeater {
                            id: tabButtons
                            model: tabEntries
                            delegate: PixelButton {
                                required property var model
                                readonly property var modelData: model
                                readonly property string badgeKind: (game.live.tabBadges || {})[modelData.id] || ""
                                objectName: "tab:" + modelData.id
                                theme: tabTheme
                                Theme {
                                    id: tabTheme
                                    dark: game.darkMode
                                    overrides: (game.catalog.tabThemes || {})[modelData.id] || ({})
                                }
                                tabStyle: false
                                implicitHeight: 44
                                padding: 14
                                topPadding: 10
                                bottomPadding: 10
                                text: modelData.label
                                badgeText: badgeKind === "error" ? "\u00d7" : badgeKind === "new" ? "!" : ""
                                badgeColor: badgeKind === "error"
                                    ? (tabTheme.dark ? "#ff5c66" : "#d12438")
                                    : (tabTheme.dark ? "#ffd84d" : "#c78600")
                                selected: mainWindow.selectedTab === modelData.id
                                Accessible.role: Accessible.PageTab
                                Accessible.name: text
                                onClicked: mainWindow.selectedTab = modelData.id
                                onVisualFocusChanged: if (visualFocus) tabsBar.ensureVisible(x, width)
                            }
                        }
                    }
                }
            }
        }
        Item {
            id: spriteLayer
            objectName: "spriteLayer"
            x: mainLayout.x + contentFrame.x
            y: mainLayout.y + contentFrame.y
            width: contentFrame.width
            height: contentFrame.height
            z: 20
            clip: true
            function syncViewport() {
                if (width > 0 && height > 0) {
                    game.setViewport(width, height)
                    game.setLegacyOrigin(x, y)
                }
            }
            LegacyControl { anchors.fill: parent; node: game.legacyOverlay; theme: appTheme }
            onWidthChanged: viewportTimer.restart()
            onHeightChanged: viewportTimer.restart()
            Component.onCompleted: viewportTimer.restart()
            Timer { id: viewportTimer; interval: 60; onTriggered: spriteLayer.syncViewport() }
            Repeater {
                model: game.spriteModel
                delegate: Image {
                    id: spriteImage
                    required property var spriteData
                    objectName: "sprite:" + spriteData.id
                    source: spriteData.url || ""
                    x: Number(spriteData.x || 0)
                    y: Number(spriteData.y || 0)
                    width: Number(spriteData.width || implicitWidth)
                    height: Number(spriteData.height || implicitHeight)
                    rotation: Number(spriteData.rotation || 0)
                    opacity: spriteData.opacity === undefined ? 1 : Number(spriteData.opacity)
                    visible: spriteData.visible !== false
                    smooth: false
                    MouseArea {
                        id: spriteDrag
                        anchors.fill: parent
                        enabled: spriteImage.spriteData.draggable === true
                        hoverEnabled: enabled
                        property real grabX: 0
                        property real grabY: 0
                        property real lastX: 0
                        property real lastY: 0
                        property real speedX: 0
                        property real speedY: 0
                        property double lastTime: 0
                        onPressed: function(mouse) {
                            if (!game.spriteHit(spriteImage.spriteData.id, mouse.x, mouse.y)) {
                                mouse.accepted = false
                                return
                            }
                            grabX = mouse.x
                            grabY = mouse.y
                            const point = spriteImage.mapToItem(spriteLayer, mouse.x, mouse.y)
                            lastX = point.x
                            lastY = point.y
                            speedX = 0
                            speedY = 0
                            lastTime = Date.now()
                            game.grabSprite(spriteImage.spriteData.id)
                        }
                        onPositionChanged: function(mouse) {
                            if (!pressed) return
                            const point = spriteImage.mapToItem(spriteLayer, mouse.x, mouse.y)
                            const now = Date.now()
                            const elapsed = Math.max(1, now - lastTime)
                            speedX = Math.max(-650, Math.min(650, (point.x - lastX) * 1000 / elapsed))
                            speedY = Math.max(-650, Math.min(650, (point.y - lastY) * 1000 / elapsed))
                            lastX = point.x
                            lastY = point.y
                            lastTime = now
                            game.moveSprite(spriteImage.spriteData.id, point.x - grabX, point.y - grabY)
                        }
                        onReleased: {
                            if (Date.now() - lastTime > 100) { speedX = 0; speedY = 0 }
                            game.releaseSprite(spriteImage.spriteData.id, speedX, speedY)
                        }
                        onCanceled: game.releaseSprite(spriteImage.spriteData.id, 0, 0)
                    }
                }
            }
        }
        Dialog {
            id: confirmation
            parent: Overlay.overlay
            anchors.centerIn: parent
            width: Math.min(350, mainWindow.width - 32)
            modal: true
            focus: true
            closePolicy: Popup.CloseOnEscape
            property string message: ""
            property bool pending: false
            padding: 18
            title: "Confirm"
            background: PixelFrame { theme: appTheme }
            contentItem: Text {
                text: confirmation.message
                textFormat: Text.PlainText
                color: appTheme.text
                font.pixelSize: 14
                wrapMode: Text.Wrap
            }
            header: Text {
                text: confirmation.title
                color: appTheme.text
                font.family: appTheme.mono
                font.pixelSize: 17
                font.bold: true
                wrapMode: Text.Wrap
                padding: 18
                bottomPadding: 8
            }
            footer: RowLayout {
                spacing: 8
                Item { Layout.fillWidth: true }
                PixelButton { id: cancelButton; theme: appTheme; text: "Cancel"; Layout.bottomMargin: 14; onClicked: confirmation.reject() }
                PixelButton {
                    theme: appTheme
                    text: confirmation.title === "Dismiss security warning" ? "I don't care" : "Confirm"
                    destructive: true
                    Layout.rightMargin: 14
                    Layout.bottomMargin: 14
                    onClicked: confirmation.accept()
                }
            }
            onOpened: cancelButton.forceActiveFocus()
            onAccepted: { pending = false; game.confirmPending(true) }
            onRejected: { pending = false; game.confirmPending(false) }
            onClosed: if (pending) { pending = false; game.confirmPending(false) }
        }
    }
    Connections {
        target: game
        function onConfirmationRequested(title, message) {
            confirmation.title = title
            confirmation.message = message
            confirmation.pending = true
            confirmation.open()
        }
    }
    Component { id: clickComponent; ClickPane { theme: appTheme } }
    Component { id: upgradesComponent; UpgradesPage { theme: appTheme } }
    Component { id: savesComponent; SavesPage { theme: appTheme } }
    Component { id: statsComponent; StatsPage { theme: appTheme } }
    Component { id: achievementsComponent; AchievementsPage { theme: appTheme } }
    Component { id: settingsComponent; SettingsPage { theme: appTheme } }
    Component { id: consoleComponent; ConsolePage { theme: appTheme } }
    Component { id: leaderboardComponent; LeaderboardPage { theme: appTheme } }
    Component { id: cratesComponent; CratesPage { theme: appTheme } }
    Component { id: rebirthComponent; RebirthPage { theme: appTheme } }
    Component { id: goalsComponent; GoalsPage { theme: appTheme } }
    Component { id: modComponent; ModPage { theme: appTheme; tabId: mainWindow.selectedTab } }
}
