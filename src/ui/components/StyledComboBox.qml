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

ComboBox {
    id: control

    // The height of a field, like every other field of the form: it was two points short,
    // which is not seen as two points but as a row of controls that do not line up.
    implicitHeight: Stylesheet.fieldHeight
    indicator.width: 20 * Stylesheet.pixelScaleRatio
    indicator.height: 20 * Stylesheet.pixelScaleRatio

    hoverEnabled: true

    // Popup minimun widht (popup can be larger than the control
    property int popupMinWidth: 0

    // Popup alignment, to the left or right to the control
    property int popupAlign: Qt.AlignLeft

    // The current cell of the items table, marked like a focused control - see
    // StyledTextField, which carries the same property for the same reason.
    property bool selected: false

    background: Rectangle {
        color: Stylesheet.baseColor
        // The border (never covered by inner content) carries both the hover and the
        // focus cue: thin accent outline on hover, thicker on focus.
        border.width: control.activeFocus || control.selected ? 2 : 1
        border.color: control.activeFocus || control.selected || control.hovered ?
                          Stylesheet.accentColor : Stylesheet.fieldBorderColor
        radius: Stylesheet.cornerRadiusSmall

        Behavior on border.color {
            ColorAnimation { duration: 120 }
        }
    }

    delegate: ItemDelegate {
        id: itemDelegate
        width: control.width
        text: control.textRole ?
                  (Array.isArray(control.model) ? modelData[control.textRole] : model[control.textRole]) :
                  modelData
        highlighted: control.highlightedIndex === index
        hoverEnabled: true

        /** The entry that is already the value of the field, which is not the same thing as
            the entry the pointer happens to be over. */
        readonly property bool chosen: control.currentIndex === index

        implicitHeight: Stylesheet.popupItemHeight
        leftPadding: Stylesheet.popupItemPadding
        rightPadding: Stylesheet.popupItemPadding

        /* Two states and two colours: grey for where the pointer is, a wash of the accent
           for the value that really is the field's, with a tick beside it. Painted in solid
           accent, an entry merely hovered read as a choice already made. */
        /* Both the pointer and the keyboard: highlightedIndex is not always moved by
           hovering, so without "hovered" there was no way to see what was about to be
           clicked. */
        background: Rectangle {
            color: itemDelegate.chosen ? Stylesheet.popupSelectedColor :
                       (itemDelegate.highlighted || itemDelegate.hovered) ?
                           Stylesheet.popupHoverColor : "transparent"
            radius: Stylesheet.cornerRadiusSmall
        }

        contentItem: RowLayout {
            spacing: Stylesheet.spacingBase

            Text {
                text: itemDelegate.text
                font: itemDelegate.font
                color: itemDelegate.chosen ? Stylesheet.accentColor : Stylesheet.textColor
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.minimumWidth: 0
            }

            StyledIcon {
                // Only beside the value that is already the field's. The room is not kept
                // for the others: a column of empty space in front of every entry of a
                // list of customers is a column of nothing.
                visible: itemDelegate.chosen
                name: "check"
                size: Stylesheet.iconSizeSmall
                color: Stylesheet.accentColor
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    popup: Popup {
        id: popupId

        /* How wide the list may be. popupMinWidth is only a minimum, and a list wider than the
           window hangs off the left edge, where it is simply not shown. */
        property real widthLimit: control.width

        onAboutToShow: {
            let xInWindow = control.mapToItem(null, 0, 0).x
            widthLimit = Math.max(control.width,
                                  xInWindow + control.width - Stylesheet.defaultMargin)
        }

        x: popupAlign === Qt.AlignRight ? (width > control.width ? control.width - width : 0) : 0
        // A little clear of the field rather than touching it: the list is a card lying
        // over the page, and one that begins exactly where the field ends reads as the
        // field having grown instead.
        y: control.height + Stylesheet.spacingTight
        width: !control.model || control.model.count === 0 ? 0 :
                   Math.min(Math.max(control.width, popupMinWidth), popupId.widthLimit)
        padding: Stylesheet.popupPadding
        property var listView: listView

        contentItem: ListView {
            id: listView
            clip: true
            implicitHeight: Math.min(200 * Stylesheet.pixelScaleRatio, contentHeight)
            model: control.popup.visible ? control.delegateModel : null
            ScrollIndicator.vertical: ScrollIndicator { }
        }

        /* The same card a menu is drawn on - see StyledPopupBackground. The blue frame
           stays on the field, where it belongs; the list takes a neutral edge. */
        background: StyledPopupBackground { }
    }

}
