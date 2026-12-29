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

import "."

/** The card a menu, a drop-down list or a dialog is drawn on. */
Item {
    id: root

    /** Asked for by Menu, which otherwise appears not to open. */
    implicitWidth: 220 * Stylesheet.pixelScaleRatio
    implicitHeight: 40 * Stylesheet.pixelScaleRatio

    property color color: Stylesheet.menuBaseColor
    property color borderColor: Stylesheet.popupBorderColor
    property real radius: Stylesheet.popupRadius

    /** How far the shadow is pushed down and how far it reaches: a dialog carries a
        deeper one than a menu. */
    property real shadowOffset: 4 * Stylesheet.pixelScaleRatio
    property real shadowSize: 12 * Stylesheet.pixelScaleRatio

    property real shadowStrength: 0.12

    /** One ring per point. Fewer and the steps come back as outlines around the card. */
    readonly property int shadowSteps: Math.max(6, Math.round(shadowSize))

    readonly property real shadowStep: shadowSize / shadowSteps

    /* A blur eats into the shape as much as it spreads outside it, so the fade is centred
       on the edge of the card - half the blur in, half out. */
    Rectangle {
        x: root.shadowSize / 2
        y: root.shadowSize / 2 + root.shadowOffset
        width: Math.max(0, root.width - root.shadowSize)
        height: Math.max(0, root.height - root.shadowSize)
        radius: Math.max(0, root.radius - root.shadowSize / 2)
        color: Qt.rgba(Stylesheet.shadowColor.r, Stylesheet.shadowColor.g,
                       Stylesheet.shadowColor.b, root.shadowStrength)
    }

    Repeater {
        model: root.shadowSteps

        Rectangle {
            required property int index

            readonly property real spread: -root.shadowSize / 2 + (index + 1) * root.shadowStep

            x: -spread
            y: -spread + root.shadowOffset
            width: Math.max(0, root.width + 2 * spread)
            height: Math.max(0, root.height + 2 * spread)
            radius: Math.max(0, root.radius + spread)
            color: "transparent"

            // Half a point over its neighbour, so the seam is covered rather than left as a hairline.
            border.width: root.shadowStep + 0.5

            // Rings and not filled rectangles, so the opacities do not pile up where they overlap.
            border.color: Qt.rgba(Stylesheet.shadowColor.r, Stylesheet.shadowColor.g,
                                  Stylesheet.shadowColor.b,
                                  root.shadowStrength
                                  * (1 - (index + 1) / root.shadowSteps))
        }
    }

    Rectangle {
        anchors.fill: parent
        color: root.color
        radius: root.radius
        border.width: 1
        border.color: root.borderColor
    }
}
