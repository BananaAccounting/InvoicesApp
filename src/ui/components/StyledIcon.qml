// Copyright [2021] [Banana.ch SA - Lugano Switzerland]
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import QtQuick
import QtQuick.Shapes

import "."

/** One icon of the dialog, drawn rather than loaded: an image would be a file of its own at
    several sizes and in two colours, and would not follow pixelScaleRatio. */
Item {
    id: root

    /** Which icon: new, copy, delete, print, convert, settings, help, search - and
        person, document and tag, which name a panel of the form rather than a command. */
    property string name: ""

    property color color: Stylesheet.textColor

    /** The side of the square the icon is drawn on - Stylesheet.iconSize, or iconSizeSmall
        for one set inside a line of text. */
    property real size: Stylesheet.iconSize

    /** The weight of a line, from the screen and not from the size of the icon: at size/9
        a thirteen point icon came out a pixel thin beside a sixteen point one. */
    readonly property real stroke: Stylesheet.iconStroke

    implicitWidth: size
    implicitHeight: size

    Loader {
        anchors.fill: parent
        sourceComponent: {
            switch (root.name) {
            case "new": return newIcon
            case "copy": return copyIcon
            case "delete": return deleteIcon
            case "print": return printIcon
            case "convert": return convertIcon
            case "settings": return settingsIcon
            case "help": return helpIcon
            case "search": return searchIcon
            case "person": return personIcon
            case "document": return documentIcon
            case "tag": return tagIcon
            case "more": return moreIcon
            case "text": return textIcon
            case "list": return listIcon
            case "columns": return columnsIcon
            case "lock": return lockIcon
            case "rotate-ccw": return rotateCcwIcon
            case "plus": return plusIcon
            case "check": return checkIcon
            case "pencil": return pencilIcon
            case "info": return infoIcon
            case "warning": return warningIcon
            case "person-plus": return personPlusIcon
            case "book": return bookIcon
            case "arrow-up": return arrowIcon
            case "arrow-down": return arrowIcon
            case "chevron-left": return chevronIcon
            case "chevron-right": return chevronIcon
            case "first": return chevronIcon
            case "last": return chevronIcon
            }
            return null
        }
    }

    Component { // The step to the document before or after this one, or to the end of the table
        id: chevronIcon
        Item {
            /* Drawn rather than written as "‹" and "›": those take the size of the text
               around them and the shape the platform's font gives them. */
            id: chevron

            readonly property bool pointsLeft: root.name === "chevron-left" || root.name === "first"

            /* "first" and "last" are the same chevron with a bar across its point: the step
               that cannot be taken again, because there is nothing beyond it. */
            readonly property bool hasBar: root.name === "first" || root.name === "last"

            /* Laid out on the box this is given and not on root.size: a Control stretches its
               contentItem to the room left by its padding, so an icon drawn to the size it
               asked for lands in the corner of a bigger box.

               Not "top" and "bottom": every Item already has properties of those names - the
               anchor lines - and declaring them again stops the file compiling, which takes
               the whole dialog down with it. */
            readonly property real side: Math.min(width, height)
            readonly property real halfWidth: side * 0.17
            readonly property real halfHeight: side * 0.3

            // The bar takes the far edge, so the chevron steps back from it instead of
            // growing into it: both marks keep the width one chevron alone would have.
            readonly property real shift: hasBar ? side * 0.1 : 0

            readonly property real near: width / 2 +
                (pointsLeft ? halfWidth + shift : -halfWidth - shift)
            readonly property real far: width / 2 +
                (pointsLeft ? -halfWidth + shift : halfWidth - shift)
            readonly property real topY: height / 2 - halfHeight
            readonly property real bottomY: height / 2 + halfHeight

            Shape {
                anchors.fill: parent
                ShapePath {
                    strokeColor: root.color
                    strokeWidth: root.stroke * 1.4
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    startX: chevron.near
                    startY: chevron.topY
                    PathLine { x: chevron.far; y: chevron.height * 0.5 }
                    PathLine { x: chevron.near; y: chevron.bottomY }
                }
            }

            Rectangle { // The wall the chevron stops against
                visible: chevron.hasBar
                width: root.stroke * 1.4
                height: chevron.bottomY - chevron.topY
                x: chevron.pointsLeft ? chevron.width / 2 - chevron.side * 0.3
                                      : chevron.width / 2 + chevron.side * 0.3 - width
                y: chevron.topY
                radius: width / 2
                color: root.color
            }
        }
    }

    Component { // Lines of writing: a paragraph of the document
        id: textIcon
        Item {
            Repeater {
                /* Four lines, the last one short, which is what tells a paragraph from a
                   list at this size: a paragraph ends where the sentence ends. */
                model: 4
                Rectangle {
                    x: 0
                    y: parent.height * (0.12 + index * 0.26)
                    width: parent.width * (index === 3 ? 0.55 : 1)
                    height: root.stroke
                    radius: height / 2
                    color: root.color
                }
            }
        }
    }

    Component { // An exclamation in a ring: read this before answering
        id: warningIcon
        Item {
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }

            Rectangle { // the stroke of it
                x: (parent.width - root.stroke) / 2
                y: parent.height * 0.26
                width: root.stroke
                height: parent.height * 0.32
                radius: width / 2
                color: root.color
            }

            Rectangle { // and the point under it
                x: (parent.width - root.stroke) / 2
                y: parent.height * 0.68
                width: root.stroke
                height: root.stroke
                radius: width / 2
                color: root.color
            }
        }
    }

    Component { // An i in a ring: something worth knowing and nothing to do about it
        id: infoIcon
        Item {
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }

            Rectangle { // the dot of the i
                x: (parent.width - root.stroke) / 2
                y: parent.height * 0.24
                width: root.stroke
                height: root.stroke
                radius: width / 2
                color: root.color
            }

            Rectangle { // and its stem
                x: (parent.width - root.stroke) / 2
                y: parent.height * 0.42
                width: root.stroke
                height: parent.height * 0.32
                radius: width / 2
                color: root.color
            }
        }
    }

    Component { // A pencil: the thing that is shown can be written in instead
        id: pencilIcon
        Item {
            Shape {
                anchors.fill: parent
                ShapePath {
                    /* One outline, point at the bottom left and cap at the top right: at
                       this size a pencil drawn as a body, a tip and a ferrule separately
                       comes out as three grey smudges. */
                    strokeColor: "transparent"
                    fillColor: root.color
                    startX: root.size * 0.12
                    startY: root.size * 0.88
                    PathLine { x: root.size * 0.22; y: root.size * 0.60 }
                    PathLine { x: root.size * 0.60; y: root.size * 0.22 }
                    PathLine { x: root.size * 0.78; y: root.size * 0.40 }
                    PathLine { x: root.size * 0.40; y: root.size * 0.78 }
                    PathLine { x: root.size * 0.12; y: root.size * 0.88 }
                }
            }
        }
    }

    Component { // The texts kept to hand: a book, closed, seen from the front
        id: bookIcon
        Item {
            Rectangle { // the cover
                x: parent.width * 0.16
                y: parent.height * 0.14
                width: parent.width * 0.68
                height: parent.height * 0.72
                radius: root.stroke * 1.5
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }

            Rectangle { // the spine, set in from the edge so it reads as a book and not a page
                x: parent.width * 0.34 - root.stroke / 2
                y: parent.height * 0.14
                width: root.stroke
                height: parent.height * 0.72
                color: root.color
            }

            // Two marks for the writing on it. At this size a third one closes up into
            // a block of grey.
            Rectangle {
                x: parent.width * 0.46
                y: parent.height * 0.36 - root.stroke / 2
                width: parent.width * 0.26
                height: root.stroke
                radius: height / 2
                color: root.color
            }

            Rectangle {
                x: parent.width * 0.46
                y: parent.height * 0.54 - root.stroke / 2
                width: parent.width * 0.18
                height: root.stroke
                radius: height / 2
                color: root.color
            }
        }
    }

    Component { // Somebody, and one more of them: an address filed as a new contact
        id: personPlusIcon
        Item {
            Item {
                // The person of personIcon, drawn smaller and to one side to leave the
                // corner free - see there for the shoulders and why they are clipped.
                width: parent.width * 0.74
                height: parent.height * 0.74

                Rectangle {
                    x: parent.width * 0.28
                    y: parent.height * 0.06
                    width: parent.width * 0.44
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: root.stroke
                    border.color: root.color
                }

                Item {
                    x: parent.width * 0.1
                    y: parent.height * 0.6
                    width: parent.width * 0.8
                    height: parent.height * 0.4
                    clip: true

                    Rectangle {
                        width: parent.width
                        height: parent.width
                        radius: width / 2
                        color: "transparent"
                        border.width: root.stroke
                        border.color: root.color
                    }
                }
            }

            Rectangle { // the cross, across
                x: parent.width * 0.6
                y: parent.height * 0.78 - root.stroke / 2
                width: parent.width * 0.34
                height: root.stroke
                radius: height / 2
                color: root.color
            }

            Rectangle { // and down
                x: parent.width * 0.77 - root.stroke / 2
                y: parent.height * 0.61
                width: root.stroke
                height: parent.height * 0.34
                radius: width / 2
                color: root.color
            }
        }
    }

    Component { // A tick: this is the one already chosen
        id: checkIcon
        Item {
            Shape {
                anchors.fill: parent
                ShapePath {
                    strokeColor: root.color
                    strokeWidth: root.stroke
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    startX: root.size * 0.18
                    startY: root.size * 0.52
                    PathLine { x: root.size * 0.42; y: root.size * 0.76 }
                    PathLine { x: root.size * 0.84; y: root.size * 0.26 }
                }
            }
        }
    }

    Component { // A cross: one more of something
        id: plusIcon
        Item {
            Rectangle {
                x: parent.width * 0.1
                y: (parent.height - root.stroke) / 2
                width: parent.width * 0.8
                height: root.stroke
                radius: height / 2
                color: root.color
            }
            Rectangle {
                x: (parent.width - root.stroke) / 2
                y: parent.height * 0.1
                width: root.stroke
                height: parent.height * 0.8
                radius: width / 2
                color: root.color
            }
        }
    }

    Component { // A stem with a head: this row moves that way
        id: arrowIcon
        Item {
            // Turned over rather than drawn twice: the two arrows are the same arrow.
            rotation: root.name === "arrow-down" ? 180 : 0

            Rectangle { // the stem
                x: (parent.width - root.stroke) / 2
                y: parent.height * 0.18
                width: root.stroke
                height: parent.height * 0.64
                radius: width / 2
                color: root.color
            }

            Shape {
                anchors.fill: parent
                ShapePath {
                    strokeColor: "transparent"
                    fillColor: root.color
                    startX: root.size * 0.24
                    startY: root.size * 0.46
                    PathLine { x: root.size * 0.5; y: root.size * 0.16 }
                    PathLine { x: root.size * 0.76; y: root.size * 0.46 }
                    PathLine { x: root.size * 0.24; y: root.size * 0.46 }
                }
            }
        }
    }

    Component { // Rows with a mark in front of each: the lines being charged
        id: listIcon
        Item {
            Repeater {
                /* Full width rows with a dot in front: that is what tells a list from a
                   paragraph at this size - see textIcon, which it must not be taken for. */
                model: 3
                Item {
                    anchors.fill: parent

                    Rectangle { // the mark
                        width: root.stroke * 1.8
                        height: width
                        radius: width / 2
                        x: 0
                        y: parent.height * (0.18 + index * 0.32) - height / 2 + root.stroke / 2
                        color: root.color
                    }

                    Rectangle { // the row
                        x: root.stroke * 3.4
                        y: parent.height * (0.18 + index * 0.32)
                        width: parent.width - x
                        height: root.stroke
                        radius: height / 2
                        color: root.color
                    }
                }
            }
        }
    }

    Component { // A padlock: a line that is set and cannot be changed
        id: lockIcon
        Item {
            Rectangle { // the body
                x: parent.width * 0.18
                y: parent.height * 0.45
                width: parent.width * 0.64
                height: parent.height * 0.42
                radius: root.stroke
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }

            Rectangle { // the shackle, drawn as a ring with its lower half covered
                x: parent.width * 0.3
                y: parent.height * 0.16
                width: parent.width * 0.4
                height: parent.height * 0.44
                radius: width / 2
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }

            Rectangle {
                // What hides the lower half of that ring: the body is drawn over it, and a
                // ring showing through the box reads as a keyhole in the wrong place.
                x: parent.width * 0.18
                y: parent.height * 0.45
                width: parent.width * 0.64
                height: parent.height * 0.42
                radius: root.stroke
                color: Stylesheet.baseColor
            }

            Rectangle { // the body again, over the covering piece
                x: parent.width * 0.18
                y: parent.height * 0.45
                width: parent.width * 0.64
                height: parent.height * 0.42
                radius: root.stroke
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }
        }
    }

    Component { // An arrow turning back on itself: what was set, set again
        id: rotateCcwIcon
        Item {
            Shape {
                anchors.fill: parent

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: root.color
                    strokeWidth: root.stroke
                    capStyle: ShapePath.RoundCap

                    /* Three quarters of a circle, open at the bottom left, where the arrow
                       comes back round to its head: a full ring would be a letter O.
                       Degrees, measured from three o'clock and going clockwise. */
                    PathAngleArc {
                        centerX: root.size / 2
                        centerY: root.size / 2
                        radiusX: root.size * 0.32
                        radiusY: root.size * 0.32
                        startAngle: 180
                        sweepAngle: 270
                    }
                }

                ShapePath {
                    /* The head, at the end the arc starts from and pointing the way it goes -
                       upward at nine o'clock. Filled and not two strokes: at thirteen points
                       an outlined head came out as a hook hanging off the ring. */
                    fillColor: root.color
                    strokeColor: "transparent"
                    strokeWidth: 0

                    /* Sitting across the end of the arc at nine o'clock, as wide as it is
                       long: smaller than this and it was read as a thickening of the line
                       rather than as a head. */
                    startX: root.size * 0.18
                    startY: root.size * 0.5 - root.size * 0.18
                    PathLine { x: root.size * 0.18 - root.size * 0.11
                               y: root.size * 0.5 + root.size * 0.04 }
                    PathLine { x: root.size * 0.18 + root.size * 0.11
                               y: root.size * 0.5 + root.size * 0.04 }
                    PathLine { x: root.size * 0.18
                               y: root.size * 0.5 - root.size * 0.18 }
                }
            }
        }
    }

    Component { // Three upright panels: the columns of a table, seen from above
        id: columnsIcon
        Item {
            Repeater {
                /* Outlines and not filled bars: filled, three black blocks at this size read
                   as a bar chart. The middle one is the widest, as the column of text is in
                   the table this stands for. */
                model: 3
                Rectangle {
                    readonly property real unit: parent.width / 7

                    x: index === 0 ? 0 : index === 1 ? unit * 2.5 : unit * 5.75
                    width: index === 1 ? unit * 2.75 : unit * 1.25
                    y: 0
                    height: parent.height
                    radius: root.stroke / 2
                    color: "transparent"
                    border.width: root.stroke
                    border.color: root.color
                }
            }
        }
    }

    Component { // Three dots in a column: what did not fit in the bar
        id: moreIcon
        Item {
            Repeater {
                model: 3
                Rectangle {
                    // Rounder and a shade larger than a line of the other icons, or at this
                    // size three dots come out as three specks of dust.
                    width: Math.max(2, Math.round(root.size / 7))
                    height: width
                    radius: width / 2
                    color: root.color
                    x: (parent.width - width) / 2
                    y: parent.height * (0.5 + (index - 1) * 0.3) - height / 2
                }
            }
        }
    }

    Component { // A head and shoulders: who the document is addressed to
        id: personIcon
        Item {
            Rectangle {
                x: parent.width * 0.28
                y: parent.height * 0.06
                width: parent.width * 0.44
                height: width
                radius: width / 2
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }

            Item {
                /* The shoulders: the top half of a circle, cut by the item holding it.
                   clip on the circle itself does nothing - an item clips what is inside it,
                   not the frame it draws around itself - and the head sat on a hoop. */
                x: parent.width * 0.1
                y: parent.height * 0.6
                width: parent.width * 0.8
                height: parent.height * 0.4
                clip: true

                Rectangle {
                    width: parent.width
                    height: parent.width
                    radius: width / 2
                    color: "transparent"
                    border.width: root.stroke
                    border.color: root.color
                }
            }
        }
    }

    Component { // A sheet with its corner turned: the document itself
        id: documentIcon
        Item {
            Rectangle {
                x: parent.width * 0.16
                y: parent.height * 0.04
                width: parent.width * 0.68
                height: parent.height * 0.92
                radius: root.stroke
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }

            Repeater {
                // Three lines of writing on the sheet, which is what tells it from a plain
                // rectangle at this size.
                model: 3
                Rectangle {
                    x: parent.width * 0.3
                    y: parent.height * (0.3 + index * 0.2)
                    width: parent.width * (index === 2 ? 0.25 : 0.4)
                    height: root.stroke
                    color: root.color
                }
            }
        }
    }

    Component { // A label on a string: what the document is about
        id: tagIcon
        Item {
            Shape {
                anchors.fill: parent
                ShapePath {
                    strokeColor: root.color
                    strokeWidth: root.stroke
                    fillColor: "transparent"
                    joinStyle: ShapePath.RoundJoin
                    startX: root.size * 0.52
                    startY: root.size * 0.08
                    PathLine { x: root.size * 0.92; y: root.size * 0.48 }
                    PathLine { x: root.size * 0.48; y: root.size * 0.92 }
                    PathLine { x: root.size * 0.08; y: root.size * 0.52 }
                    PathLine { x: root.size * 0.08; y: root.size * 0.08 }
                    PathLine { x: root.size * 0.52; y: root.size * 0.08 }
                }
            }

            Rectangle { // The eyelet
                x: parent.width * 0.22
                y: parent.height * 0.22
                width: Math.max(2, parent.width * 0.14)
                height: width
                radius: width / 2
                color: root.color
            }
        }
    }

    Component { // A lens and its handle
        id: searchIcon
        Item {
            Rectangle {
                x: parent.width * 0.04
                y: parent.height * 0.04
                width: parent.width * 0.62
                height: width
                radius: width / 2
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }

            Shape {
                anchors.fill: parent
                ShapePath {
                    strokeColor: root.color
                    strokeWidth: root.stroke * 1.2
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    startX: root.size * 0.6
                    startY: root.size * 0.6
                    PathLine { x: root.size * 0.93; y: root.size * 0.93 }
                }
            }
        }
    }

    Component { // A question mark in a ring
        id: helpIcon
        Item {
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }
            Text {
                anchors.centerIn: parent
                text: "?"
                color: root.color
                font: Stylesheet.scaledFont(0.95, Font.DemiBold)
            }
        }
    }

    Component { // A plus: something that was not there before
        id: newIcon
        Item {
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.8
                height: root.stroke
                radius: height / 2
                color: root.color
            }
            Rectangle {
                anchors.centerIn: parent
                width: root.stroke
                height: parent.height * 0.8
                radius: width / 2
                color: root.color
            }
        }
    }

    Component { // Two sheets, the one behind showing at its corner
        id: copyIcon
        Item {
            Shape {
                anchors.fill: parent
                // The sheet behind, drawn as the two edges of it that are not covered:
                // a closed outline would cross the sheet in front and come out muddy.
                ShapePath {
                    strokeColor: root.color
                    strokeWidth: root.stroke
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    startX: root.size * 0.06
                    startY: root.size * 0.68
                    PathLine { x: root.size * 0.06; y: root.size * 0.06 }
                    PathLine { x: root.size * 0.68; y: root.size * 0.06 }
                }
            }

            Rectangle { // The sheet in front
                x: parent.width * 0.3
                y: parent.height * 0.3
                width: parent.width * 0.64
                height: parent.height * 0.64
                radius: root.stroke
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }
        }
    }

    Component { // A bin: lid, handle, body
        id: deleteIcon
        Item {
            Rectangle { // handle
                x: parent.width * 0.36
                y: parent.height * 0.08
                width: parent.width * 0.28
                height: root.stroke
                color: root.color
            }
            Rectangle { // lid
                x: parent.width * 0.1
                y: parent.height * 0.22
                width: parent.width * 0.8
                height: root.stroke
                radius: height / 2
                color: root.color
            }
            Rectangle { // body
                x: parent.width * 0.2
                y: parent.height * 0.32
                width: parent.width * 0.6
                height: parent.height * 0.6
                radius: root.stroke
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }
        }
    }

    Component { // A printer: the sheet going in, the machine, the sheet coming out
        id: printIcon
        Item {
            Rectangle { // the sheet above
                x: parent.width * 0.26
                y: parent.height * 0.06
                width: parent.width * 0.48
                height: parent.height * 0.22
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }
            Rectangle { // the machine
                x: parent.width * 0.08
                y: parent.height * 0.32
                width: parent.width * 0.84
                height: parent.height * 0.34
                radius: root.stroke
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }
            Rectangle { // the sheet coming out
                // Starts where the machine ends rather than over it: an opaque fill to
                // cover what is behind would be the colour of the page, which is not the
                // colour of the bar the icon sits on.
                x: parent.width * 0.26
                y: parent.height * 0.66
                width: parent.width * 0.48
                height: parent.height * 0.28
                color: "transparent"
                border.width: root.stroke
                border.color: root.color
            }
        }
    }

    Component { // An arrow to the right: this document becomes another one
        id: convertIcon
        Item {
            Rectangle {
                x: parent.width * 0.06
                y: (parent.height - root.stroke) / 2
                width: parent.width * 0.58
                height: root.stroke
                radius: height / 2
                color: root.color
            }

            Shape {
                anchors.fill: parent
                ShapePath {
                    strokeColor: "transparent"
                    fillColor: root.color
                    startX: root.size * 0.52
                    startY: root.size * 0.22
                    PathLine { x: root.size * 0.94; y: root.size * 0.5 }
                    PathLine { x: root.size * 0.52; y: root.size * 0.78 }
                    PathLine { x: root.size * 0.52; y: root.size * 0.22 }
                }
            }
        }
    }

    Component { // Sliders: the settings of the extension
        id: settingsIcon
        Item {
            Repeater {
                model: [0.22, 0.5, 0.78]        // the three rows
                delegate: Item {
                    anchors.fill: parent

                    readonly property real rowY: modelData
                    // The knob of each row sits at a different place along it, or the three
                    // read as a list rather than as something to set.
                    readonly property real knobX: index === 1 ? 0.3 : (index === 0 ? 0.64 : 0.46)

                    Rectangle {
                        x: parent.width * 0.08
                        y: parent.height * parent.rowY - root.stroke / 2
                        width: parent.width * 0.84
                        height: root.stroke
                        radius: height / 2
                        color: root.color
                    }

                    Rectangle {
                        width: root.stroke * 2.6
                        height: width
                        radius: width / 2
                        x: parent.width * parent.knobX - width / 2
                        y: parent.height * parent.rowY - height / 2
                        color: root.color
                    }
                }
            }
        }
    }
}
