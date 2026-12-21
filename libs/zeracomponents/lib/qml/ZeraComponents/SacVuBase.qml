import QtQuick 2.14

SacVuDefaults {
    id: root
    readonly property real relOvershootPos: 1 / overshootFactor
    function xor(a, b) { return a !== b }

    // The VU is drawn directly in a single render pass instead of via an
    // OpacityMask. The mask forced the whole source and mask to be rendered
    // into framebuffer objects on every live `actual` update, which is very
    // expensive when every GL call is forwarded over a websocket (WebGL).
    //
    // Instead each layer is decomposed into a plain middle rectangle plus
    // stadium-shaped end caps (diameter = 2 * radius). Cap pieces are drawn
    // as full-diameter stadiums inside a `clip: true` container spanning only
    // the part of the cap the layer actually covers, so the rounded outline
    // stays exact without a mask. All intervals below are given in "axis
    // coordinates": 0 at the start end (the end the value grows from),
    // axisLen at the end.
    Item {
        id: vu
        anchors.fill: parent
        readonly property real overshootColor1StartPos: softOvershoot ? 0.2 : 0
        readonly property real axisLen: horizontal ? width : height
        readonly property real crossLen: horizontal ? height : width
        readonly property real startDiameter: 2 * vuStartRadius
        readonly property real endDiameter: 2 * vuEndRadius
        readonly property real startCenter: vuStartRadius
        readonly property real endCenter: axisLen - vuEndRadius
        // Gradient runs from the start end toward the end when this is true,
        // otherwise from the end toward the start.
        readonly property bool gradientDirect: (horizontal && !mirror) || (!horizontal && mirror)

        // Layer intervals in axis coordinates.
        readonly property real relActual: actual / (overshootFactor * nominal)
        readonly property real relativeLength: 1 - relActual
        readonly property real overshootFrom: Math.max(0, Math.min(axisLen, relOvershootPos * axisLen))
        readonly property real overshootTo: axisLen
        readonly property real nominalFrom: 0
        readonly property real nominalTo: Math.max(0, Math.min(axisLen, relOvershootPos * axisLen))
        readonly property real hidingFrom: Math.max(0, Math.min(axisLen, (1 - relativeLength) * axisLen))
        readonly property real hidingTo: axisLen

        // Geometry helpers: axis interval [a0, a1] -> item geometry.
        function pieceX(a0, a1) { return horizontal ? (!mirror ? a0 : axisLen - a1) : 0 }
        function pieceY(a0, a1) { return horizontal ? 0 : (mirror ? a0 : axisLen - a1) }
        function pieceW(a0, a1) { return horizontal ? (a1 - a0) : crossLen }
        function pieceH(a0, a1) { return horizontal ? crossLen : (a1 - a0) }
        // Position of axis coordinate `a` relative to a container spanning
        // axis interval [c0, c1].
        function relX(a, c0, c1, d) { return horizontal ? (!mirror ? a - c0 : c1 - a - d) : 0 }
        function relY(a, c0, c1, d) { return horizontal ? 0 : (mirror ? a - c0 : c1 - a - d) }
        // Remap a gradient stop position (fraction of the overshoot layer's
        // interval) into the fraction of a piece spanning [spanStart, spanEnd].
        function remapGradientPos(q, layerFrom, layerTo, spanStart, spanEnd) {
            var lenL = layerTo - layerFrom
            var lenP = spanEnd - spanStart
            if (lenP <= 0 || lenL <= 0)
                return 0
            return gradientDirect ? (layerFrom + q * lenL - spanStart) / lenP
                                  : (spanEnd - layerTo + q * lenL) / lenP
        }
        // Global (overshoot-layer-relative) gradient stops, as before.
        readonly property real gradientStop0Pos: xor(horizontal, mirror) ? 1 : 0
        readonly property color gradientStop0Color: vuOvershootColor2
        readonly property real gradientStop1Pos: xor(horizontal, mirror) ? overshootColor1StartPos : 1 - overshootColor1StartPos
        readonly property color gradientStop1Color: vuOvershootColor1
        readonly property real gradientStop2Pos: softOvershoot ? (xor(horizontal, mirror) ? 0 : 1) : -1
        readonly property color gradientStop2Color: vuNominalColor

        // --- Overshoot layer (gradient) ---
        Rectangle { // middle
            visible: Math.min(vu.overshootTo, vu.endCenter) > Math.max(vu.overshootFrom, vu.startCenter)
            x: vu.pieceX(Math.max(vu.overshootFrom, vu.startCenter), Math.min(vu.overshootTo, vu.endCenter))
            y: vu.pieceY(Math.max(vu.overshootFrom, vu.startCenter), Math.min(vu.overshootTo, vu.endCenter))
            width: vu.pieceW(Math.max(vu.overshootFrom, vu.startCenter), Math.min(vu.overshootTo, vu.endCenter))
            height: vu.pieceH(Math.max(vu.overshootFrom, vu.startCenter), Math.min(vu.overshootTo, vu.endCenter))
            gradient: Gradient {
                orientation: horizontal ? Gradient.Horizontal : Gradient.Vertical
                GradientStop { position: vu.remapGradientPos(vu.gradientStop0Pos, vu.overshootFrom, vu.overshootTo, Math.max(vu.overshootFrom, vu.startCenter), Math.min(vu.overshootTo, vu.endCenter)); color: vu.gradientStop0Color }
                GradientStop { position: vu.remapGradientPos(vu.gradientStop1Pos, vu.overshootFrom, vu.overshootTo, Math.max(vu.overshootFrom, vu.startCenter), Math.min(vu.overshootTo, vu.endCenter)); color: vu.gradientStop1Color }
                GradientStop { position: vu.remapGradientPos(vu.gradientStop2Pos, vu.overshootFrom, vu.overshootTo, Math.max(vu.overshootFrom, vu.startCenter), Math.min(vu.overshootTo, vu.endCenter)); color: vu.gradientStop2Color }
            }
        }
        Item { // start cap
            visible: vu.startDiameter > 0 && vu.overshootFrom < vu.startDiameter && vu.overshootTo > 0
            clip: true
            x: vu.pieceX(0, Math.min(vu.overshootTo, vu.startDiameter))
            y: vu.pieceY(0, Math.min(vu.overshootTo, vu.startDiameter))
            width: vu.pieceW(0, Math.min(vu.overshootTo, vu.startDiameter))
            height: vu.pieceH(0, Math.min(vu.overshootTo, vu.startDiameter))
            Rectangle {
                x: vu.relX(0, 0, Math.min(vu.overshootTo, vu.startDiameter), vu.startDiameter)
                y: vu.relY(0, 0, Math.min(vu.overshootTo, vu.startDiameter), vu.startDiameter)
                width: vu.pieceW(0, vu.startDiameter)
                height: vu.pieceH(0, vu.startDiameter)
                radius: vuStartRadius
                gradient: Gradient {
                    orientation: horizontal ? Gradient.Horizontal : Gradient.Vertical
                    GradientStop { position: vu.remapGradientPos(vu.gradientStop0Pos, vu.overshootFrom, vu.overshootTo, 0, vu.startDiameter); color: vu.gradientStop0Color }
                    GradientStop { position: vu.remapGradientPos(vu.gradientStop1Pos, vu.overshootFrom, vu.overshootTo, 0, vu.startDiameter); color: vu.gradientStop1Color }
                    GradientStop { position: vu.remapGradientPos(vu.gradientStop2Pos, vu.overshootFrom, vu.overshootTo, 0, vu.startDiameter); color: vu.gradientStop2Color }
                }
            }
        }
        Item { // end cap
            visible: vu.endDiameter > 0 && vu.overshootFrom < vu.axisLen
            clip: true
            x: vu.pieceX(Math.max(vu.overshootFrom, vu.axisLen - vu.endDiameter), vu.axisLen)
            y: vu.pieceY(Math.max(vu.overshootFrom, vu.axisLen - vu.endDiameter), vu.axisLen)
            width: vu.pieceW(Math.max(vu.overshootFrom, vu.axisLen - vu.endDiameter), vu.axisLen)
            height: vu.pieceH(Math.max(vu.overshootFrom, vu.axisLen - vu.endDiameter), vu.axisLen)
            Rectangle {
                x: vu.relX(vu.axisLen - vu.endDiameter, Math.max(vu.overshootFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                y: vu.relY(vu.axisLen - vu.endDiameter, Math.max(vu.overshootFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                width: vu.pieceW(vu.axisLen - vu.endDiameter, vu.axisLen)
                height: vu.pieceH(vu.axisLen - vu.endDiameter, vu.axisLen)
                radius: vuEndRadius
                gradient: Gradient {
                    orientation: horizontal ? Gradient.Horizontal : Gradient.Vertical
                    GradientStop { position: vu.remapGradientPos(vu.gradientStop0Pos, vu.overshootFrom, vu.overshootTo, vu.axisLen - vu.endDiameter, vu.axisLen); color: vu.gradientStop0Color }
                    GradientStop { position: vu.remapGradientPos(vu.gradientStop1Pos, vu.overshootFrom, vu.overshootTo, vu.axisLen - vu.endDiameter, vu.axisLen); color: vu.gradientStop1Color }
                    GradientStop { position: vu.remapGradientPos(vu.gradientStop2Pos, vu.overshootFrom, vu.overshootTo, vu.axisLen - vu.endDiameter, vu.axisLen); color: vu.gradientStop2Color }
                }
            }
        }

        // --- Nominal layer ---
        Rectangle { // middle
            color: vuNominalColor
            visible: Math.min(vu.nominalTo, vu.endCenter) > Math.max(vu.nominalFrom, vu.startCenter)
            x: vu.pieceX(Math.max(vu.nominalFrom, vu.startCenter), Math.min(vu.nominalTo, vu.endCenter))
            y: vu.pieceY(Math.max(vu.nominalFrom, vu.startCenter), Math.min(vu.nominalTo, vu.endCenter))
            width: vu.pieceW(Math.max(vu.nominalFrom, vu.startCenter), Math.min(vu.nominalTo, vu.endCenter))
            height: vu.pieceH(Math.max(vu.nominalFrom, vu.startCenter), Math.min(vu.nominalTo, vu.endCenter))
        }
        Item { // start cap
            visible: vu.startDiameter > 0 && vu.nominalFrom < vu.startDiameter && vu.nominalTo > 0
            clip: true
            x: vu.pieceX(0, Math.min(vu.nominalTo, vu.startDiameter))
            y: vu.pieceY(0, Math.min(vu.nominalTo, vu.startDiameter))
            width: vu.pieceW(0, Math.min(vu.nominalTo, vu.startDiameter))
            height: vu.pieceH(0, Math.min(vu.nominalTo, vu.startDiameter))
            Rectangle {
                x: vu.relX(0, 0, Math.min(vu.nominalTo, vu.startDiameter), vu.startDiameter)
                y: vu.relY(0, 0, Math.min(vu.nominalTo, vu.startDiameter), vu.startDiameter)
                width: vu.pieceW(0, vu.startDiameter)
                height: vu.pieceH(0, vu.startDiameter)
                radius: vuStartRadius
                color: vuNominalColor
            }
        }
        Item { // end cap
            visible: vu.endDiameter > 0 && vu.nominalTo > Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter)
            clip: true
            x: vu.pieceX(Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen))
            y: vu.pieceY(Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen))
            width: vu.pieceW(Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen))
            height: vu.pieceH(Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen))
            // Drawn 6x: repeated painting decays the antialiased
            // edge's blend with the layer below (the old OpacityMask
            // achieved the same by masking after compositing).
            Rectangle {
                x: vu.relX(vu.axisLen - vu.endDiameter, Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen), vu.endDiameter)
                y: vu.relY(vu.axisLen - vu.endDiameter, Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen), vu.endDiameter)
                width: vu.pieceW(vu.axisLen - vu.endDiameter, vu.axisLen)
                height: vu.pieceH(vu.axisLen - vu.endDiameter, vu.axisLen)
                radius: vuEndRadius
                color: vuNominalColor
            }
            Rectangle {
                x: vu.relX(vu.axisLen - vu.endDiameter, Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen), vu.endDiameter)
                y: vu.relY(vu.axisLen - vu.endDiameter, Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen), vu.endDiameter)
                width: vu.pieceW(vu.axisLen - vu.endDiameter, vu.axisLen)
                height: vu.pieceH(vu.axisLen - vu.endDiameter, vu.axisLen)
                radius: vuEndRadius
                color: vuNominalColor
            }
            Rectangle {
                x: vu.relX(vu.axisLen - vu.endDiameter, Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen), vu.endDiameter)
                y: vu.relY(vu.axisLen - vu.endDiameter, Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen), vu.endDiameter)
                width: vu.pieceW(vu.axisLen - vu.endDiameter, vu.axisLen)
                height: vu.pieceH(vu.axisLen - vu.endDiameter, vu.axisLen)
                radius: vuEndRadius
                color: vuNominalColor
            }
            Rectangle {
                x: vu.relX(vu.axisLen - vu.endDiameter, Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen), vu.endDiameter)
                y: vu.relY(vu.axisLen - vu.endDiameter, Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen), vu.endDiameter)
                width: vu.pieceW(vu.axisLen - vu.endDiameter, vu.axisLen)
                height: vu.pieceH(vu.axisLen - vu.endDiameter, vu.axisLen)
                radius: vuEndRadius
                color: vuNominalColor
            }
            Rectangle {
                x: vu.relX(vu.axisLen - vu.endDiameter, Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen), vu.endDiameter)
                y: vu.relY(vu.axisLen - vu.endDiameter, Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen), vu.endDiameter)
                width: vu.pieceW(vu.axisLen - vu.endDiameter, vu.axisLen)
                height: vu.pieceH(vu.axisLen - vu.endDiameter, vu.axisLen)
                radius: vuEndRadius
                color: vuNominalColor
            }
            Rectangle {
                x: vu.relX(vu.axisLen - vu.endDiameter, Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen), vu.endDiameter)
                y: vu.relY(vu.axisLen - vu.endDiameter, Math.max(vu.nominalFrom, vu.axisLen - vu.endDiameter), Math.min(vu.nominalTo, vu.axisLen), vu.endDiameter)
                width: vu.pieceW(vu.axisLen - vu.endDiameter, vu.axisLen)
                height: vu.pieceH(vu.axisLen - vu.endDiameter, vu.axisLen)
                radius: vuEndRadius
                color: vuNominalColor
            }
        }

        // --- Hiding layer (covers the unfilled part with the back color) ---
        Rectangle { // middle
            color: vuBackColor
            visible: Math.min(vu.hidingTo, vu.endCenter) > Math.max(vu.hidingFrom, vu.startCenter)
            x: vu.pieceX(Math.max(vu.hidingFrom, vu.startCenter), Math.min(vu.hidingTo, vu.endCenter))
            y: vu.pieceY(Math.max(vu.hidingFrom, vu.startCenter), Math.min(vu.hidingTo, vu.endCenter))
            width: vu.pieceW(Math.max(vu.hidingFrom, vu.startCenter), Math.min(vu.hidingTo, vu.endCenter))
            height: vu.pieceH(Math.max(vu.hidingFrom, vu.startCenter), Math.min(vu.hidingTo, vu.endCenter))
        }
        Item { // start cap
            visible: vu.startDiameter > 0 && vu.hidingFrom < vu.startDiameter && vu.hidingTo > 0
            clip: true
            x: vu.pieceX(0, Math.min(vu.hidingTo, vu.startDiameter))
            y: vu.pieceY(0, Math.min(vu.hidingTo, vu.startDiameter))
            width: vu.pieceW(0, Math.min(vu.hidingTo, vu.startDiameter))
            height: vu.pieceH(0, Math.min(vu.hidingTo, vu.startDiameter))
            Rectangle {
                x: vu.relX(0, 0, Math.min(vu.hidingTo, vu.startDiameter), vu.startDiameter)
                y: vu.relY(0, 0, Math.min(vu.hidingTo, vu.startDiameter), vu.startDiameter)
                width: vu.pieceW(0, vu.startDiameter)
                height: vu.pieceH(0, vu.startDiameter)
                radius: vuStartRadius
                color: vuBackColor
            }
        }
        Item { // end cap
            visible: vu.endDiameter > 0 && vu.hidingFrom < vu.axisLen
            clip: true
            x: vu.pieceX(Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen)
            y: vu.pieceY(Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen)
            width: vu.pieceW(Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen)
            height: vu.pieceH(Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen)
            // Drawn 6x: repeated painting decays the antialiased
            // edge's blend with the layer below (the old OpacityMask
            // achieved the same by masking after compositing).
            Rectangle {
                x: vu.relX(vu.axisLen - vu.endDiameter, Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                y: vu.relY(vu.axisLen - vu.endDiameter, Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                width: vu.pieceW(vu.axisLen - vu.endDiameter, vu.axisLen)
                height: vu.pieceH(vu.axisLen - vu.endDiameter, vu.axisLen)
                radius: vuEndRadius
                color: vuBackColor
            }
            Rectangle {
                x: vu.relX(vu.axisLen - vu.endDiameter, Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                y: vu.relY(vu.axisLen - vu.endDiameter, Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                width: vu.pieceW(vu.axisLen - vu.endDiameter, vu.axisLen)
                height: vu.pieceH(vu.axisLen - vu.endDiameter, vu.axisLen)
                radius: vuEndRadius
                color: vuBackColor
            }
            Rectangle {
                x: vu.relX(vu.axisLen - vu.endDiameter, Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                y: vu.relY(vu.axisLen - vu.endDiameter, Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                width: vu.pieceW(vu.axisLen - vu.endDiameter, vu.axisLen)
                height: vu.pieceH(vu.axisLen - vu.endDiameter, vu.axisLen)
                radius: vuEndRadius
                color: vuBackColor
            }
            Rectangle {
                x: vu.relX(vu.axisLen - vu.endDiameter, Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                y: vu.relY(vu.axisLen - vu.endDiameter, Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                width: vu.pieceW(vu.axisLen - vu.endDiameter, vu.axisLen)
                height: vu.pieceH(vu.axisLen - vu.endDiameter, vu.axisLen)
                radius: vuEndRadius
                color: vuBackColor
            }
            Rectangle {
                x: vu.relX(vu.axisLen - vu.endDiameter, Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                y: vu.relY(vu.axisLen - vu.endDiameter, Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                width: vu.pieceW(vu.axisLen - vu.endDiameter, vu.axisLen)
                height: vu.pieceH(vu.axisLen - vu.endDiameter, vu.axisLen)
                radius: vuEndRadius
                color: vuBackColor
            }
            Rectangle {
                x: vu.relX(vu.axisLen - vu.endDiameter, Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                y: vu.relY(vu.axisLen - vu.endDiameter, Math.max(vu.hidingFrom, vu.axisLen - vu.endDiameter), vu.axisLen, vu.endDiameter)
                width: vu.pieceW(vu.axisLen - vu.endDiameter, vu.axisLen)
                height: vu.pieceH(vu.axisLen - vu.endDiameter, vu.axisLen)
                radius: vuEndRadius
                color: vuBackColor
            }
        }

        SacVuIndicator {
            id: overshootStartIndicator
            color: vuOvershootIndicatorColor
            visible: overshootFactor > 1.0

            horizontal: root.horizontal
            mirror: root.mirror
            relPosInVu: root.relOvershootPos
            relIndicatorLen: root.relIndicatorLen
            relIndicatorWidth: root.relIndicatorWidth
        }
    }
}
