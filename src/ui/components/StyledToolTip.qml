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

/** The name of a command, shown under its icon while the pointer rests on it. */
Item {
    id: root

    /** The control the open tooltip belongs to, or the one it is waiting to open for. */
    property Item currentTarget: null

    // Long enough that none appears while the pointer merely crosses the bar.
    readonly property int firstDelay: 500
    readonly property int nextDelay: 100

    /** True while one is open and for a moment after. */
    property bool warm: false

    /** What the one waiting to open will say: written into the bubble only when it
        opens, or the text would change under a bubble still on screen. */
    property string pendingText: ""

    readonly property int arrowHalfWidth: 5 * Stylesheet.pixelScaleRatio
    readonly property int arrowHeight: 5 * Stylesheet.pixelScaleRatio

    /** Between the foot of the icon and the top of the arrow. */
    readonly property int gap: 7 * Stylesheet.pixelScaleRatio

    /** How close the bubble may come to the edge of the window before the arrow
        starts sliding along it instead. */
    readonly property int edgeMargin: Stylesheet.defaultMargin

    /** Called by a control whenever its hovered state changes, in and out. One entry
        point, because the two arrive in either order. */
    function request(control, text) {
        if (control && text && control.hovered && control.enabled && control.visible) {
            if (currentTarget === control)
                return
            bubble.opacity = 0
            currentTarget = control
            pendingText = text
            openTimer.interval = root.warm ? root.nextDelay : root.firstDelay
            openTimer.restart()
            return
        }

        if (currentTarget === control)
            close()
    }

    /** The command has been given: its name is of no further use. */
    function dismiss() {
        close()
    }

    function close() {
        openTimer.stop()
        currentTarget = null
        bubble.opacity = 0
        if (root.warm)
            coolDown.restart()
    }

    function place() {
        if (!currentTarget)
            return

        let origin = currentTarget.mapToItem(root, 0, 0)
        let centre = origin.x + currentTarget.width / 2

        let x = Math.round(centre - bubble.width / 2)
        x = Math.max(root.edgeMargin,
                     Math.min(x, root.width - bubble.width - root.edgeMargin))
        bubble.x = x
        bubble.y = Math.round(origin.y + currentTarget.height + root.gap + root.arrowHeight)

        // The arrow stays over the icon even when the bubble has been pushed in from the edge.
        let pointer = centre - x
        arrow.centre = Math.max(bubble.radius + root.arrowHalfWidth,
                                Math.min(pointer,
                                         bubble.width - bubble.radius - root.arrowHalfWidth))
    }

    Timer {
        id: openTimer
        onTriggered: {
            if (!root.currentTarget)
                return
            label.text = root.pendingText
            root.place()
            bubble.opacity = 1
            root.warm = true
            coolDown.stop()
        }
    }

    Timer {
        // Keeps the bar "warm" for a moment after the last one closed.
        id: coolDown
        interval: 400
        onTriggered: root.warm = false
    }

    Shape {
        id: arrow

        /** Where the point of the arrow sits, measured from the left edge of the bubble. */
        property real centre: 0

        width: 2 * root.arrowHalfWidth
        height: root.arrowHeight
        x: bubble.x + centre - root.arrowHalfWidth
        // One point into the bubble, or antialiasing leaves a hairline between the two.
        y: bubble.y - root.arrowHeight + 1
        opacity: bubble.opacity
        visible: bubble.visible

        ShapePath {
            strokeColor: "transparent"
            fillColor: bubble.color
            startX: 0
            startY: root.arrowHeight
            PathLine { x: root.arrowHalfWidth; y: 0 }
            PathLine { x: 2 * root.arrowHalfWidth; y: root.arrowHeight }
            PathLine { x: 0; y: root.arrowHeight }
        }
    }

    Rectangle {
        id: bubble

        // Dark in both themes: a tooltip is held over the page rather than part of it.
        color: "#292929"
        radius: 5 * Stylesheet.pixelScaleRatio

        width: label.implicitWidth + 2 * 10 * Stylesheet.pixelScaleRatio
        height: label.implicitHeight + 2 * 6 * Stylesheet.pixelScaleRatio

        opacity: 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation { duration: 100 }
        }

        Text {
            id: label
            anchors.centerIn: parent
            color: "#FFFFFF"
            font: Stylesheet.toolTipFont
        }
    }
}
