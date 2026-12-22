import QtQuick 2.14

// Like SacVuIndicator, but instead of a single pill centered across the VU it
// draws two lines: one starting at each of the two cross edges (top / bottom
// for a horizontal VU). The root item spans the VU and acts as the clipping
// rect.
Item {
    id: root
    property bool horizontal
    property bool mirror
    property real relPosInVu
    property real relIndicatorWidth
    property real relIndicatorLen
    property color color

    anchors.fill: parent
    clip: true

    readonly property real indicatorWith: (horizontal ? parent.width : parent.height) * relIndicatorWidth
    readonly property real indicatorLen: (horizontal ? parent.height : parent.width) * relIndicatorLen
    readonly property real crossLen: horizontal ? parent.height : parent.width

    function xor(a, b) { return a !== b }
    readonly property real positionInVu: xor(horizontal, mirror) ? relPosInVu : 1-relPosInVu
    readonly property real axisPos: (horizontal ? parent.width : parent.height) * positionInVu

    // Each line is a stadium stretched by one indicator width past the VU
    // edge; the cap pointing out of the VU then lies outside the clip rect,
    // leaving a flat end at the edge.
    Rectangle { // horizontal: upper / vertical: left
        x: horizontal ? root.axisPos - root.indicatorWith / 2 : -root.indicatorWith
        y: horizontal ? -root.indicatorWith : root.axisPos - root.indicatorWith / 2
        width: horizontal ? root.indicatorWith : root.indicatorLen + root.indicatorWith
        height: horizontal ? root.indicatorLen + root.indicatorWith : root.indicatorWith
        radius: root.indicatorWith / 2
        color: root.color
    }

    Rectangle { // horizontal: lower / vertical: right
        x: horizontal ? root.axisPos - root.indicatorWith / 2 : root.crossLen - root.indicatorLen
        y: horizontal ? root.crossLen - root.indicatorLen : root.axisPos - root.indicatorWith / 2
        width: horizontal ? root.indicatorWith : root.indicatorLen + root.indicatorWith
        height: horizontal ? root.indicatorLen + root.indicatorWith : root.indicatorWith
        radius: root.indicatorWith / 2
        color: root.color
    }
}