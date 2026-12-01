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
import QtQuick.Controls
import QtQuick.Layouts

import "."

/** A command of the toolbar: its icon and its name, side by side. The name gives way only when
    the window is too narrow, and falls back to a tooltip - see the toolTip property. */
Button {
    id: button

    /** Which icon to draw - see StyledIcon. */
    property string iconName: ""

    /** False leaves the icon on its own, where there is not enough room for the name. */
    property bool showLabel: true

    /** The window's StyledToolTip, or nothing. Passed in because a component cannot name
        something declared in the window that uses it. */
    property var toolTip: null

    // Only where the name is not already beside the icon: a tooltip that repeats a label
    // one centimetre away from it is noise.
    onHoveredChanged: if (toolTip && !button.showLabel) toolTip.request(button, button.text)
    // Not onClicked: a handler written here would be replaced by the one every instance of
    // this button declares for itself, and the command would stop working.
    onPressedChanged: if (toolTip && pressed) toolTip.dismiss()
    onEnabledChanged: if (toolTip && !enabled) toolTip.request(button, button.text)

    // A command that is off is drawn lighter than secondary text, not the same as it - see
    // Stylesheet.disabledColor.
    readonly property color contentColor: !button.enabled ? Stylesheet.disabledColor
                                                          : Stylesheet.textColor

    leftPadding: Stylesheet.spacingBase
    rightPadding: Stylesheet.spacingBase

    contentItem: RowLayout {
        spacing: Stylesheet.spacingTight + 2 * Stylesheet.pixelScaleRatio

        StyledIcon {
            name: button.iconName
            color: button.contentColor
            Layout.alignment: Qt.AlignVCenter
        }

        Label {
            visible: button.showLabel && button.text.length > 0
            text: button.text
            color: button.contentColor
            font: Stylesheet.labelFont
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
    }

    background: Rectangle {
        implicitHeight: Stylesheet.controlHeight
        radius: Stylesheet.cornerRadius
        color: !button.enabled ? "transparent" :
                   button.pressed ? Stylesheet.pressedColor :
                       button.hovered ? Stylesheet.hoverColor : "transparent"

        Behavior on color {
            ColorAnimation { duration: 90 }
        }
    }
}
