import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "CurrencyFormat.js" as CurrencyFormat

ColumnLayout {
    id: pane
    required property var theme
    property var live: game.live
    property var preferences: game.preferences
    spacing: 12
    SectionTitle { theme: pane.theme; text: pane.live.title || "fleshfetch"; Layout.fillWidth: true; font.pixelSize: 22 }
    RowLayout {
        Layout.fillWidth: true
        Text { text: pane.live.saveName || "No active save"; color: pane.theme.muted; font.pixelSize: 14; Layout.fillWidth: true; elide: Text.ElideRight }
        Switch {
            text: "Full"
            checked: pane.preferences.show_full_numbers === true
            Accessible.name: "Show full currency amounts"
            ToolTip.visible: hovered
            ToolTip.text: checked ? "Show abbreviated amounts" : "Show full amounts"
            onClicked: game.setPreference("show_full_numbers", checked)
        }
    }
    ScrollView {
        id: currencyScroll
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(currencyRows.implicitHeight, pane.height * 0.34)
        contentWidth: availableWidth
        clip: true
        Grid {
            id: currencyRows
            objectName: "currencyTiles"
            width: currencyScroll.availableWidth
            columns: Math.max(1, Math.floor((width + 8) / 132))
            columnSpacing: 8
            rowSpacing: 8
            Repeater {
                model: pane.live.currencies || []
                delegate: PixelFrame {
                    required property var modelData
                    theme: pane.theme
                    width: (currencyRows.width - (currencyRows.columns - 1) * currencyRows.columnSpacing) / currencyRows.columns
                    height: 128
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 2
                        Text { text: modelData.name || modelData.id; color: pane.theme.muted; font.pixelSize: 14; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; Layout.fillWidth: true }
                        Text {
                            text: pane.amount(modelData.amount)
                            color: pane.theme.text
                            font.family: pane.theme.mono
                            font.pixelSize: 22
                            font.bold: true
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: 12
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            HoverHandler { id: amountHover }
                            ToolTip.visible: amountHover.hovered
                            ToolTip.text: CurrencyFormat.format(modelData.amount, true)
                        }
                        Text { text: pane.amount(modelData.cpc) + " / click\n" + pane.amount(modelData.cps) + " / sec"; color: pane.theme.muted; font.pixelSize: 12; Layout.fillWidth: true; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight }
                    }
                }
            }
        }
    }
    PixelFrame {
        theme: pane.theme
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 120
        inset: 8
        Item {
            id: stage
            objectName: "clickStage"
            anchors.fill: parent
            clip: true
            property int particleCursor: 0
            property int dropletCursor: 0
            property int burstCursor: 0
            property int gainCursor: 0
            property int crateCursor: 0
            property int mintLeafCursor: 0
            property real lastClickX: width / 2
            property real lastClickY: height / 2
            property var streak: (pane.live.progression || {}).streak || ({fill: 0, multiplier: 1})
            readonly property string cosmetic: (pane.live.progression || {}).selectedCosmetic || ""
            readonly property string cosmeticRarity: (pane.live.progression || {}).cosmeticRarity || ""
            readonly property int cosmeticRank: Number((pane.live.progression || {}).cosmeticRank ?? -1)
            readonly property int commonPixelScale: Math.max(1, Math.round(fleshArt.paintedWidth / 150))
            readonly property int rosePixelScale: Math.max(1, Math.floor(Math.min(width, height) / 120))
            readonly property real maxTilt: cosmetic === "wobble" ? 55 : 12
            property real wobbleAngle: 0
            property real wobbleVelocity: 0
            property real magnetPull: 0
            property real magnetSwing: 0
            property real tagAngle: 24
            property real tagVelocity: 0
            property real mintShakeAngle: 0
            property real skyLift: 0
            property real confusionPhase: 0
            NumberAnimation on confusionPhase {
                running: stage.cosmetic === "violet"
                from: 0
                to: 6.2831853
                duration: 4200
                loops: Animation.Infinite
            }
            readonly property real clockworkSize: Math.min(width * 0.96, height * 0.9)
            onCosmeticChanged: Qt.callLater(function() {
                wobbleMotion.stop()
                magnetSnap.stop()
                tagMotion.stop()
                mintShake.stop()
                skyLiftAnim.stop()
                wobbleAngle = 0
                wobbleVelocity = 0
                magnetPull = 0
                magnetSwing = 0
                tagAngle = 24
                tagVelocity = 0
                mintShakeAngle = 0
                skyLift = 0
                compressionBounce.stop()
                compression.xScale = 1
                compression.yScale = 1
                fleshImpulse.rotation = 0
                clickTarget.fleshPressed = false
                fleshSpin.rotation = 0
                if (cosmetic !== "hologram") fleshArt.opacity = 1
            })
            function formatGain(amount) {
                const value = Number(amount || 0)
                if (value >= 1e12) return "+" + (value / 1e12).toFixed(1) + "T"
                if (value >= 1e9) return "+" + (value / 1e9).toFixed(1) + "B"
                if (value >= 1e6) return "+" + (value / 1e6).toFixed(1) + "M"
                if (value >= 1e3) return "+" + (value / 1e3).toFixed(1) + "K"
                const shown = Math.abs(value - Math.round(value)) < 0.01 ? Math.round(value) : value
                return "+" + shown.toLocaleString(Qt.locale(), 'f', shown % 1 === 0 ? 0 : 1)
            }
            function popup(x, y, label, color, large) {
                const item = gainTexts.itemAt(gainCursor)
                gainCursor = (gainCursor + 1) % gainTexts.count
                if (item) item.launch(x, y, label, color, large)
            }
            function spawnCrate(dropId, kind, tier) {
                const crate = fallingCrates.itemAt(crateCursor)
                crateCursor = (crateCursor + 1) % fallingCrates.count
                if (crate) crate.launch(dropId, tier, lastClickX, lastClickY, height)
                else game.collectCrateDrop(dropId)
            }
            function burst(x, y) {
                for (let i = 0; i < 12; ++i) {
                    const particle = whiteBurst.itemAt(burstCursor)
                    burstCursor = (burstCursor + 1) % whiteBurst.count
                    const angle = Math.random() * Math.PI * 2
                    if (particle) particle.launch(x, y, Math.cos(angle) * (20 + Math.random() * 48),
                                                   Math.sin(angle) * (18 + Math.random() * 35) - 15)
                }
            }
            function react(hitX, hitY, outcome) {
                if (cosmetic === "temporal_echo" && temporalEchoLoader.item) {
                    const local = fleshArt.mapFromItem(stage, hitX, hitY)
                    temporalEchoLoader.item.recordHit(local.x / fleshArt.width, local.y / fleshArt.height)
                }
                if (cosmetic !== "fishbowl" && cosmetic !== "blacksmith" && cosmetic !== "zero_gravity"
                        && cosmetic !== "event_horizon" && cosmetic !== "tidal_planet" && cosmetic !== "snow_globe"
                        && cosmetic !== "lava_lamp" && cosmetic !== "marionette")
                    compressionBounce.restart()
                if (cosmetic === "magnet") magnetSnap.restart()
                if (cosmetic === "ticket_roll" && ticketRollLoader.item) ticketRollLoader.item.react()
                if (cosmetic === "sky" && skyArtLoader.item) {
                    skyArtLoader.item.react()
                    skyLiftAnim.restart()
                }
                if (cosmetic === "hologram" && hologramLoader.item) hologramLoader.item.react()
                if (cosmetic === "thunderhead" && thunderheadLoader.item) thunderheadLoader.item.react()
                if (cosmetic === "pinball" && pinballLoader.item) {
                    const point = stage.mapToItem(pinballLoader.item, hitX, hitY)
                    pinballLoader.item.react(point.x, point.y)
                }
                if (cosmetic === "slot_machine" && slotMachineLoader.item) slotMachineLoader.item.react()
                if (cosmetic === "blacksmith" && blacksmithLoader.item) {
                    blacksmithLoader.item.react()
                }
                if (cosmetic === "comet" && cometLoader.item) cometLoader.item.react()
                if (cosmetic === "rose" && roseArtLoader.item) roseArtLoader.item.react()
                if (cosmetic === "sunlight" && sunlightLoader.item) sunlightLoader.item.strike(hitX / width, hitY / height)
                if (cosmetic === "event_horizon" && eventHorizonLoader.item) eventHorizonLoader.item.strike(hitX, hitY)
                if (cosmetic === "tidal_planet" && tidalPlanetLoader.item) tidalPlanetLoader.item.strike(hitX, hitY)
                if (cosmetic === "snow_globe" && snowGlobeLoader.item) {
                    const point = snowGlobeLoader.item.mapFromItem(stage, hitX, hitY)
                    snowGlobeLoader.item.strike(point.x, point.y)
                }
                if (cosmetic === "lava_lamp" && lavaLampLoader.item) {
                    const point = lavaLampLoader.item.mapFromItem(stage, hitX, hitY)
                    lavaLampLoader.item.strike(point.x, point.y)
                }
                if (cosmetic === "marionette" && marionetteLoader.item) {
                    const point = marionetteLoader.item.mapFromItem(stage, hitX, hitY)
                    const uv = marionetteLoader.item.texturePoint(point.x, point.y)
                    marionetteLoader.item.strike(uv.x, uv.y)
                }
                if (cosmetic === "neon_outline" && neonOutlineLoader.item) {
                    const local = fleshArt.mapFromItem(stage, hitX, hitY)
                    neonOutlineLoader.item.strike(local.x / fleshArt.width, local.y / fleshArt.height)
                }
                if (cosmetic === "star_map" && starMapLoader.item) {
                    const local = fleshArt.mapFromItem(stage, hitX, hitY)
                    starMapLoader.item.strike(local.x / fleshArt.width, local.y / fleshArt.height)
                }
                if (cosmetic === "deep_blue" && deepBlueLoader.item) {
                    const local = fleshArt.mapFromItem(stage, hitX, hitY)
                    deepBlueLoader.item.strike(local.x / fleshArt.width, local.y / fleshArt.height, hitX, hitY)
                }
                if (cosmetic === "aurora_ribbon" && auroraLoader.item) {
                    const local = auroraLoader.item.mapFromItem(stage, hitX, hitY)
                    auroraLoader.item.strike(local.x, local.y)
                }
                if (cosmetic === "sundial" && sundialLoader.item) sundialLoader.item.advance()
                if (cosmetic === "prism_rain" && prismRainLoader.item) prismRainLoader.item.strike(hitX, hitY)
                if (cosmetic === "lightbox" && lightboxLoader.item) {
                    const local = fleshArt.mapFromItem(stage, hitX, hitY)
                    lightboxLoader.item.expose(local.x / fleshArt.width, local.y / fleshArt.height)
                }
                if (cosmetic === "firefly_jar" && fireflyJarLoader.item) {
                    const point = fireflyJarLoader.item.mapFromItem(stage, hitX, hitY)
                    fireflyJarLoader.item.stir(point.x, point.y)
                }
                if (cosmetic === "opal" && opalLoader.item) {
                    const local = fleshArt.mapFromItem(stage, hitX, hitY)
                    opalLoader.item.strike(local.x / fleshArt.width, local.y / fleshArt.height, hitX, hitY)
                }
                if (cosmetic === "stained_glass" && stainedGlassLoader.item) {
                    const local = fleshArt.mapFromItem(stage, hitX, hitY)
                    stainedGlassLoader.item.strike(local.x / fleshArt.width, local.y / fleshArt.height)
                }
                if (cosmetic === "sandcastle" && sandcastleLoader.item) {
                    const local = fleshArt.mapFromItem(stage, hitX, hitY)
                    sandcastleLoader.item.crumble(local.x / fleshArt.width)
                }
                if (cosmetic === "shadow_twin" && shadowTwinLoader.item) {
                    const local = fleshArt.mapFromItem(stage, hitX, hitY)
                    shadowTwinLoader.item.react(local.x / fleshArt.width, local.y / fleshArt.height)
                }
                if (cosmetic === "liquid_metal" && liquidMetalMotionLoader.item) {
                    const local = fleshArt.mapFromItem(stage, hitX, hitY)
                    liquidMetalMotionLoader.item.strike(local.x / fleshArt.width, local.y / fleshArt.height)
                }
                if (cosmetic === "zero_gravity" && zeroGravityLoader.item) {
                    const local = fleshArt.mapFromItem(stage, hitX, hitY)
                    zeroGravityLoader.item.kick(local.x / fleshArt.width, local.y / fleshArt.height, hitX, hitY)
                }
                if (cosmetic === "clockwork" && clockworkLoader.item) clockworkLoader.item.advance()
                if (cosmetic === "cat") game.playEffectSound("cat")
                if (cosmetic === "mint") {
                    mintShake.restart()
                    game.playEffectSound("mint")
                    const count = Math.random() < 0.5 ? 1 : 2
                    for (let i = 0; i < count; ++i) {
                        const leaf = mintLeaves.itemAt(mintLeafCursor)
                        mintLeafCursor = (mintLeafCursor + 1) % mintLeaves.count
                        const sources = [[0.28, 0.23, -1], [0.72, 0.20, 1],
                                         [0.36, 0.52, -1], [0.66, 0.66, 1]]
                        const source = sources[Math.floor(Math.random() * sources.length)]
                        const origin = mintPlant.mapToItem(stage,
                            mintPlant.width * source[0], mintPlant.height * source[1])
                        if (leaf) leaf.launch(origin.x, origin.y, source[2])
                    }
                }
                if (uncommonArtLoader.item) uncommonArtLoader.item.react()
                if (cosmetic === "price_tag") {
                    tagVelocity = Math.max(-9, Math.min(9, tagVelocity + (Math.random() < 0.5 ? -5 : 5)))
                    tagMotion.start()
                }
                if (cosmetic === "fishbowl") {
                    const point = bowl.mapFromItem(stage, hitX, hitY)
                    fishMotion.kick(point.x / bowl.width, point.y / bowl.height)
                }
                let direction = Math.random() < 0.5 ? -1 : 1
                if (cosmetic === "clockwork" || cosmetic === "fishbowl" || cosmetic === "blacksmith"
                        || cosmetic === "liquid_metal" || cosmetic === "zero_gravity" || cosmetic === "event_horizon"
                        || cosmetic === "tidal_planet" || cosmetic === "snow_globe" || cosmetic === "lava_lamp"
                        || cosmetic === "marionette") {
                    fleshImpulse.rotation = 0
                } else if (cosmetic === "wobble") {
                    if (Math.abs(wobbleAngle) > maxTilt * 0.7 && Math.sign(wobbleAngle) === direction)
                        direction = -direction
                    wobbleVelocity = Math.max(-25, Math.min(25, wobbleVelocity + direction * (12 + Math.random() * 6)))
                    wobbleMotion.start()
                } else {
                    const step = 4 + Math.random() * 5
                    if (Math.abs(fleshImpulse.rotation + direction * step) > maxTilt)
                        direction = -direction
                    fleshImpulse.rotation = Math.max(-maxTilt, Math.min(maxTilt, fleshImpulse.rotation + direction * step))
                }
                if (outcome && outcome.gain > 0) {
                    const label = formatGain(outcome.gain)
                    const tint = outcome.critical ? "#ffdf79" : "#ffffff"
                    if (cosmetic === "event_horizon" && eventHorizonLoader.item)
                        eventHorizonLoader.item.showGain(hitX, hitY - 24, label, tint, outcome.critical)
                    else
                        popup(hitX, hitY - 24, label, tint, outcome.critical)
                }
                if (cosmetic === "fishbowl" || cosmetic === "zero_gravity" || cosmetic === "event_horizon"
                        || cosmetic === "deep_blue" || cosmetic === "tidal_planet" || cosmetic === "snow_globe"
                        || cosmetic === "lava_lamp") return
                const magnetItem = magnetArtLoader.item
                const magneticPoint = cosmetic === "magnet" && magnetItem
                    ? magnetItem.mapToItem(stage, magnetItem.width * 0.72, magnetItem.height * 0.32) : null
                for (let i = 0; i < 5; ++i) {
                    const particle = flecks.itemAt(particleCursor)
                    particleCursor = (particleCursor + 1) % flecks.count
                    const angle = Math.random() * Math.PI * 2
                    const distance = 24 + Math.random() * 32
                    particle.launch(hitX + (Math.random() - 0.5) * 8,
                                    hitY + (Math.random() - 0.5) * 8,
                                    magneticPoint ? magneticPoint.x - hitX + (Math.random() - 0.5) * 18 : Math.cos(angle) * distance,
                                    magneticPoint ? magneticPoint.y - hitY + (Math.random() - 0.5) * 18 : Math.sin(angle) * distance - 16)
                }
                if (cosmetic === "gold" && goldCoinPileLoader.item) {
                    goldCoinPileLoader.item.launch(hitX, hitY, outcome.streakFill)
                    return
                }
                for (let i = 0; i < 2; ++i) {
                    const drop = droplets.itemAt(dropletCursor)
                    dropletCursor = (dropletCursor + 1) % droplets.count
                    if (drop) drop.launch(hitX + (Math.random() - 0.5) * 12, hitY,
                        cosmetic === "sandcastle" && sandStreakLoader.item ? height - sandStreakLoader.item.rise
                        : height * (1 - 0.84 * Math.min(1, (streak.fill || 0) / 100)))
                }
            }
            SequentialAnimation {
                id: mintShake
                NumberAnimation { target: stage; property: "mintShakeAngle"; from: 0; to: -10; duration: 65; easing.type: Easing.OutCubic }
                NumberAnimation { target: stage; property: "mintShakeAngle"; to: 7; duration: 115; easing.type: Easing.OutCubic }
                NumberAnimation { target: stage; property: "mintShakeAngle"; to: -3; duration: 125; easing.type: Easing.OutCubic }
                NumberAnimation { target: stage; property: "mintShakeAngle"; to: 0; duration: 180; easing.type: Easing.OutCubic }
            }
            SequentialAnimation {
                id: skyLiftAnim
                NumberAnimation { target: stage; property: "skyLift"; to: -6 * stage.commonPixelScale; duration: 95; easing.type: Easing.OutCubic }
                NumberAnimation { target: stage; property: "skyLift"; to: 0; duration: 420; easing.type: Easing.OutBack }
            }
            Timer {
                id: tagMotion
                interval: 16
                repeat: true
                onTriggered: {
                    stage.tagVelocity = (stage.tagVelocity + (24 - stage.tagAngle) * 0.055) * 0.94
                    stage.tagAngle = Math.max(-5, Math.min(53, stage.tagAngle + stage.tagVelocity))
                    if (Math.abs(stage.tagAngle - 24) < 0.08 && Math.abs(stage.tagVelocity) < 0.08) {
                        stage.tagAngle = 24
                        stage.tagVelocity = 0
                        stop()
                    }
                }
            }
            SequentialAnimation {
                id: magnetSnap
                ParallelAnimation {
                    NumberAnimation { target: stage; property: "magnetPull"; from: 0; to: 1; duration: 75; easing.type: Easing.OutCubic }
                    NumberAnimation { target: stage; property: "magnetSwing"; from: 0; to: -12; duration: 75; easing.type: Easing.OutCubic }
                }
                ParallelAnimation {
                    NumberAnimation { target: stage; property: "magnetPull"; to: 0; duration: 260; easing.type: Easing.OutBack }
                    NumberAnimation { target: stage; property: "magnetSwing"; to: 0; duration: 260; easing.type: Easing.OutBack }
                }
            }
            Loader {
                id: sunlightLoader
                anchors.fill: parent
                active: stage.cosmetic === "sunlight"
                sourceComponent: SunlightArt {
                    anchors.fill: parent
                    visible: true
                    sparkLayer: sunlightSparks
                }
            }
            Loader {
                id: eventHorizonLoader
                anchors.fill: parent
                active: stage.cosmetic === "event_horizon"
                sourceComponent: EventHorizonArt {
                    anchors.fill: parent
                    visible: true
                    source: pane.live.imageUrl || "../flesh.png"
                    fontFamily: pane.theme.mono
                    fill: Number(stage.streak.fill || 0)
                }
            }
            Loader {
                id: starMapLoader
                anchors.fill: parent
                active: stage.cosmetic === "star_map"
                sourceComponent: StarMapArt {
                    anchors.fill: parent
                    visible: true
                    fill: Number(stage.streak.fill || 0)
                }
            }
            Loader {
                id: deepBlueLoader
                anchors.fill: parent
                active: stage.cosmetic === "deep_blue"
                sourceComponent: DeepBlueArt {
                    anchors.fill: parent
                    visible: true
                    frontLayer: deepBlueFront
                    fill: Number(stage.streak.fill || 0)
                }
            }
            Loader {
                id: tidalPlanetLoader
                anchors.fill: parent
                active: stage.cosmetic === "tidal_planet"
                sourceComponent: TidalPlanetArt {
                    anchors.fill: parent
                    visible: true
                    fill: Number(stage.streak.fill || 0)
                }
            }
            Loader {
                id: streakLiquidLoader
                anchors.fill: parent
                active: stage.cosmetic !== "gold" && stage.cosmetic !== "sandcastle"
                    && stage.cosmetic !== "opal" && stage.cosmetic !== "event_horizon"
                    && stage.cosmetic !== "star_map" && stage.cosmetic !== "aurora_ribbon"
                    && stage.cosmetic !== "deep_blue"
                    && stage.cosmetic !== "tidal_planet"
                    && stage.cosmetic !== "neon_outline"
                    && stage.cosmetic !== "snow_globe"
                    && stage.cosmetic !== "lava_lamp"
                sourceComponent: StreakLiquid {
                    anchors.fill: parent
                    visible: true
                    fill: Number(stage.streak.fill || 0)
                    mercury: stage.cosmetic === "liquid_metal"
                }
            }
            Loader {
                id: opalStreakLoader
                anchors.fill: parent
                active: stage.cosmetic === "opal"
                sourceComponent: OpalStreak {
                    anchors.fill: parent
                    visible: true
                    fill: Number(stage.streak.fill || 0)
                }
            }
            Loader {
                id: neonStreakLoader
                anchors.fill: parent
                active: stage.cosmetic === "neon_outline"
                sourceComponent: MaterialStreak {
                    anchors.fill: parent
                    fill: Number(stage.streak.fill || 0)
                    time: neonOutlineLoader.item ? neonOutlineLoader.item.time : 0
                    energy: neonOutlineLoader.item ? neonOutlineLoader.item.energy : 0
                }
            }
            Loader {
                id: lavaStreakLoader
                anchors.fill: parent
                active: stage.cosmetic === "lava_lamp"
                sourceComponent: MaterialStreak {
                    anchors.fill: parent
                    material: 2
                    fill: Number(stage.streak.fill || 0)
                    time: lavaLampLoader.item ? lavaLampLoader.item.time : 0
                    energy: lavaLampLoader.item ? lavaLampLoader.item.energy : 0
                }
            }
            Item {
                id: auroraPool
                anchors.fill: parent
            }
            Loader {
                id: sandStreakLoader
                anchors.fill: parent
                active: stage.cosmetic === "sandcastle"
                sourceComponent: SandcastleStreak {
                    anchors.fill: parent
                    visible: true
                    fill: Number(stage.streak.fill || 0)
                }
            }
            Loader {
                id: snowGlobeLoader
                active: stage.cosmetic === "snow_globe"
                sourceComponent: SnowGlobeArt {
                    visible: true
                    fill: Number(stage.streak.fill || 0)
                    source: pane.live.imageUrl || "../flesh.png"
                    pixelSize: Math.max(1, Math.floor(Math.min(stage.width / 122, stage.height / 140)))
                    x: Math.round((stage.width - width) / 2)
                    y: Math.round((stage.height - height) / 2)
                }
            }
            Loader {
                id: lavaLampLoader
                active: stage.cosmetic === "lava_lamp"
                sourceComponent: LavaLampArt {
                    visible: true
                    source: pane.live.imageUrl || "../flesh.png"
                    pixelSize: Math.max(1, Math.floor(Math.min(stage.width / 96, stage.height / 140)))
                    x: Math.round((stage.width - width) / 2)
                    y: Math.round((stage.height - height) / 2)
                }
            }
            Loader {
                id: marionetteLoader
                active: stage.cosmetic === "marionette"
                sourceComponent: MarionetteArt {
                    visible: true
                    source: pane.live.imageUrl || "../flesh.png"
                    pixelSize: Math.max(1, Math.floor(Math.min(stage.width / 134, stage.height / 142)))
                    x: Math.round((stage.width - width) / 2)
                    y: Math.round((stage.height - height) / 2)
                }
            }
            Loader {
                id: stainedGlassLoader
                anchors.fill: parent
                active: stage.cosmetic === "stained_glass"
                sourceComponent: StainedGlassArt {
                    visible: true
                    flesh: fleshArt
                    bodyAngle: fleshImpulse.rotation * Math.PI / 180
                    bodySquish: Qt.vector2d(fleshImpulse.scale * compression.xScale,
                                            fleshImpulse.scale * compression.yScale)
                }
            }
            Loader {
                id: sundialLoader
                active: stage.cosmetic === "sundial"
                sourceComponent: SundialArt {
                    visible: true
                    width: Math.max(1, Math.min(stage.width - 4, stage.height - 4))
                    height: width
                    x: Math.round((stage.width - width) / 2)
                    y: Math.round((stage.height - height) / 2)
                    flesh: fleshArt
                    bodyAngle: fleshImpulse.rotation * Math.PI / 180
                    bodySquish: Qt.vector2d(fleshImpulse.scale * compression.xScale,
                                            fleshImpulse.scale * compression.yScale)
                }
            }
            Loader {
                id: prismRainLoader
                anchors.fill: parent
                active: stage.cosmetic === "prism_rain"
                sourceComponent: PrismRainArt {
                    visible: true
                    frontLayer: prismRainFront
                }
            }
            Loader {
                id: lightboxLoader
                active: stage.cosmetic === "lightbox"
                sourceComponent: LightboxArt {
                    visible: true
                    pixelSize: Math.max(1, Math.floor(Math.min(stage.width / 124, stage.height / 140)))
                    x: Math.round((stage.width - width) / 2)
                    y: Math.round((stage.height - height) / 2)
                    flesh: fleshArt
                    frontLayer: lightboxFront
                    bodyAngle: fleshImpulse.rotation * Math.PI / 180
                    bodySquish: Qt.vector2d(fleshImpulse.scale * compression.xScale,
                                            fleshImpulse.scale * compression.yScale)
                }
            }
            Loader {
                id: fireflyJarLoader
                active: stage.cosmetic === "firefly_jar"
                sourceComponent: FireflyJarArt {
                    visible: true
                    pixelSize: Math.max(1, Math.floor(Math.min(stage.width / 122, stage.height / 142)))
                    x: Math.round((stage.width - width) / 2)
                    y: Math.round((stage.height - height) / 2)
                    frontLayer: fireflyJarFront
                }
            }
            Loader {
                id: opalLoader
                anchors.fill: parent
                active: stage.cosmetic === "opal"
                sourceComponent: OpalArt {
                    visible: true
                    frontLayer: opalGlints
                }
            }
            Loader {
                id: goldCoinPileLoader
                anchors.fill: parent
                active: stage.cosmetic === "gold"
                sourceComponent: GoldCoinPile {
                    visible: true
                    fill: Number(stage.streak.fill || 0)
                    saveId: pane.live.saveId || ""
                    flightLayer: goldCoinFlights
                    onCoinLanded: game.playEffectSound("coin")
                }
            }
            Timer {
                id: wobbleMotion
                interval: 16
                repeat: true
                onTriggered: {
                    if (stage.cosmetic !== "wobble") {
                        stop()
                        stage.wobbleAngle = 0
                        stage.wobbleVelocity = 0
                        fleshImpulse.rotation = 0
                        return
                    }
                    stage.wobbleVelocity = (stage.wobbleVelocity - stage.wobbleAngle * 0.055) * 0.93
                    stage.wobbleAngle += stage.wobbleVelocity
                    if (Math.abs(stage.wobbleAngle) > stage.maxTilt) {
                        stage.wobbleAngle = Math.sign(stage.wobbleAngle) * stage.maxTilt
                        stage.wobbleVelocity *= -0.55
                    }
                    fleshImpulse.rotation = stage.wobbleAngle
                    if (Math.abs(stage.wobbleAngle) < 0.15 && Math.abs(stage.wobbleVelocity) < 0.15) {
                        stop()
                        stage.wobbleAngle = 0
                        stage.wobbleVelocity = 0
                        fleshImpulse.rotation = 0
                    }
                }
            }
            Text {
                readonly property bool compactBlacksmith: stage.cosmetic === "blacksmith" && stage.height < 220
                x: parent.width - width - 8
                y: compactBlacksmith ? parent.height - height - 4 : 8
                visible: Number(stage.streak.fill || 0) > 0
                text: "STREAK " + Number(stage.streak.multiplier || 1).toFixed(2) + "x"
                color: stage.cosmetic === "gold" || stage.cosmetic === "sandcastle" || Number(stage.streak.fill || 0) >= 100
                    ? (pane.theme.dark ? "#ffe69b" : "#805800")
                    : stage.cosmetic === "liquid_metal" ? (pane.theme.dark ? "#d7ecf4" : "#36556b")
                    : (pane.theme.dark ? "#ffb9c6" : "#9d3148")
                font.family: pane.theme.mono
                font.pixelSize: compactBlacksmith ? 11 : 13
                font.bold: true
                z: 10
            }
            Connections {
                target: game
                function onCrateDropSpawned(dropId, kind, tier) { stage.spawnCrate(dropId, kind, tier) }
            }
            AbstractButton {
                id: clickTarget
                objectName: "clickTarget"
                property bool fleshPressed: false
                anchors.fill: parent
                hoverEnabled: true
                focusPolicy: Qt.StrongFocus
                Accessible.name: stage.cosmetic === "event_horizon" ? "Feed the black hole" : "Fetch flesh"
                function hits(image, hitX, hitY, reflected) {
                    if (!image || !image.visible) return false
                    if (reflected) {
                        const glass = mirrorGlass.mapFromItem(clickTarget, hitX, hitY)
                        if (glass.x < 0 || glass.y < 0 || glass.x >= mirrorGlass.width || glass.y >= mirrorGlass.height)
                            return false
                    }
                    const local = image.mapFromItem(clickTarget, hitX, hitY)
                    if (image === clockworkLoader.item)
                        return game.isClockworkHit(local.x, local.y, image.width, image.height)
                    let paintedX = local.x - (image.width - image.paintedWidth) / 2
                    let paintedY = local.y - (image.height - image.paintedHeight) / 2
                    if (image === catArt)
                        return game.isCatHit(paintedX, paintedY, image.paintedWidth, image.paintedHeight)
                    if (image === fleshArt && stage.cosmetic === "violet") {
                        const phase = stage.confusionPhase
                        const wave = 0.5 - 0.5 * Math.cos(phase)
                        let u = local.x / image.width
                        let v = local.y / image.height
                        u += (0.002 + 0.006 * wave) * Math.sin(v * 17 + phase)
                            + 0.0015 * Math.sin(v * 34 - phase * 0.7)
                        v += 0.002 * wave * Math.sin(u * 19 - phase)
                        paintedX = u * image.width - (image.width - image.paintedWidth) / 2
                        paintedY = v * image.height - (image.height - image.paintedHeight) / 2
                    }
                    return game.isFleshHit(reflected ? image.paintedWidth - paintedX - 0.01 : paintedX,
                                           paintedY, image.paintedWidth, image.paintedHeight)
                }
                function propHit(loader, hitX, hitY) {
                    const item = loader.item
                    if (!item) return false
                    const point = item.mapFromItem(clickTarget, hitX, hitY)
                    return item.hitTest(point.x, point.y)
                }
                function primaryHit(hitX, hitY) {
                    const c = stage.cosmetic
                    if (c === "event_horizon") return !!eventHorizonLoader.item && eventHorizonLoader.item.hitTest(hitX, hitY)
                    if (c === "tidal_planet") return !!tidalPlanetLoader.item && tidalPlanetLoader.item.hitTest(hitX, hitY)
                    if (c === "snow_globe") return propHit(snowGlobeLoader, hitX, hitY)
                    if (c === "lava_lamp") return propHit(lavaLampLoader, hitX, hitY)
                    if (c === "marionette") return propHit(marionetteLoader, hitX, hitY)
                    if (c === "fishbowl") return bowl.hitTest(hitX, hitY)
                    const mainArt = c === "clockwork" ? clockworkLoader.item : c === "cat" ? catArt : fleshArt
                    return hits(mainArt, hitX, hitY, false)
                        || (c === "blacksmith" && propHit(blacksmithLoader, hitX, hitY))
                        || (c === "reflection" && hits(mirrorArt, hitX, hitY, true))
                }
                function activate(hitX, hitY) {
                    if (!primaryHit(hitX, hitY))
                        return
                    const reflectionHit = stage.cosmetic === "reflection" && hits(mirrorArt, hitX, hitY, true)
                    stage.lastClickX = hitX
                    stage.lastClickY = hitY
                    const outcome = game.click(hitX, hitY)
                    if (!outcome.accepted)
                        return
                    stage.react(hitX, hitY, outcome)
                    if (reflectionHit) {
                        if (glassCracksLoader.item) glassCracksLoader.item.strike(hitX, hitY)
                        game.playEffectSound("glass")
                    }
                    if (stage.cosmetic === "pixel_tv") {
                        if (tvCracksLoader.item) tvCracksLoader.item.strike(hitX, hitY)
                        game.playEffectSound("glass")
                    }
                }
                onClicked: activate(width / 2, stage.cosmetic === "reflection" ? fleshArt.y + fleshArt.height / 2 : height / 2)
                MouseArea {
                    id: clickSurface
                    anchors.fill: parent
                    hoverEnabled: Qt.platform.os !== "android"
                    onPressed: function(mouse) {
                        clickTarget.fleshPressed = clickTarget.primaryHit(mouse.x, mouse.y)
                    }
                    onReleased: clickTarget.fleshPressed = false
                    onCanceled: clickTarget.fleshPressed = false
                    onClicked: function(mouse) {
                        clickTarget.forceActiveFocus()
                        clickTarget.activate(mouse.x, mouse.y)
                    }
                }
                background: Rectangle {
                    color: "transparent"
                    border.width: clickTarget.activeFocus ? 2 : 0
                    border.color: pane.theme.accent
                }
                contentItem: Item {
                    id: fleshSpin
                    objectName: "fleshSpin"
                    Item {
                        id: tvBody
                        visible: stage.cosmetic === "pixel_tv"
                        width: Math.floor(Math.min(parent.width * 0.9,
                            parent.height * 0.8 * 240 / 188) / 4) * 4
                        height: width * 188 / 240
                        x: Math.round((parent.width - width) / 2)
                        y: Math.round((parent.height - height) / 2)
                        Image {
                            anchors.fill: parent
                            source: tvBody.visible ? "../assets/skins/pixel-tv-back.png" : ""
                            smooth: false
                            mipmap: false
                        }
                    }
                    Loader {
                        id: slotMachineLoader
                        active: stage.cosmetic === "slot_machine"
                        sourceComponent: SlotMachineArt {
                            objectName: "slotMachineArt"
                            visible: true
                            pixelScale: Math.max(1, Math.floor(Math.min(fleshSpin.width / 120, fleshSpin.height / 160)))
                            width: 120 * pixelScale
                            height: 160 * pixelScale
                            x: Math.round((fleshSpin.width - width) / 2)
                            y: Math.round((fleshSpin.height - height) / 2)
                        }
                    }
                    Image {
                        id: mirrorFrame
                        visible: stage.cosmetic === "reflection"
                        readonly property int pixel: Math.max(1,
                            Math.floor(Math.min(parent.width * 0.9 / 104, parent.height * 0.48 / 64)))
                        readonly property int gap: 5 * pixel
                        readonly property int fleshSize: Math.max(1,
                            Math.min(54 * pixel, Math.floor(parent.height - height - gap - 4)))
                        width: 104 * pixel
                        height: 64 * pixel
                        x: Math.round((parent.width - width) / 2)
                        y: Math.max(2, Math.round((parent.height - height - gap - fleshSize) / 2))
                        source: visible ? "../assets/skins/reflection-mirror.png" : ""
                        smooth: false
                        Item {
                            id: mirrorGlass
                            objectName: "reflectionGlass"
                            x: 8 * mirrorFrame.pixel
                            y: 7 * mirrorFrame.pixel
                            width: 88 * mirrorFrame.pixel
                            height: 50 * mirrorFrame.pixel
                            clip: true
                            Image {
                                id: mirrorArt
                                objectName: "reflectionFlesh"
                                anchors.centerIn: parent
                                source: mirrorFrame.visible ? fleshArt.source : ""
                                width: parent.width
                                height: parent.height * 0.94
                                mirror: true
                                rotation: -fleshImpulse.rotation
                                opacity: 0.81
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                        }
                    }
                    FishbowlMotion {
                        id: fishMotion
                        objectName: "fishbowlMotion"
                        visible: stage.cosmetic === "fishbowl"
                        bowlWidth: bowl.width
                        bowlHeight: bowl.height
                    }
                    Canvas {
                        id: bowl
                        objectName: "fishbowlCanvas"
                        visible: stage.cosmetic === "fishbowl"
                        readonly property var innerOutline: [[32, 20], [68, 20], [76, 28], [82, 38],
                            [82, 72], [76, 84], [66, 96], [34, 96],
                            [24, 84], [18, 72], [18, 38], [24, 28]]
                        readonly property var hitOutline: [[26, 4], [74, 4], [74, 18], [78, 24],
                            [86, 34], [88, 42], [88, 74], [82, 88],
                            [68, 102], [70, 108], [70, 116], [30, 116],
                            [30, 108], [32, 102], [18, 88], [12, 74],
                            [12, 42], [14, 34], [22, 24], [26, 18]]
                        width: visible ? Math.floor(Math.min(parent.width * 0.93,
                            parent.height * 0.78 * 124 / 120) / 4) * 4 : 1
                        height: visible ? width * 120 / 124 : 1
                        x: (parent.width - width) / 2
                        y: (parent.height - height) / 2
                        function widenedX(x) { return 62 + Math.round((x - 50) * 0.7) * 2 }
                        function hitTest(hitX, hitY) {
                            const point = mapFromItem(clickTarget, hitX, hitY)
                            const x = point.x * 124 / width
                            const y = point.y * 120 / height
                            let inside = false
                            for (let i = 0, j = hitOutline.length - 1; i < hitOutline.length; j = i++) {
                                const xi = widenedX(hitOutline[i][0]), yi = hitOutline[i][1]
                                const xj = widenedX(hitOutline[j][0]), yj = hitOutline[j][1]
                                if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi)
                                    inside = !inside
                            }
                            return inside
                        }
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        Connections {
                            target: fishMotion
                            function onSurfaceTiltChanged() { bowl.requestPaint() }
                        }
                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.clearRect(0, 0, width, height)
                            const outline = bowl.innerOutline
                            const scale = width / 124
                            ctx.save()
                            ctx.beginPath()
                            for (let i = 0; i < outline.length; ++i) {
                                const x = Math.round(bowl.widenedX(outline[i][0]) * scale / 4) * 4
                                const y = Math.round(outline[i][1] * scale / 4) * 4
                                if (i === 0) ctx.moveTo(x, y)
                                else ctx.lineTo(x, y)
                            }
                            ctx.closePath()
                            ctx.clip()
                            ctx.fillStyle = "#292b2c"
                            ctx.fillRect(0, 0, width, height)
                            const top = Math.round(height * 0.23 / 4) * 4
                            function surface(x) {
                                return Math.round((top + fishMotion.surfaceTilt * (1 - 2 * x / width)) / 4) * 4
                            }
                            ctx.beginPath()
                            ctx.moveTo(0, surface(0))
                            ctx.lineTo(width * 0.3, surface(width * 0.3))
                            ctx.lineTo(width * 0.65, surface(width * 0.65))
                            ctx.lineTo(width, surface(width))
                            ctx.lineTo(width, height)
                            ctx.lineTo(0, height)
                            ctx.closePath()
                            ctx.fillStyle = "#6d1c31"
                            ctx.fill()
                            ctx.beginPath()
                            ctx.moveTo(0, surface(0))
                            ctx.lineTo(width * 0.3, surface(width * 0.3))
                            ctx.lineTo(width * 0.65, surface(width * 0.65))
                            ctx.lineTo(width, surface(width))
                            ctx.strokeStyle = "#d95670"
                            ctx.lineWidth = 2
                            ctx.stroke()
                            ctx.restore()
                        }
                    }
                    Repeater {
                        model: stage.cosmetic === "fishbowl" ? 7 : 0
                        delegate: Image {
                            id: bubble
                            visible: stage.cosmetic === "fishbowl"
                            readonly property real lane: [0.23, 0.36, 0.51, 0.68, 0.78, 0.42, 0.61][index]
                            property real travel: 0
                            source: "../assets/skins/fishbowl-bubble.png"
                            width: 12 * stage.commonPixelScale
                            height: width
                            x: Math.round(bowl.x + bowl.width * lane
                                + Math.sin(travel * 7 + index) * 3 * stage.commonPixelScale - width / 2)
                            y: Math.round(bowl.y + bowl.height * (0.81 - 0.56 * travel) - height / 2)
                            opacity: travel <= 0 ? 0 : Math.min(1, travel * 9) * (1 - travel) * 0.8
                            smooth: false
                            mipmap: false
                            SequentialAnimation on travel {
                                running: bubble.visible
                                loops: Animation.Infinite
                                PauseAnimation { duration: index * 360 }
                                NumberAnimation { from: 0; to: 1; duration: 2600 + index * 160; easing.type: Easing.InQuad }
                            }
                        }
                    }
                    Item {
                        id: fleshLayerContainer
                        anchors.fill: parent
                        Loader {
                            id: hologramLoader
                            anchors.fill: parent
                            active: stage.cosmetic === "hologram"
                            sourceComponent: HologramArt {
                                objectName: "hologramArt"
                                visible: true
                                pixelScale: stage.commonPixelScale
                                fleshLeft: fleshArt.x + (fleshArt.width - fleshArt.paintedWidth) / 2
                                fleshTop: fleshArt.y + (fleshArt.height - fleshArt.paintedHeight) / 2
                                fleshWidth: fleshArt.paintedWidth
                                fleshHeight: fleshArt.paintedHeight
                            }
                        }
                        Loader {
                            id: sandcastleLoader
                            active: stage.cosmetic === "sandcastle"
                            sourceComponent: SandcastleArt {
                                visible: true
                                pixelSize: Math.max(1, Math.floor(Math.min(fleshLayerContainer.width / 132, fleshLayerContainer.height / 124)))
                                width: 132 * pixelSize
                                height: 124 * pixelSize
                                x: Math.round((fleshLayerContainer.width - width) / 2)
                                y: Math.floor((fleshLayerContainer.height - height) / 2)
                            }
                        }
                        Loader {
                            id: temporalEchoLoader
                            anchors.fill: parent
                            active: stage.cosmetic === "temporal_echo"
                            sourceComponent: TemporalEchoArt {
                                visible: true
                                source: pane.live.fleshCopyUrl || ""
                                flesh: fleshArt
                                flashLayer: temporalEchoFlashes
                                liveAngle: fleshImpulse.rotation
                                liveScale: fleshImpulse.scale
                                liveScaleX: compression.xScale
                                liveScaleY: compression.yScale
                                clickMotionMs: Number(pane.preferences.squish_ms || 100)
                                saveId: pane.live.saveId || ""
                            }
                        }
                        Item {
                            id: fleshImpulse
                            objectName: "fleshImpulse"
                            anchors.fill: parent
                            scale: clickTarget.fleshPressed && stage.cosmetic !== "fishbowl"
                                && stage.cosmetic !== "zero_gravity"
                                && stage.cosmetic !== "event_horizon"
                                ? (stage.cosmetic === "wobble" ? 0.85 : 0.93) : 1
                            Behavior on scale { NumberAnimation { duration: Number(game.preferences.squish_ms || 100); easing.type: Easing.OutQuad } }
                            Behavior on rotation {
                                enabled: stage.cosmetic !== "wobble"
                                NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
                            }
                            transform: Scale {
                                id: compression
                                origin.x: fleshImpulse.width / 2
                                origin.y: fleshImpulse.height / 2
                                xScale: 1
                                yScale: 1
                            }
                            Loader {
                                id: shadowTwinLoader
                                anchors.fill: parent
                                active: stage.cosmetic === "shadow_twin"
                                sourceComponent: ShadowTwinArt {
                                    visible: true
                                    source: pane.live.fleshCopyUrl || ""
                                    fleshLeft: fleshArt.x
                                    fleshTop: fleshArt.y
                                    fleshWidth: fleshArt.width
                                    fleshHeight: fleshArt.height
                                }
                            }
                            Loader {
                                id: smokeFieldLoader
                                anchors.fill: parent
                                active: stage.cosmetic === "smoke"
                                sourceComponent: Item {
                                    id: smokeField
                                    anchors.fill: parent
                                    readonly property real fleshLeft: fleshArt.x + (fleshArt.width - fleshArt.paintedWidth) / 2
                                    readonly property real fleshTop: fleshArt.y + (fleshArt.height - fleshArt.paintedHeight) / 2
                                    Repeater {
                                        id: smokePuffs
                                        model: 7
                                        delegate: Image {
                                            id: puff
                                            readonly property int slot: index
                                            property real life: 1
                                            property real startX: 0
                                            property real startY: 0
                                            property real drift: 0
                                            readonly property int frame: Math.min(5, Math.floor(life * 6))
                                            source: "../assets/skins/smoke-puff-" + frame + ".png"
                                            width: 24 * stage.commonPixelScale
                                            height: width
                                            x: Math.round(startX + drift * life - width / 2)
                                            y: Math.round(startY - life * fleshArt.paintedHeight * 0.24 - height / 2)
                                            opacity: life < 0.16 ? life / 0.16 * 0.42 : (1 - life) / 0.84 * 0.42
                                            smooth: false
                                            mipmap: false
                                            function launch() {
                                                const left = slot % 2 === 0
                                                startX = Math.round(smokeField.fleshLeft + fleshArt.paintedWidth
                                                    * (left ? 0.08 : 0.88) + (Math.random() - 0.5) * 12)
                                                startY = Math.round(smokeField.fleshTop + fleshArt.paintedHeight
                                                    * (0.40 + Math.random() * 0.28))
                                                drift = (left ? -1 : 1) * (8 + Math.random() * 14) * stage.commonPixelScale
                                                life = 0
                                            }
                                            SequentialAnimation {
                                                running: stage.cosmetic === "smoke"
                                                loops: Animation.Infinite
                                                PauseAnimation { duration: puff.slot * 250 }
                                                ScriptAction { script: puff.launch() }
                                                NumberAnimation { target: puff; property: "life"; from: 0; to: 1; duration: 2800 + puff.slot * 100 }
                                            }
                                        }
                                    }
                                }
                            }
                            Loader {
                                id: skyArtLoader
                                anchors.fill: parent
                                active: stage.cosmetic === "sky"
                                sourceComponent: SkyArt {
                                    objectName: "skyArt"
                                    visible: true
                                    pixelScale: stage.commonPixelScale
                                    fleshLeft: fleshArt.x + (fleshArt.width - fleshArt.paintedWidth) / 2
                                    fleshTop: fleshArt.y + (fleshArt.height - fleshArt.paintedHeight) / 2 - stage.skyLift
                                    fleshWidth: fleshArt.paintedWidth
                                    fleshHeight: fleshArt.paintedHeight
                                }
                            }
                            Loader {
                                id: violetGlowLoader
                                active: stage.cosmetic === "violet"
                                sourceComponent: Image {
                                    source: fleshArt.source
                                    sourceSize: Qt.platform.os === "android" ? Qt.size(512, 512) : undefined
                                    x: fleshArt.x; y: fleshArt.y
                                    width: fleshArt.width; height: fleshArt.height
                                    fillMode: Image.PreserveAspectFit
                                    smooth: false
                                    layer.enabled: true
                                    layer.effect: ShaderEffect {
                                        fragmentShader: "shaders/confusion-glow.frag.qsb"
                                        property var source
                                        property real phase: stage.confusionPhase
                                        property real texelX: 1 / Math.max(1, fleshArt.width)
                                        property real texelY: 1 / Math.max(1, fleshArt.height)
                                    }
                                }
                            }
                            Loader {
                                id: cometLoader
                                anchors.fill: parent
                                active: stage.cosmetic === "comet"
                                sourceComponent: CometArt {
                                    objectName: "cometArt"
                                    visible: true
                                    fleshLeft: fleshArt.x + (fleshArt.width - fleshArt.paintedWidth) / 2
                                    fleshTop: fleshArt.y + (fleshArt.height - fleshArt.paintedHeight) / 2
                                    fleshWidth: fleshArt.paintedWidth
                                    fleshHeight: fleshArt.paintedHeight
                                }
                            }
                            Loader {
                                id: cometGlowLoader
                                active: stage.cosmetic === "comet"
                                sourceComponent: Image {
                                    readonly property var art: cometLoader.item
                                    source: fleshArt.source
                                    sourceSize: Qt.platform.os === "android" ? Qt.size(512, 512) : undefined
                                    x: fleshArt.x; y: fleshArt.y
                                    width: fleshArt.width; height: fleshArt.height
                                    fillMode: Image.PreserveAspectFit
                                    smooth: false
                                    layer.enabled: true
                                    layer.effect: ShaderEffect {
                                        fragmentShader: "shaders/comet-glow.frag.qsb"
                                        property var source
                                        property real strength: 0.45 + (art ? art.glowLevel : 0) * 0.95
                                        property real outline: (art ? art.glowLevel : 0) * 0.65
                                        property real texelX: 1 / Math.max(1, fleshArt.width)
                                        property real texelY: 1 / Math.max(1, fleshArt.height)
                                    }
                                }
                            }
                            Loader {
                                id: roseBackLoader
                                active: stage.cosmetic === "rose"
                                sourceComponent: Image {
                                    readonly property var rArt: roseArtLoader.item
                                    source: "../assets/skins/rose-vine-back.png"
                                    x: rArt ? rArt.x : 0; y: rArt ? rArt.y : 0
                                    width: rArt ? rArt.width : 0; height: rArt ? rArt.height : 0
                                    smooth: false
                                }
                            }
                            Loader {
                                id: auroraLoader
                                anchors.fill: parent
                                active: stage.cosmetic === "aurora_ribbon"
                                sourceComponent: AuroraRibbonArt {
                                    visible: true
                                    flesh: fleshArt
                                    frontLayer: auroraFront
                                    poolLayer: auroraPool
                                    fill: Number(stage.streak.fill || 0)
                                }
                            }
                            Loader {
                                id: neonOutlineLoader
                                anchors.fill: parent
                                active: stage.cosmetic === "neon_outline"
                                sourceComponent: NeonOutlineArt {
                                    visible: true
                                    flesh: fleshArt
                                }
                            }
                            Image {
                                id: fleshArt
                                objectName: "fleshArt"
                                Image {
                                    x: (parent.width - parent.paintedWidth) / 2
                                    y: (parent.height - parent.paintedHeight) / 2
                                    width: parent.paintedWidth
                                    height: parent.paintedHeight
                                    source: (pane.live.progression || {}).skinOverlay || ""
                                    fillMode: Image.Stretch
                                    smooth: false
                                }
                                visible: stage.cosmetic !== "clockwork" && stage.cosmetic !== "cat"
                                    && stage.cosmetic !== "event_horizon" && stage.cosmetic !== "tidal_planet"
                                    && stage.cosmetic !== "snow_globe"
                                    && stage.cosmetic !== "lava_lamp"
                                    && stage.cosmetic !== "marionette"
                                width: stage.cosmetic === "pixel_tv" ? tvBody.width * 0.9
                                    : stage.cosmetic === "fishbowl" ? bowl.width * 0.56
                                    : stage.cosmetic === "slot_machine" ? 96 * (slotMachineLoader.item ? slotMachineLoader.item.pixelScale : 1)
                                    : stage.cosmetic === "blacksmith" ? 70 * (blacksmithLoader.item ? blacksmithLoader.item.pixelScale : 1)
                                    : stage.cosmetic === "reflection" ? mirrorFrame.fleshSize
                                    : stage.cosmetic === "rose" ? 120 * stage.rosePixelScale
                                    : stage.cosmetic === "sandcastle" ? 104 * (sandcastleLoader.item ? sandcastleLoader.item.pixelSize : 1)
                                    : stage.cosmetic === "shadow_twin" ? Math.min(parent.width, parent.height) * 0.84
                                    : stage.cosmetic === "temporal_echo" ? Math.min(parent.width, parent.height) * 0.81
                                    : stage.cosmetic === "stained_glass" ? Math.min(parent.width, parent.height) * 0.89
                                    : stage.cosmetic === "sundial" ? (sundialLoader.item ? sundialLoader.item.width * 0.62 : 0)
                                    : stage.cosmetic === "prism_rain" ? Math.min(parent.width, parent.height) * 0.76
                                    : stage.cosmetic === "lightbox" ? 88 * (lightboxLoader.item ? lightboxLoader.item.pixelSize : 1)
                                    : stage.cosmetic === "firefly_jar" ? 66 * (fireflyJarLoader.item ? fireflyJarLoader.item.pixelSize : 1)
                                    : stage.cosmetic === "opal" ? Math.min(parent.width, parent.height) * 0.90
                                    : stage.cosmetic === "aurora_ribbon" ? Math.min(parent.width, parent.height) * 0.70
                                    : stage.cosmetic === "deep_blue" ? Math.min(parent.width, parent.height) * 0.84
                                    : stage.cosmetic === "neon_outline" ? Math.min(parent.width, parent.height) * 0.82
                                    : stage.cosmetic === "star_map" ? 112 * Math.max(1, Math.floor(Math.min(parent.width, parent.height) / 124))
                                    : stage.cosmetic === "sunlight" && stage.height < 180
                                        ? Math.max(1, Math.min(parent.width, parent.height) - 22)
                                    : stage.cosmetic === "zero_gravity" ? Math.max(1,
                                        Math.min(parent.width, parent.height - (zeroGravityLoader.item ? zeroGravityLoader.item.topMargin : 0)) * 0.70)
                                    : stage.cosmetic === "liquid_metal" ? Math.max(1,
                                        Math.min(parent.width, parent.height) - (parent.height < 180 ? 14 : 0))
                                    : stage.cosmetic === "comet" ? parent.width * 0.62 : parent.width
                                height: stage.cosmetic === "pixel_tv" ? tvBody.height * 0.8
                                    : stage.cosmetic === "fishbowl" ? bowl.height * 0.5
                                    : stage.cosmetic === "slot_machine" ? 104 * (slotMachineLoader.item ? slotMachineLoader.item.pixelScale : 1)
                                    : stage.cosmetic === "blacksmith" ? 55 * (blacksmithLoader.item ? blacksmithLoader.item.pixelScale : 1)
                                    : stage.cosmetic === "reflection" ? mirrorFrame.fleshSize
                                    : stage.cosmetic === "rose" || stage.cosmetic === "liquid_metal"
                                        || stage.cosmetic === "shadow_twin" || stage.cosmetic === "zero_gravity"
                                        || stage.cosmetic === "sandcastle" || stage.cosmetic === "temporal_echo"
                                        || stage.cosmetic === "stained_glass" || stage.cosmetic === "sundial"
                                        || stage.cosmetic === "prism_rain"
                                        || stage.cosmetic === "lightbox"
                                        || stage.cosmetic === "firefly_jar"
                                        || stage.cosmetic === "opal"
                                        || stage.cosmetic === "star_map"
                                        || stage.cosmetic === "aurora_ribbon"
                                        || stage.cosmetic === "deep_blue"
                                        || stage.cosmetic === "neon_outline"
                                        || (stage.cosmetic === "sunlight" && stage.height < 180) ? width
                                    : stage.cosmetic === "comet" ? parent.height * 0.72 : parent.height
                                x: stage.cosmetic === "pixel_tv" ? tvBody.x + (tvBody.width - width) / 2
                                    : stage.cosmetic === "slot_machine" ? (slotMachineLoader.item ? slotMachineLoader.item.x + 12 * slotMachineLoader.item.pixelScale : 0)
                                    : stage.cosmetic === "blacksmith" ? (blacksmithLoader.item ? blacksmithLoader.item.x + 37 * blacksmithLoader.item.pixelScale : 0)
                                    : stage.cosmetic === "sandcastle" ? (sandcastleLoader.item ? sandcastleLoader.item.x + 14 * sandcastleLoader.item.pixelSize : 0)
                                    : (stage.cosmetic === "comet" ? parent.width * 0.35
                                        : (parent.width - width) / 2)
                                        + (stage.cosmetic === "fishbowl" ? fishMotion.offsetX
                                            : stage.cosmetic === "zero_gravity" ? (zeroGravityLoader.item ? zeroGravityLoader.item.offsetX : 0)
                                            : stage.cosmetic === "comet" ? (cometLoader.item ? cometLoader.item.kickX : 0) : 0)
                                y: stage.cosmetic === "reflection" ? mirrorFrame.y + mirrorFrame.height + mirrorFrame.gap
                                    : stage.cosmetic === "firefly_jar" ? (fireflyJarLoader.item ? fireflyJarLoader.item.y + 47 * fireflyJarLoader.item.pixelSize : 0)
                                    : stage.cosmetic === "lightbox" ? (lightboxLoader.item ? lightboxLoader.item.y + 15 * lightboxLoader.item.pixelSize : 0)
                                    : stage.cosmetic === "prism_rain" ? (parent.height - height) / 2 + (prismRainLoader.item ? prismRainLoader.item.extent * 0.065 : 0)
                                    : stage.cosmetic === "sundial" ? (sundialLoader.item ? sundialLoader.item.y + sundialLoader.item.height * 0.42 - height / 2 : 0)
                                    : stage.cosmetic === "rose" && parent.height < 180
                                        ? Math.round((parent.height - height) / 2) + Math.min(8, Math.max(0, (parent.height - height) / 2))
                                    : stage.cosmetic === "pixel_tv" ? tvBody.y + (tvBody.height - height) / 2
                                    : stage.cosmetic === "slot_machine" ? (slotMachineLoader.item ? slotMachineLoader.item.y + 10 * slotMachineLoader.item.pixelScale : 0)
                                    : stage.cosmetic === "blacksmith" ? (blacksmithLoader.item ? blacksmithLoader.item.y + 5 * blacksmithLoader.item.pixelScale : 0)
                                    : stage.cosmetic === "zero_gravity" ? (zeroGravityLoader.item ? zeroGravityLoader.item.centerY - height / 2 + zeroGravityLoader.item.offsetY : 0)
                                    : stage.cosmetic === "sandcastle" ? (sandcastleLoader.item ? sandcastleLoader.item.y + 5 * sandcastleLoader.item.pixelSize : 0)
                                    : (parent.height - height) / 2 + (stage.cosmetic === "fishbowl" ? fishMotion.offsetY
                                        : stage.cosmetic === "comet" ? (cometLoader.item ? cometLoader.item.kickY + cometLoader.item.ambientY : 0)
                                        : stage.cosmetic === "aurora_ribbon" ? (auroraLoader.item ? auroraLoader.item.floatOffset : 0)
                                        : stage.cosmetic === "deep_blue" ? (deepBlueLoader.item ? deepBlueLoader.item.floatOffset : 0) : 0)
                                        + (stage.cosmetic === "sky" ? stage.skyLift : 0)
                                rotation: stage.cosmetic === "fishbowl" ? fishMotion.floatAngle
                                    : stage.cosmetic === "zero_gravity" ? (zeroGravityLoader.item ? zeroGravityLoader.item.angle : 0) : 0
                                source: pane.live.imageUrl || "../flesh.png"
                                sourceSize: Qt.platform.os === "android" ? Qt.size(512, 512) : undefined
                                fillMode: Image.PreserveAspectFit
                                smooth: stage.cosmetic === "gold" || stage.cosmetic === "reflection"
                                    || stage.cosmetic === "rose" || stage.cosmetic === "liquid_metal"
                                    || stage.cosmetic === "shadow_twin" || stage.cosmetic === "zero_gravity"
                                    || stage.cosmetic === "sandcastle" || stage.cosmetic === "temporal_echo"
                                    || stage.cosmetic === "sunlight" || stage.cosmetic === "stained_glass"
                                    || stage.cosmetic === "sundial"
                                    || stage.cosmetic === "prism_rain"
                                    || stage.cosmetic === "lightbox"
                                    || stage.cosmetic === "firefly_jar"
                                    || stage.cosmetic === "opal"
                                    || stage.cosmetic === "star_map"
                                    || stage.cosmetic === "aurora_ribbon"
                                    || stage.cosmetic === "deep_blue"
                                mipmap: stage.cosmetic === "gold"
                                layer.enabled: stage.cosmetic === "violet" || stage.cosmetic === "liquid_metal"
                                    || stage.cosmetic === "sunlight" || stage.cosmetic === "stained_glass"
                                    || stage.cosmetic === "sundial"
                                    || stage.cosmetic === "prism_rain"
                                    || stage.cosmetic === "lightbox"
                                    || stage.cosmetic === "firefly_jar"
                                    || stage.cosmetic === "opal"
                                    || stage.cosmetic === "star_map"
                                    || stage.cosmetic === "aurora_ribbon"
                                    || stage.cosmetic === "deep_blue"
                                layer.effect: stage.cosmetic === "stained_glass" ? stainedGlassEffect
                                    : stage.cosmetic === "deep_blue" ? deepBlueEffect
                                    : stage.cosmetic === "aurora_ribbon" ? auroraEffect
                                    : stage.cosmetic === "star_map" ? starMapEffect
                                    : stage.cosmetic === "opal" ? opalEffect
                                    : stage.cosmetic === "firefly_jar" ? fireflyJarEffect
                                    : stage.cosmetic === "lightbox" ? lightboxEffect
                                    : stage.cosmetic === "prism_rain" ? prismRainEffect
                                    : stage.cosmetic === "sundial" ? sundialEffect
                                    : stage.cosmetic === "sunlight" ? sunlightEffect
                                    : stage.cosmetic === "liquid_metal" ? metalEffect : confusionEffect
                                SequentialAnimation on opacity {
                                    running: stage.cosmetic === "hologram"
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 1; to: 0.58; duration: 70 }
                                    NumberAnimation { from: 0.58; to: 1; duration: 160 }
                                    PauseAnimation { duration: 560 }
                                }
                            }
                            Component {
                                id: deepBlueEffect
                                ShaderEffect {
                                    readonly property var art: deepBlueLoader.item
                                    fragmentShader: "shaders/deep-blue-flesh.frag.qsb"
                                    property var source
                                    property var caustics: art ? art.caustics : null
                                    property var normals: art ? art.normals : null
                                    property real time: art ? art.time : 0
                                    property real flow: art ? art.flow : 0
                                    property real energy: art ? art.energy : 0
                                    property vector3d ripple0: art ? art.ripple0 : Qt.vector3d(0, 0, 0)
                                    property vector3d ripple1: art ? art.ripple1 : Qt.vector3d(0, 0, 0)
                                    property vector3d ripple2: art ? art.ripple2 : Qt.vector3d(0, 0, 0)
                                    property vector3d ripple3: art ? art.ripple3 : Qt.vector3d(0, 0, 0)
                                }
                            }
                            Component {
                                id: auroraEffect
                                ShaderEffect {
                                    readonly property var art: auroraLoader.item
                                    fragmentShader: "shaders/aurora-flesh.frag.qsb"
                                    property var source
                                    property vector2d bodyOrigin: Qt.vector2d(fleshArt.x, fleshArt.y)
                                    property vector2d bodySize: Qt.vector2d(fleshArt.width, fleshArt.height)
                                    property vector2d center: art ? art.center : Qt.vector2d(0, 0)
                                    property real extent: art ? art.extent : 1
                                    property real time: art ? art.time : 0
                                    property real flow: art ? art.flow : 0
                                    property real energy: art ? art.energy : 0
                                    property vector3d stroke0: art ? art.stroke0 : Qt.vector3d(0, 0, 0)
                                    property vector3d stroke1: art ? art.stroke1 : Qt.vector3d(0, 0, 0)
                                    property vector3d stroke2: art ? art.stroke2 : Qt.vector3d(0, 0, 0)
                                    property vector3d stroke3: art ? art.stroke3 : Qt.vector3d(0, 0, 0)
                                }
                            }
                            Item {
                                id: auroraFront
                                anchors.fill: parent
                            }
                            Component {
                                id: confusionEffect
                                ShaderEffect {
                                    fragmentShader: "shaders/confusion-flesh.frag.qsb"
                                    property var source
                                    property real phase: stage.confusionPhase
                                }
                            }
                            Component {
                                id: metalEffect
                                ShaderEffect {
                                    readonly property var art: liquidMetalMotionLoader.item
                                    fragmentShader: "shaders/liquid-metal.frag.qsb"
                                    property var source
                                    property vector3d ripple0: art ? art.ripple0 : Qt.vector3d(0, 0, 0)
                                    property vector3d ripple1: art ? art.ripple1 : Qt.vector3d(0, 0, 0)
                                    property vector3d ripple2: art ? art.ripple2 : Qt.vector3d(0, 0, 0)
                                }
                            }
                            Component {
                                id: sunlightEffect
                                ShaderEffect {
                                    readonly property var art: sunlightLoader.item
                                    fragmentShader: "shaders/sunlight-flesh.frag.qsb"
                                    property var source
                                    property vector2d aim: art ? art.aim : Qt.vector2d(0.5, 0.5)
                                    property real aspect: art ? art.aspect : 1
                                    property real flash: art ? art.intensity : 0
                                    property real sweep: art ? art.sweep : 0
                                    property real sunbreak: art ? art.sunbreak : 0
                                    property real charge: art ? art.charge : 0
                                    property vector2d artOrigin: Qt.vector2d(fleshArt.x / Math.max(1, stage.width),
                                                                             fleshArt.y / Math.max(1, stage.height))
                                    property vector2d artSize: Qt.vector2d(fleshArt.width / Math.max(1, stage.width),
                                                                           fleshArt.height / Math.max(1, stage.height))
                                    property vector2d scaleFactors: Qt.vector2d(fleshImpulse.scale * compression.xScale,
                                                                                fleshImpulse.scale * compression.yScale)
                                    property real angle: fleshImpulse.rotation * Math.PI / 180
                                }
                            }
                            Component {
                                id: starMapEffect
                                ShaderEffect {
                                    readonly property var art: starMapLoader.item
                                    fragmentShader: "shaders/star-map.frag.qsb"
                                    property var source
                                    property var stars: art ? art.stars : null
                                    property var halo: art ? art.halo : null
                                    property var traits: art ? art.traits : null
                                    property real time: art ? art.time : 0
                                    property real glow: art ? art.glow : 0
                                    property vector3d stroke0: art ? art.stroke0 : Qt.vector3d(0, 0, 0)
                                    property vector3d stroke1: art ? art.stroke1 : Qt.vector3d(0, 0, 0)
                                    property vector3d stroke2: art ? art.stroke2 : Qt.vector3d(0, 0, 0)
                                    property vector3d stroke3: art ? art.stroke3 : Qt.vector3d(0, 0, 0)
                                }
                            }
                            Component {
                                id: opalEffect
                                ShaderEffect {
                                    readonly property var art: opalLoader.item
                                    fragmentShader: "shaders/opal.frag.qsb"
                                    property var source
                                    property var normals: art ? art.normals : null
                                    property var fire: art ? art.fire : null
                                    property vector2d view: art ? art.view : Qt.vector2d(0, 0)
                                    property real angle: fleshImpulse.rotation * Math.PI / 180
                                    property vector3d stroke0: art ? art.stroke0 : Qt.vector3d(0, 0, 0)
                                    property vector3d stroke1: art ? art.stroke1 : Qt.vector3d(0, 0, 0)
                                    property vector3d stroke2: art ? art.stroke2 : Qt.vector3d(0, 0, 0)
                                    property vector3d stroke3: art ? art.stroke3 : Qt.vector3d(0, 0, 0)
                                }
                            }
                            Component {
                                id: fireflyJarEffect
                                ShaderEffect {
                                    readonly property var art: fireflyJarLoader.item
                                    readonly property real pSize: art ? Math.max(1, art.pixelSize) : 1
                                    fragmentShader: "shaders/firefly-jar-flesh.frag.qsb"
                                    property var source
                                    property vector3d lamp0: art ? art.lamp0 : Qt.vector3d(0, 0, 0)
                                    property vector3d lamp1: art ? art.lamp1 : Qt.vector3d(0, 0, 0)
                                    property vector3d lamp2: art ? art.lamp2 : Qt.vector3d(0, 0, 0)
                                    property vector3d lamp3: art ? art.lamp3 : Qt.vector3d(0, 0, 0)
                                    property vector3d lamp4: art ? art.lamp4 : Qt.vector3d(0, 0, 0)
                                    property vector3d lamp5: art ? art.lamp5 : Qt.vector3d(0, 0, 0)
                                    property vector3d lamp6: art ? art.lamp6 : Qt.vector3d(0, 0, 0)
                                    property vector3d lamp7: art ? art.lamp7 : Qt.vector3d(0, 0, 0)
                                    property vector2d bodyOrigin: Qt.vector2d((fleshArt.x - (art ? art.x : 0)) / pSize,
                                                                             (fleshArt.y - (art ? art.y : 0)) / pSize)
                                    property vector2d bodySize: Qt.vector2d(fleshArt.width / pSize,
                                                                           fleshArt.height / pSize)
                                    property vector2d bodySquish: Qt.vector2d(fleshImpulse.scale * compression.xScale,
                                                                                fleshImpulse.scale * compression.yScale)
                                    property real bodyAngle: fleshImpulse.rotation * Math.PI / 180
                                }
                            }
                            Component {
                                id: lightboxEffect
                                ShaderEffect {
                                    readonly property var art: lightboxLoader.item
                                    fragmentShader: "shaders/lightbox-flesh.frag.qsb"
                                    property var source
                                    property real exposure: art ? art.exposure : 0
                                    property real scan: art ? art.scan : 0
                                    property vector2d hit: art ? art.hit : Qt.vector2d(0.5, 0.5)
                                }
                            }
                            Component {
                                id: prismRainEffect
                                ShaderEffect {
                                    readonly property var art: prismRainLoader.item
                                    fragmentShader: "shaders/prism-rain-flesh.frag.qsb"
                                    property var source
                                    property vector2d viewport: art ? art.viewport : Qt.vector2d(1, 1)
                                    property vector2d emitter: art ? art.emitter : Qt.vector2d(0, 0)
                                    property real extent: art ? art.extent : 1
                                    property real energy: art ? art.energy : 0
                                    property real sweep: art ? art.sweep : 0
                                    property vector2d bodyOrigin: Qt.vector2d(fleshArt.x, fleshArt.y)
                                    property vector2d bodySize: Qt.vector2d(fleshArt.width, fleshArt.height)
                                    property vector2d bodySquish: Qt.vector2d(fleshImpulse.scale * compression.xScale,
                                                                                fleshImpulse.scale * compression.yScale)
                                    property real bodyAngle: fleshImpulse.rotation * Math.PI / 180
                                }
                            }
                            Component {
                                id: sundialEffect
                                ShaderEffect {
                                    readonly property var art: sundialLoader.item
                                    fragmentShader: "shaders/sundial-flesh.frag.qsb"
                                    property var source
                                    property real sunAngle: art ? art.sunAngle : 0
                                }
                            }
                            Component {
                                id: stainedGlassEffect
                                ShaderEffect {
                                    readonly property var art: stainedGlassLoader.item
                                    fragmentShader: "shaders/stained-glass.frag.qsb"
                                    property var source
                                    property var panes: art ? art.paneMap : null
                                    property vector3d pulse0: art ? art.pulse0 : Qt.vector3d(0, 0, 0)
                                    property vector3d pulse1: art ? art.pulse1 : Qt.vector3d(0, 0, 0)
                                    property vector3d pulse2: art ? art.pulse2 : Qt.vector3d(0, 0, 0)
                                }
                            }
                            Loader {
                                id: liquidMetalMotionLoader
                                active: stage.cosmetic === "liquid_metal"
                                sourceComponent: LiquidMetalMotion { visible: true }
                            }
                            Loader {
                                id: roseArtLoader
                                active: stage.cosmetic === "rose"
                                sourceComponent: RoseArt {
                                    visible: true
                                    x: fleshArt.x; y: fleshArt.y
                                    width: 120 * pixelSize
                                    height: width
                                    pixelSize: stage.rosePixelScale
                                    particleLayer: rosePetalLayer
                                }
                            }
                            Image {
                                id: catArt
                                objectName: "catArt"
                                visible: stage.cosmetic === "cat"
                                anchors.fill: parent
                                source: visible ? (game.catMeowPlaying ? "../assets/skins/cat-open.png"
                                    : "../assets/skins/cat-closed.png") : ""
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                            }
                            Image {
                                id: mintPlant
                                objectName: "mintPlant"
                                visible: stage.cosmetic === "mint"
                                source: visible ? "../assets/skins/mint-plant.png" : ""
                                width: 56 * stage.commonPixelScale
                                height: 58 * stage.commonPixelScale
                                x: Math.round(fleshArt.x + (fleshArt.width - fleshArt.paintedWidth) / 2
                                    + fleshArt.paintedWidth * 0.56 - width / 2)
                                y: Math.round(Math.max(4, fleshArt.y + (fleshArt.height - fleshArt.paintedHeight) / 2
                                    + fleshArt.paintedHeight * 0.24 - height))
                                transform: Rotation {
                                    origin.x: mintPlant.width / 2
                                    origin.y: mintPlant.height
                                    angle: stage.mintShakeAngle
                                }
                                smooth: false
                                mipmap: false
                            }
                            Loader {
                                id: clockworkLoader
                                active: stage.cosmetic === "clockwork"
                                sourceComponent: ClockworkArt {
                                    objectName: "clockworkArt"
                                    visible: true
                                    width: stage.clockworkSize
                                    height: width
                                    x: (fleshImpulse.width - width) / 2
                                    y: (fleshImpulse.height - height) / 2
                                }
                            }
                            Loader {
                                id: magnetArtLoader
                                active: stage.cosmetic === "magnet"
                                sourceComponent: Image {
                                    source: "../assets/skins/magnet.png"
                                    x: fleshArt.x + (fleshArt.width - fleshArt.paintedWidth) / 2 - fleshArt.paintedWidth * 0.01 + stage.magnetPull * 9
                                    y: fleshArt.y + (fleshArt.height - fleshArt.paintedHeight) / 2 + fleshArt.paintedHeight * 0.63 - stage.magnetPull * 10
                                    width: fleshArt.paintedWidth * 0.59
                                    height: width
                                    rotation: stage.magnetSwing
                                    smooth: false
                                    mipmap: false
                                    fillMode: Image.PreserveAspectFit
                                }
                            }
                            Image {
                                visible: stage.cosmetic === "top_hat"
                                source: visible ? "image://skins/accessory/top_hat" : ""
                                x: (parent.width - fleshArt.paintedWidth) / 2 + fleshArt.paintedWidth * 0.31
                                y: (parent.height - fleshArt.paintedHeight) / 2 - fleshArt.paintedHeight * 0.07
                                width: fleshArt.paintedWidth * 0.38
                                height: width
                                smooth: false
                                fillMode: Image.PreserveAspectFit
                            }
                            Image {
                                id: commonAccessory
                                visible: ["paper_crown", "price_tag", "sticky_note", "button_badge"].indexOf(stage.cosmetic) >= 0
                                source: !visible ? ""
                                    : stage.cosmetic === "paper_crown" ? "../assets/skins/paper-crown.png"
                                    : stage.cosmetic === "price_tag" ? "../assets/skins/price-tag.png"
                                    : stage.cosmetic === "sticky_note" ? "../assets/skins/sticky-note.png"
                                    : "../assets/skins/button-badge.png"
                                width: (stage.cosmetic === "paper_crown" ? 40
                                    : stage.cosmetic === "price_tag" ? 32
                                    : stage.cosmetic === "sticky_note" ? 42 : 36) * stage.commonPixelScale
                                height: (stage.cosmetic === "paper_crown" ? 32
                                    : stage.cosmetic === "price_tag" ? 42
                                    : stage.cosmetic === "sticky_note" ? 36 : 36) * stage.commonPixelScale
                                x: Math.round(fleshArt.x + (fleshArt.width - fleshArt.paintedWidth) / 2
                                    + fleshArt.paintedWidth * (stage.cosmetic === "paper_crown" ? 0.55
                                    : stage.cosmetic === "price_tag" ? 0.18
                                    : stage.cosmetic === "sticky_note" ? 0.50 : 0.61) - width / 2)
                                y: Math.round(fleshArt.y + (fleshArt.height - fleshArt.paintedHeight) / 2
                                    + fleshArt.paintedHeight * (stage.cosmetic === "paper_crown" ? 0.01
                                    : stage.cosmetic === "price_tag" ? 0.42
                                    : stage.cosmetic === "sticky_note" ? 0.22 : 0.52))
                                transform: Rotation {
                                    origin.x: 8 * stage.commonPixelScale
                                    origin.y: 12 * stage.commonPixelScale
                                    angle: stage.cosmetic === "price_tag" ? stage.tagAngle : 0
                                }
                                smooth: false
                                mipmap: false
                                fillMode: Image.PreserveAspectFit
                            }
                            Loader {
                                id: uncommonArtLoader
                                anchors.fill: parent
                                active: ["wind_up_key", "party_hat", "sunglasses", "squeaky_toy", "tiny_flag"].indexOf(stage.cosmetic) >= 0
                                sourceComponent: UncommonAccessories {
                                    objectName: "uncommonArt"
                                    cosmetic: stage.cosmetic
                                    pixelScale: stage.commonPixelScale
                                    fleshLeft: fleshArt.x + (fleshArt.width - fleshArt.paintedWidth) / 2
                                    fleshTop: fleshArt.y + (fleshArt.height - fleshArt.paintedHeight) / 2
                                    fleshWidth: fleshArt.paintedWidth
                                    fleshHeight: fleshArt.paintedHeight
                                }
                            }
                            Loader {
                                id: ticketRollLoader
                                anchors.fill: parent
                                active: stage.cosmetic === "ticket_roll"
                                sourceComponent: TicketRollArt {
                                    objectName: "ticketRollArt"
                                    visible: true
                                    pixelScale: stage.commonPixelScale
                                    fleshLeft: fleshArt.x + (fleshArt.width - fleshArt.paintedWidth) / 2
                                    fleshTop: fleshArt.y + (fleshArt.height - fleshArt.paintedHeight) / 2
                                    fleshWidth: fleshArt.paintedWidth
                                    fleshHeight: fleshArt.paintedHeight
                                }
                            }
                            Loader {
                                id: pinballLoader
                                anchors.fill: parent
                                active: stage.cosmetic === "pinball"
                                sourceComponent: PinballArt {
                                    objectName: "pinballArt"
                                    visible: true
                                    pixelScale: stage.commonPixelScale
                                    fleshLeft: fleshArt.x + (fleshArt.width - fleshArt.paintedWidth) / 2
                                    fleshTop: fleshArt.y + (fleshArt.height - fleshArt.paintedHeight) / 2
                                    fleshWidth: fleshArt.paintedWidth
                                    fleshHeight: fleshArt.paintedHeight
                                }
                            }
                            SequentialAnimation {
                                id: compressionBounce
                                ParallelAnimation {
                                    NumberAnimation { target: compression; property: "xScale"; from: 1; to: stage.cosmetic === "wobble" ? 1.16 : 1.035; duration: stage.cosmetic === "wobble" ? 90 : 65; easing.type: Easing.OutQuad }
                                    NumberAnimation { target: compression; property: "yScale"; from: 1; to: stage.cosmetic === "wobble" ? 0.84 : 0.965; duration: stage.cosmetic === "wobble" ? 90 : 65; easing.type: Easing.OutQuad }
                                }
                                ParallelAnimation {
                                    NumberAnimation { target: compression; property: "xScale"; to: stage.cosmetic === "wobble" ? 0.89 : 0.99; duration: stage.cosmetic === "wobble" ? 150 : 95; easing.type: Easing.OutCubic }
                                    NumberAnimation { target: compression; property: "yScale"; to: stage.cosmetic === "wobble" ? 1.12 : 1.012; duration: stage.cosmetic === "wobble" ? 150 : 95; easing.type: Easing.OutCubic }
                                }
                                ParallelAnimation {
                                    NumberAnimation { target: compression; property: "xScale"; to: 1; duration: stage.cosmetic === "wobble" ? 280 : 120; easing.type: stage.cosmetic === "wobble" ? Easing.OutBack : Easing.OutQuad }
                                    NumberAnimation { target: compression; property: "yScale"; to: 1; duration: stage.cosmetic === "wobble" ? 280 : 120; easing.type: stage.cosmetic === "wobble" ? Easing.OutBack : Easing.OutQuad }
                                }
                            }
                        }
                        Loader {
                            id: blacksmithLoader
                            active: stage.cosmetic === "blacksmith"
                            sourceComponent: BlacksmithArt {
                                objectName: "blacksmithArt"
                                onImpact: compressionBounce.restart()
                                visible: true
                                pixelScale: Math.max(1, Math.floor(Math.min(fleshLayerContainer.width / 120, fleshLayerContainer.height / 140)))
                                width: 120 * pixelScale
                                height: 140 * pixelScale
                                x: Math.round((fleshLayerContainer.width - width) / 2)
                                y: Math.round(fleshLayerContainer.height / 2 - 65 * pixelScale)
                            }
                        }
                        Loader {
                            id: thunderheadLoader
                            anchors.fill: parent
                            active: stage.cosmetic === "thunderhead"
                            sourceComponent: ThunderheadArt {
                                objectName: "thunderheadArt"
                                visible: true
                                pixelScale: stage.commonPixelScale
                                fleshLeft: fleshArt.x + (fleshArt.width - fleshArt.paintedWidth) / 2
                                fleshTop: fleshArt.y + (fleshArt.height - fleshArt.paintedHeight) / 2
                                fleshWidth: fleshArt.paintedWidth
                                fleshHeight: fleshArt.paintedHeight
                            }
                        }
                    }
                    Image {
                        visible: stage.cosmetic === "pixel_tv"
                        source: visible ? "../assets/skins/pixel-tv-front.png" : ""
                        width: tvBody.width; height: tvBody.height
                        x: tvBody.x; y: tvBody.y
                        smooth: false
                        mipmap: false
                    }
                    Image {
                        visible: stage.cosmetic === "fishbowl"
                        source: visible ? "../assets/skins/fishbowl-frame.png" : ""
                        width: bowl.width; height: bowl.height
                        x: bowl.x; y: bowl.y
                        smooth: false
                        mipmap: false
                    }
                }
            }
            Loader {
                id: zeroGravityLoader
                anchors.fill: parent
                active: stage.cosmetic === "zero_gravity"
                z: 8
                sourceComponent: ZeroGravityMotion {
                    visible: true
                    bodySize: fleshArt.width
                }
            }
            Loader {
                id: glassCracksLoader
                anchors.fill: parent
                active: stage.cosmetic === "reflection"
                z: 20
                sourceComponent: PixelCracks {
                    objectName: "glassCracks"
                    visible: true
                    screenX: mirrorFrame.x + mirrorGlass.x
                    screenY: mirrorFrame.y + mirrorGlass.y
                    screenWidth: mirrorGlass.width
                    screenHeight: mirrorGlass.height
                    pixelSize: mirrorFrame.pixel
                    baseRayLength: 8
                    crackColor: "#e5fbff"
                    edgeColor: "#abc8d5"
                    frameBranchDistance: 12
                }
            }
            Loader {
                id: tvCracksLoader
                anchors.fill: parent
                active: stage.cosmetic === "pixel_tv"
                z: 20
                sourceComponent: PixelCracks {
                    objectName: "tvCracks"
                    visible: true
                    screenX: tvBody.x + tvBody.width * 20 / 120
                    screenY: tvBody.y + tvBody.height * 24 / 94
                    screenWidth: tvBody.width * 80 / 120
                    screenHeight: tvBody.height * 44 / 94
                    pixelSize: Math.max(4, Math.round(tvBody.width / 60))
                }
            }
            Repeater {
                id: mintLeaves
                model: stage.cosmetic === "mint" ? 24 : 0
                delegate: Image {
                    id: looseLeaf
                    objectName: "mintLeafParticle"
                    visible: stage.cosmetic === "mint"
                    source: "../assets/skins/mint-leaf.png"
                    width: 14 * stage.commonPixelScale
                    height: 13 * stage.commonPixelScale
                    smooth: false
                    mipmap: false
                    z: 11
                    property real life: 0
                    property real startX: 0
                    property real startY: 0
                    property real drift: 0
                    property real fall: 0
                    property real spin: 0
                    x: Math.round(startX + drift * life + Math.sin(life * 10) * 6 * stage.commonPixelScale - width / 2)
                    y: Math.round(startY + fall * life * life - height / 2)
                    rotation: spin * life
                    opacity: life <= 0 ? 0 : Math.min(1, life * 12) * (1 - life)
                    function launch(atX, atY, side) {
                        motion.stop()
                        startX = atX
                        startY = atY
                        drift = side * (20 + Math.random() * 20) * stage.commonPixelScale
                        fall = (35 + Math.random() * 28) * stage.commonPixelScale
                        spin = side * (35 + Math.random() * 55)
                        life = 0
                        motion.start()
                    }
                    NumberAnimation {
                        id: motion
                        target: looseLeaf
                        property: "life"
                        from: 0; to: 1
                        duration: 2900
                        easing.type: Easing.Linear
                    }
                }
            }
            Repeater {
                id: flecks
                model: 24
                delegate: Rectangle {
                    id: fleck
                    objectName: "clickParticle"
                    property real startX: 0
                    property real startY: 0
                    property real endX: 0
                    property real endY: 0
                    width: stage.cosmetic === "opal" || stage.cosmetic === "star_map" || stage.cosmetic === "aurora_ribbon"
                        || stage.cosmetic === "neon_outline"
                        ? (index % 3 === 0 ? 3 : 2) : index % 3 === 0 ? 6 : 4
                    height: width
                    color: stage.cosmetic === "magnet" ? (index % 2 === 0 ? "#42d4ef" : "#e5faff")
                        : stage.cosmetic === "clockwork" ? (index % 2 === 0 ? "#ddbd77" : "#899cb8")
                        : stage.cosmetic === "gold" ? (index % 2 === 0 ? "#ffc25c" : "#fff2b4")
                        : stage.cosmetic === "sandcastle" ? (index % 2 === 0 ? "#bd8c4a" : "#f0cb8a")
                        : stage.cosmetic === "liquid_metal" ? (index % 2 === 0 ? "#718b9a" : "#dcecf1")
                        : stage.cosmetic === "opal" ? ["#eaf0de", "#a3dcd9", "#e9b9cd", "#ecd7a4"][index % 4]
                        : stage.cosmetic === "star_map" ? (index % 4 === 0 ? "#f0d69b" : "#b5e7f0")
                        : stage.cosmetic === "neon_outline" ? (index%2===0 ? "#8cecf1" : "#ed85b8")
                        : stage.cosmetic === "aurora_ribbon" ? ["#82f1ca", "#6dd9ef", "#6d8edb"][index % 3]
                        : stage.cosmetic === "comet" ? (index % 2 === 0 ? "#d7b1e0" : "#fff0c1")
                        : stage.cosmetic === "bitcrush" ? (index % 2 === 0 ? "#8ee7eb" : "#f8d477")
                        : index % 3 === 0 ? "#e95b68" : index % 3 === 1 ? "#a32c42" : "#f39292"
                    opacity: 0
                    function launch(x, y, dx, dy) {
                        motion.stop()
                        startX = x
                        startY = y
                        endX = x + dx
                        endY = y + dy
                        fleck.x = x
                        fleck.y = y
                        motion.start()
                    }
                    ParallelAnimation {
                        id: motion
                        NumberAnimation { target: fleck; property: "x"; from: fleck.startX; to: fleck.endX; duration: 340; easing.type: Easing.OutQuad }
                        NumberAnimation { target: fleck; property: "y"; from: fleck.startY; to: fleck.endY; duration: 340; easing.type: Easing.OutQuad }
                        NumberAnimation { target: fleck; property: "opacity"; from: 1; to: 0; duration: 340 }
                    }
                }
            }
            Repeater {
                id: droplets
                model: 24
                delegate: Rectangle {
                    id: droplet
                    objectName: "streakDroplet"
                    width: stellar || auroral ? (index % 3 === 0 ? 2 : 1) : index % 3 === 0 ? 5 : 3
                    height: stellar || sandy ? width : index % 3 === 0 ? 7 : 5
                    readonly property bool mercury: stage.cosmetic === "liquid_metal"
                    readonly property bool sandy: stage.cosmetic === "sandcastle"
                    readonly property bool pearly: stage.cosmetic === "opal"
                    readonly property bool stellar: stage.cosmetic === "star_map"
                    readonly property bool auroral: stage.cosmetic === "aurora_ribbon"
                    property bool pearlLanding: false
                    color: mercury ? "#839aa7" : sandy ? (index % 2 === 0 ? "#ebc38a" : "#af8249")
                        : pearly ? ["#e1eadc", "#a9d9d5", "#e8bbd1", "#ebd5a4"][index % 4]
                        : stellar ? (index % 4 === 0 ? "#d9c594" : "#8cbfd4")
                        : auroral ? (index % 2 === 0 ? "#78dbd4" : "#8bc8ed")
                        : index % 2 === 0 ? "#ed6880" : "#ac334d"
                    radius: mercury ? width / 2 : sandy || stellar ? 0 : 1
                    opacity: 0
                    Rectangle {
                        visible: droplet.mercury || droplet.pearly
                        x: 1; y: 1
                        width: 2; height: 2
                        color: "#f1fbff"
                        radius: 1
                    }
                    property real startY: 0
                    property real endY: 0
                    function launch(atX, atY, bottomY) {
                        motion.stop()
                        pearlLanding = pearly && index % 2 === 0
                        x = atX + (Math.random() - 0.5) * 22
                        startY = atY
                        endY = Math.max(atY + 12, bottomY)
                        y = startY
                        motion.start()
                    }
                    ParallelAnimation {
                        id: motion
                        onFinished: {
                            if (droplet.pearlLanding && droplet.pearly && opalStreakLoader.item)
                                opalStreakLoader.item.splash((droplet.x + droplet.width / 2) / Math.max(1, stage.width))
                        }
                        NumberAnimation { target: droplet; property: "y"; from: droplet.startY; to: droplet.endY; duration: 500; easing.type: Easing.InQuad }
                        SequentialAnimation {
                            NumberAnimation { target: droplet; property: "opacity"; from: 1; to: 0.85; duration: 420 }
                            NumberAnimation { target: droplet; property: "opacity"; to: 0; duration: 80 }
                        }
                    }
                }
            }
            Item {
                id: goldCoinFlights
                anchors.fill: parent
            }
            Item {
                id: rosePetalLayer
                anchors.fill: parent
                z: 11
            }
            Item {
                id: temporalEchoFlashes
                anchors.fill: parent
                z: 11
            }
            Item {
                id: sunlightSparks
                anchors.fill: parent
                z: 11
            }
            Item {
                id: prismRainFront
                anchors.fill: parent
                z: 8
            }
            Item {
                id: lightboxFront
                anchors.fill: parent
                z: 8
            }
            Item {
                id: fireflyJarFront
                anchors.fill: parent
                z: 8
            }
            Item {
                id: opalGlints
                anchors.fill: parent
                z: 8
            }
            Item {
                id: deepBlueFront
                anchors.fill: parent
                z: 8
            }
            Repeater {
                id: fallingCrates
                model: 8
                delegate: FallingCrate {
                    onLanded: function(dropId, atX, atY) {
                        stage.burst(atX, atY)
                        const info = ((game.catalog.progression || {}).crateTiers || []).find(function(item) { return item.id === tier })
                        stage.popup(atX, atY - 24, "+1 " + (info ? info.name : tier) + " Crate", "#ffffff", true)
                        game.collectCrateDrop(dropId)
                        game.playEffectSound("collect")
                    }
                }
            }
            Repeater {
                id: whiteBurst
                model: 32
                delegate: Rectangle {
                    id: spark
                    width: index % 4 === 0 ? 12 : 7
                    height: width
                    radius: width / 2
                    color: "#96ffffff"
                    opacity: 0
                    property real endX: 0
                    property real endY: 0
                    Rectangle {
                        anchors.centerIn: parent
                        width: 3; height: 3; radius: 1.5
                        color: "white"
                    }
                    function launch(atX, atY, dx, dy) {
                        flare.stop()
                        x = atX - width / 2
                        y = atY - height / 2
                        endX = x + dx
                        endY = y + dy
                        flare.start()
                    }
                    ParallelAnimation {
                        id: flare
                        NumberAnimation { target: spark; property: "x"; to: spark.endX; duration: 430; easing.type: Easing.OutCubic }
                        NumberAnimation { target: spark; property: "y"; to: spark.endY; duration: 430; easing.type: Easing.OutCubic }
                        NumberAnimation { target: spark; property: "opacity"; from: 1; to: 0; duration: 430 }
                    }
                }
            }
            Repeater {
                id: gainTexts
                model: 16
                delegate: Text {
                    id: gainText
                    z: 12
                    opacity: 0
                    font.family: pane.theme.mono
                    font.bold: true
                    font.pixelSize: 24
                    style: Text.Outline
                    styleColor: "#271217"
                    property real endY: 0
                    function launch(atX, atY, label, tint, large) {
                        floatAway.stop()
                        text = label
                        color = tint
                        font.pixelSize = large ? 27 : 24
                        x = Math.max(0, Math.min(stage.width - width, atX - width / 2))
                        y = Math.max(34, Math.min(stage.height - height - 4, atY))
                        endY = Math.max(34, y - (large ? 58 : 52))
                        opacity = 1
                        floatAway.start()
                    }
                    ParallelAnimation {
                        id: floatAway
                        NumberAnimation { target: gainText; property: "y"; to: gainText.endY; duration: 790; easing.type: Easing.OutCubic }
                        NumberAnimation { target: gainText; property: "scale"; from: 1.22; to: 1; duration: 290; easing.type: Easing.OutBack }
                        SequentialAnimation {
                            PauseAnimation { duration: 220 }
                            NumberAnimation { target: gainText; property: "opacity"; from: 1; to: 0; duration: 570 }
                        }
                    }
                }
            }
        }
    }
    Text {
        text: CurrencyFormat.format(pane.live.totalClicks, true) + " total clicks"
        color: pane.theme.muted
        font.pixelSize: 13
        horizontalAlignment: Text.AlignHCenter
        Layout.fillWidth: true
        elide: Text.ElideRight
    }
    function amount(value) {
        return CurrencyFormat.format(value, pane.preferences.show_full_numbers === true)
    }
}
