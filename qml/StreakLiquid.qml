import QtQuick

Item {
    id: root
    property real fill: 0
    property real phase: 0
    property bool mercury: false
    opacity: 0.86
    Behavior on fill { NumberAnimation { duration: 340; easing.type: Easing.OutQuad } }
    onFillChanged: if (fill <= 0) canvas.requestPaint()
    onVisibleChanged: if (visible && fill > 0) canvas.requestPaint()
    onMercuryChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
    Timer {
        interval: 55
        repeat: true
        running: root.visible && root.fill > 0
        onTriggered: { root.phase += 0.12; canvas.requestPaint() }
    }
    Canvas {
        id: canvas
        width: Math.max(1, Math.round(root.width / 2))
        height: Math.max(1, Math.round(root.height / 2))
        scale: 2
        transformOrigin: Item.TopLeft
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            const w = root.width
            const h = root.height
            if (root.fill <= 0 || w <= 0 || h <= 0) return
            ctx.save()
            ctx.scale(0.5, 0.5)
            const level = Math.max(0, Math.min(1, root.fill / 100))
            const top = h * (1 - 0.84 * level)
            function surface(x) {
                if (root.mercury)
                    return top + 2.6 * Math.sin(x * 0.028 + root.phase) + 1.3 * Math.sin(x * 0.064 - root.phase)
                return Math.round((top + 3 * Math.sin(x * 0.037 + root.phase)
                    + 2 * Math.sin(x * 0.071 - root.phase * 0.7)) / 2) * 2
            }
            ctx.beginPath()
            ctx.moveTo(0, h)
            ctx.lineTo(0, surface(0))
            for (let x = 8; x <= w + 8; x += 8) ctx.lineTo(x, surface(x))
            ctx.lineTo(w, h)
            ctx.closePath()
            if (root.mercury) {
                const sheen = ctx.createLinearGradient(0, top, 0, h)
                sheen.addColorStop(0, "#c0d5df")
                sheen.addColorStop(0.065, "#667884")
                sheen.addColorStop(0.20, "#293540")
                sheen.addColorStop(0.43, "#586c79")
                sheen.addColorStop(0.53, "#a2b7c1")
                sheen.addColorStop(0.68, "#687d89")
                sheen.addColorStop(1, "#31414d")
                ctx.fillStyle = sheen
            } else {
                ctx.fillStyle = "#6d1c31"
            }
            ctx.fill()

            ctx.beginPath()
            ctx.moveTo(0, surface(0))
            for (let x = 8; x <= w + 8; x += 8) ctx.lineTo(x, surface(x))
            ctx.strokeStyle = root.mercury ? "#e2f2f7" : level > 0.92 ? "#ffacbb" : "#d95670"
            ctx.lineWidth = level > 0.92 ? 3 : 2
            ctx.stroke()

            ctx.fillStyle = root.mercury ? "#94bac5" : "#ad3a54"
            for (let i = 0; i < 8; ++i) {
                const x = (i * 73 + 29) % Math.max(1, w)
                const y = top + 14 + ((i * 97 + root.phase * 11) % Math.max(1, h - top - 18))
                if (y < h - 4) ctx.fillRect(Math.round(x), Math.round(y),
                    root.mercury ? 5 + i % 4 : i % 3 === 0 ? 4 : 2, root.mercury ? 1 : 2)
            }
            ctx.restore()
        }
    }
}
