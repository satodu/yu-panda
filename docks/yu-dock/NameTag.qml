import QtQuick
import QtQuick.Shapes
import "lib/shapes.js" as Shapes

// The hovered app's name, beside the plank. It wipes in, reveals as a facet or
// settles, as the style moves. Never takes input.
Item {
    id: tag

    required property var look
    required property string edge
    required property string name

    readonly property bool shown: tag.name !== ""
    // The last name stays while the tag leaves.
    property string held: ""
    onNameChanged: if (tag.name !== "") tag.held = tag.name
    Component.onCompleted: if (tag.name !== "") tag.held = tag.name

    property real reveal: tag.shown ? 1 : 0
    Behavior on reveal {
        NumberAnimation { duration: tag.look.tagMs; easing.type: tag.look.appearCurve }
    }

    width: Math.round(label.width + tag.look.px(20) + (tag.look.chamfered ? tag.look.px(6) : 0))
    height: Math.round(label.implicitHeight + tag.look.px(12))
    visible: tag.reveal > 0

    // chamfer of the tag: smaller than the plank's
    readonly property real cutSize: Math.min(tag.look.px(8), tag.height * 0.4)
    readonly property real corner: Math.min(tag.look.radiusSmall, tag.height / 2)

    Item {
        id: frame
        // "cut": a straight edge uncovers the tag
        readonly property bool wiping: tag.look.cut && tag.reveal < 1
        clip: frame.wiping
        width: frame.wiping ? (tag.width + tag.look.shadow) * tag.reveal : tag.width
        height: tag.height + (frame.wiping ? 2 * tag.look.shadow : 0)
        y: frame.wiping ? -tag.look.shadow : 0

        Item {
            id: face
            y: frame.wiping ? tag.look.shadow : 0
            width: tag.width
            height: tag.height
            // "settle": drifts out from the plank while it fades in
            readonly property real drift: tag.look.settle ? (1 - tag.reveal) * tag.look.px(14) : 0
            opacity: tag.look.settle ? tag.reveal : 1
            transform: Translate {
                x: tag.edge === "left" ? -face.drift : tag.edge === "right" ? face.drift : 0
                y: tag.edge === "top" ? -face.drift : tag.edge === "bottom" ? face.drift : 0
            }

            Rectangle {
                visible: !tag.look.chamfered && tag.look.shadow > 0
                x: tag.look.shadowX
                y: tag.look.shadowY
                width: parent.width
                height: parent.height
                radius: tag.corner
                color: tag.look.shadowColor
            }
            Rectangle {
                visible: !tag.look.chamfered
                anchors.fill: parent
                radius: tag.corner
                color: tag.look.surface
            }

            Shape {
                visible: tag.look.chamfered
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: Qt.tint(tag.look.surface, tag.look.alpha(tag.look.accent, 0.08))
                    strokeColor: "transparent"
                    PathSvg {
                        path: {
                            if (!tag.look.chamfered)
                                return "M 0 0";
                            const all = Shapes.chamfer(tag.width, tag.height, tag.cutSize, tag.look.diagonal);
                            return Shapes.path(tag.reveal >= 1 ? all : Shapes.wiped(all, true,
                                tag.width, tag.height, tag.reveal * (tag.width + tag.height)));
                        }
                    }
                }
                // the light bar rides the facet front
                ShapePath {
                    fillColor: tag.look.alpha(tag.look.accent, 0.30)
                    strokeColor: "transparent"
                    PathSvg {
                        path: {
                            if (!tag.look.facet || tag.reveal <= 0 || tag.reveal >= 1)
                                return "M 0 0";
                            const head = tag.reveal * (tag.width + tag.height);
                            return Shapes.path(Shapes.band(Shapes.chamfer(tag.width, tag.height, tag.cutSize,
                                tag.look.diagonal), true, tag.width, tag.height, head - tag.look.px(12), head));
                        }
                    }
                }
            }

            // a 2 px filet along the bottom, between the cut and the corner
            Rectangle {
                visible: tag.look.chamfered
                x: tag.cutSize
                y: face.height - height
                width: (face.width - tag.cutSize) * tag.reveal
                height: 2
                color: tag.look.accent
            }

            // a single targeting mark on the square top-left corner
            Item {
                visible: tag.look.has("brackets")
                x: tag.look.px(3)
                y: tag.look.px(3)
                opacity: tag.reveal
                Rectangle { width: tag.look.px(6); height: 1; color: tag.look.accent }
                Rectangle { width: 1; height: tag.look.px(6); color: tag.look.accent }
            }

            Text {
                id: label
                anchors.centerIn: parent
                width: Math.min(implicitWidth, 180)
                elide: Text.ElideRight
                text: tag.look.label(tag.held)
                color: tag.look.text
                opacity: tag.look.facet ? tag.reveal : 1
                font.family: tag.look.family
                font.pixelSize: Math.max(10, Math.min(13, tag.look.px(11)))
                font.weight: tag.look.fontWeight
                font.letterSpacing: tag.look.letterSpacing
            }
        }
    }
}
