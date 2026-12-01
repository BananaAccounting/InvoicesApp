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
import QtQuick.Layouts

import "."

/** What just happened, said for a moment and then gone: the document was saved, copied,
    deleted, the contact was filed. */
Item {
    id: popup

    /** "success" for something that was done, "info" for something that merely changed.
        Two kinds and not four: warnings and errors have a dialog of their own. */
    property string kind: "success"

    /** Over the middle of the foot, where the window is too narrow for a corner. */
    property bool centered: false

    property bool shown: false

    /** Taken off the trailing edge before the margin is measured: a scroll bar belongs to
        the page behind. */
    property real rightInset: 0

    readonly property real edgeMargin: Stylesheet.spacingSection
    readonly property real markSize: 20 * Stylesheet.pixelScaleRatio

    readonly property color markColor: kind === "info" ? Stylesheet.accentColor
                                                       : Stylesheet.positiveColor

    function show(message, messageKind) {
        label.text = message
        kind = messageKind ? messageKind : "success"
        // News goes sooner than a result: the title and the empty fields say it anyway.
        timer.interval = kind === "info" ? 2000 : 2500
        shown = true
        timer.restart()
    }

    function hide() {
        timer.stop()
        shown = false
    }

    // As wide as what it says, within the two widths at which it stops being readable.
    implicitWidth: Math.min(360 * Stylesheet.pixelScaleRatio,
                            Math.max(220 * Stylesheet.pixelScaleRatio,
                                     content.implicitWidth + 2 * Stylesheet.spacingSection))
    implicitHeight: content.implicitHeight + 2 * (Stylesheet.spacingBase + Stylesheet.spacingTight)

    /** The room this has to sit in: the widget, less whatever belongs to the page behind. */
    readonly property real availableWidth: parent.width - rightInset

    width: Math.min(implicitWidth, availableWidth - 2 * edgeMargin)
    height: implicitHeight

    x: centered ? (availableWidth - width) / 2 : availableWidth - width - edgeMargin
    y: parent.height - height - edgeMargin

    // Over the form.
    z: 50

    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation { duration: 150 }
    }

    // Announced to a screen reader without taking the focus from whoever is typing.
    Accessible.role: Accessible.StaticText
    Accessible.name: label.text

    // The card everything that opens over this dialog is drawn on.
    StyledPopupBackground {
        anchors.fill: parent
    }

    RowLayout {
        id: content

        anchors.fill: parent
        anchors.leftMargin: Stylesheet.spacingSection
        anchors.rightMargin: Stylesheet.spacingBase
        anchors.topMargin: Stylesheet.spacingBase + Stylesheet.spacingTight
        anchors.bottomMargin: Stylesheet.spacingBase + Stylesheet.spacingTight
        spacing: Stylesheet.spacingBase + 2 * Stylesheet.pixelScaleRatio

        StyledIcon {
            // Which kind of thing this is, in one drawing rather than in a bar of
            // colour the height of the message.
            name: popup.kind === "info" ? "info" : "check"
            size: popup.markSize
            color: popup.markColor
            Layout.alignment: Qt.AlignVCenter
        }

        StyledLabel {
            id: label

            Layout.fillWidth: true
            Layout.minimumWidth: 0
            color: Stylesheet.textColor
            font: Stylesheet.scaledFont(1.0, Font.Medium)
            wrapMode: Text.Wrap
            verticalAlignment: Text.AlignVCenter
        }

        Item {
            // The cross, with room around it: ten points is a target for nobody.
            implicitWidth: Stylesheet.controlHeight
            implicitHeight: Stylesheet.controlHeight
            Layout.alignment: Qt.AlignVCenter

            StyledIcon {
                anchors.centerIn: parent
                // A cross is a plus turned a quarter.
                name: "plus"
                rotation: 45
                size: Stylesheet.iconSizeSmall
                color: closeArea.containsMouse ? Stylesheet.textColor
                                               : Stylesheet.mutedTextColor
            }

            MouseArea {
                id: closeArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: popup.hide()
            }
        }
    }

    Timer {
        id: timer
        onTriggered: popup.shown = false
    }
}
