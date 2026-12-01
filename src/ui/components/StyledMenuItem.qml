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

/** One command of a menu: an icon, its name, and the keystroke on the far side where there is
    one. */
MenuItem {
    id: entry

    /** A small drawing in front of the name - see StyledIcon. The room for it is kept even
        when empty, or the entries of one menu would start at two different places. */
    property string iconName: ""

    /** The keystroke that gives the same command. Only ever set where the keystroke really
        is connected. */
    property string shortcutText: ""

    /** A command that destroys something: Remove, Delete. Red, with a separator above it
        in the menus that use it, so the colour is never the only thing saying so. */
    property bool destructive: false

    readonly property color contentColor: !entry.enabled ? Stylesheet.disabledColor :
                                              entry.destructive ? Stylesheet.destructiveColor
                                                                : Stylesheet.textColor

    // An invisible entry still reserves its row: it gives up its height as well.
    height: visible ? implicitHeight : 0

    leftPadding: Stylesheet.popupItemPadding
    rightPadding: Stylesheet.popupItemPadding

    palette.text: entry.contentColor
    palette.windowText: entry.contentColor

    contentItem: RowLayout {
        spacing: Stylesheet.spacingBase

        StyledIcon {
            name: entry.iconName
            size: Stylesheet.iconSizeSmall
            color: entry.contentColor
            opacity: entry.iconName.length > 0 ? 1 : 0
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: entry.text
            font: entry.font
            color: entry.contentColor
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.minimumWidth: 0
        }

        Text {
            visible: entry.shortcutText.length > 0
            text: entry.shortcutText
            font: Stylesheet.labelFont
            // Secondary whatever the entry is: in red it would read as part of a
            // destructive command.
            color: Stylesheet.mutedTextColor
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
    }

    background: Rectangle {
        implicitWidth: 200 * Stylesheet.pixelScaleRatio
        implicitHeight: Stylesheet.popupItemHeight

        /* Grey under the pointer and not the solid accent: an entry painted blue reads as
           a choice already made, when the pointer is only passing over it. */
        color: entry.down || entry.highlighted ?
                   (entry.destructive ? Stylesheet.destructiveHoverColor
                                      : Stylesheet.popupHoverColor)
                 : "transparent"
        radius: Stylesheet.cornerRadiusSmall
    }
}
