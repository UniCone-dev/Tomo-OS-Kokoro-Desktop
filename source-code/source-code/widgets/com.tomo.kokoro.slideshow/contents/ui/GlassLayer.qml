import QtQuick

// One painted layer of the glass card.
//  mode "back":  soft shadow + fill (solid/gradient) + shine (unless shineOnTop) + border
//  mode "front": only the shine, drawn ABOVE the content (used for photos)
Canvas {
    id: layer
    property string mode: "back"
    property Item card

    property var deps: card ? [card.baseColor, card.gradientColor, card.gradientEnabled, card.gradientDirection,
                               card.fillOpacity, card.radius, card.borderWidth, card.borderColor, card.borderOpacity,
                               card.shadowEnabled, card.shadowStrength, card.shineStyle, card.shineStrength,
                               card.shineOnTop, card.inset, width, height] : []
    onDepsChanged: requestPaint()
    onAvailableChanged: if (available) requestPaint()

    onPaint: {
        if (!card)
            return;
        var ctx = getContext("2d");
        ctx.reset();
        ctx.clearRect(0, 0, width, height);
        var m = card.inset;
        var x = m, y = m, w = width - 2 * m, h = height - 2 * m;
        if (w <= 2 || h <= 2)
            return;
        var r = Math.max(0, Math.min(card.radius, w / 2, h / 2));

        function shape(px, py, pw, ph, pr) {
            ctx.beginPath();
            if (pr <= 0.5) {
                ctx.rect(px, py, pw, ph);
                return;
            }
            ctx.moveTo(px + pr, py);
            ctx.lineTo(px + pw - pr, py);
            ctx.arcTo(px + pw, py, px + pw, py + pr, pr);
            ctx.lineTo(px + pw, py + ph - pr);
            ctx.arcTo(px + pw, py + ph, px + pw - pr, py + ph, pr);
            ctx.lineTo(px + pr, py + ph);
            ctx.arcTo(px, py + ph, px, py + ph - pr, pr);
            ctx.lineTo(px, py + pr);
            ctx.arcTo(px, py, px + pr, py, pr);
            ctx.closePath();
        }

        function paintShine() {
            var s = card.shineStrength;
            var st = card.shineStyle;
            if (st === 0 || s <= 0)
                return;
            ctx.save();
            shape(x, y, w, h, r);
            ctx.clip();
            if (st === 1 || st === 3) {          // glossy top highlight
                var g1 = ctx.createLinearGradient(x, y, x, y + h * 0.62);
                g1.addColorStop(0.0, Qt.rgba(1, 1, 1, 0.58 * s));
                g1.addColorStop(0.5, Qt.rgba(1, 1, 1, 0.13 * s));
                g1.addColorStop(1.0, Qt.rgba(1, 1, 1, 0.0));
                ctx.fillStyle = g1;
                ctx.fillRect(x, y, w, h * 0.62);
            }
            if (st === 2 || st === 3) {          // diagonal glass streaks
                var g2 = ctx.createLinearGradient(x, y, x + w, y + h);
                g2.addColorStop(0.00, Qt.rgba(1, 1, 1, 0.0));
                g2.addColorStop(0.30, Qt.rgba(1, 1, 1, 0.0));
                g2.addColorStop(0.38, Qt.rgba(1, 1, 1, 0.30 * s));
                g2.addColorStop(0.47, Qt.rgba(1, 1, 1, 0.06 * s));
                g2.addColorStop(0.53, Qt.rgba(1, 1, 1, 0.20 * s));
                g2.addColorStop(0.64, Qt.rgba(1, 1, 1, 0.0));
                g2.addColorStop(1.00, Qt.rgba(1, 1, 1, 0.0));
                ctx.fillStyle = g2;
                ctx.fillRect(x, y, w, h);
            }
            ctx.restore();
        }

        if (mode === "back") {
            // 1) shadow: draw a blurred shape, then punch the card shape out so
            //    translucent cards do not show a dark shape through themselves
            if (card.shadowEnabled && card.shadowStrength > 0) {
                ctx.save();
                ctx.shadowColor = Qt.rgba(0, 0, 0, Math.min(0.85, 0.75 * card.shadowStrength));
                ctx.shadowBlur = 16;
                ctx.shadowOffsetX = 0;
                ctx.shadowOffsetY = 4;
                ctx.fillStyle = "#000000";
                shape(x, y, w, h, r);
                ctx.fill();
                ctx.restore();
                ctx.save();
                ctx.globalCompositeOperation = "destination-out";
                ctx.fillStyle = "#000000";
                shape(x, y, w, h, r);
                ctx.fill();
                ctx.restore();
            }
            // 2) fill
            var a = card.fillOpacity;
            var c1 = Qt.rgba(card.baseColor.r, card.baseColor.g, card.baseColor.b, a);
            var c2 = Qt.rgba(card.gradientColor.r, card.gradientColor.g, card.gradientColor.b, a);
            if (card.gradientEnabled) {
                var g;
                if (card.gradientDirection === 0)
                    g = ctx.createLinearGradient(x, y, x, y + h);
                else if (card.gradientDirection === 1)
                    g = ctx.createLinearGradient(x, y, x + w, y);
                else
                    g = ctx.createLinearGradient(x, y, x + w, y + h);
                g.addColorStop(0, c1);
                g.addColorStop(1, c2);
                ctx.fillStyle = g;
            } else {
                ctx.fillStyle = c1;
            }
            shape(x, y, w, h, r);
            ctx.fill();
            // 3) shine (under the content)
            if (!card.shineOnTop)
                paintShine();
            // 4) border
            if (card.borderWidth > 0 && card.borderOpacity > 0) {
                var bw = card.borderWidth;
                ctx.lineWidth = bw;
                ctx.strokeStyle = Qt.rgba(card.borderColor.r, card.borderColor.g, card.borderColor.b, card.borderOpacity);
                shape(x + bw / 2, y + bw / 2, w - bw, h - bw, Math.max(0, r - bw / 2));
                ctx.stroke();
            }
        } else if (card.shineOnTop) {
            paintShine();
        }
    }
}
