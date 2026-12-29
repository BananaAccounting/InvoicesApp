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

import "."

CheckBox {
   id: control

   /** One line of a list inside a menu: a smaller round mark, drawn rather than loaded
       so it can be shown set-and-out-of-reach, and the whole line is the control. */
   property bool menuIndicator: false

   /** Set and out of reach: ticked because it cannot be otherwise. Only the mark goes
       grey - greying the word too would read as a line merely switched off. */
   readonly property bool shownAsFixed: menuIndicator && !enabled

   /** The side of the box inside a menu, smaller than the one of a form. */
   readonly property real menuIndicatorSize: 17 * Stylesheet.pixelScaleRatio

   topPadding: menuIndicator ? Stylesheet.spacingTight / 2 : undefined
   bottomPadding: menuIndicator ? Stylesheet.spacingTight / 2 : undefined

   // As tall as a line of a menu, whatever the box inside it measures.
   implicitHeight: menuIndicator ? Math.max(Stylesheet.popupItemHeight,
                                            contentItem.implicitHeight + topPadding + bottomPadding)
                                 : Math.max(implicitBackgroundHeight + topInset + bottomInset,
                                            implicitContentHeight + topPadding + bottomPadding,
                                            implicitIndicatorHeight + topPadding + bottomPadding)

   background: Rectangle {
      // Nothing at all outside a menu: a checkbox of a form has no line of its own.
      visible: control.menuIndicator
      radius: Stylesheet.cornerRadiusSmall
      color: control.hovered && control.enabled ? Stylesheet.popupHoverColor : "transparent"
   }

   indicator: Rectangle {
      implicitWidth: control.menuIndicator ? control.menuIndicatorSize
                                           : 22 * Stylesheet.pixelScaleRatio
      implicitHeight: implicitWidth
      // Round in a menu, square on a form.
      radius: control.menuIndicator ? width / 2 : Stylesheet.cornerRadiusSmall
      x: control.leftPadding
      y: parent.height / 2 - height / 2

      color: {
         if (!control.menuIndicator)
            return "transparent"
         if (!control.checked)
            return Stylesheet.baseColor
         // Set and out of reach: filled all the same, in grey rather than in the accent.
         return control.enabled ? Stylesheet.accentColor : Stylesheet.hoverColor
      }

      border.width: 1
      border.color: {
         if (!control.menuIndicator)
            return control.checked ? "transparent" : Stylesheet.borderColorStrong
         if (!control.checked)
            return Stylesheet.borderColorStrong
         return control.enabled ? Stylesheet.accentColor : Stylesheet.hoverColor
      }

      Image {
         anchors.fill: parent
         source: "check-mark.png"
         visible: control.checked && !control.menuIndicator
      }

      StyledIcon {
         anchors.centerIn: parent
         name: "check"
         size: parent.width * 0.72
         color: control.enabled ? Stylesheet.baseColor : Stylesheet.borderColorStrong
         visible: control.checked && control.menuIndicator
      }
   }

   contentItem: StyledLabel {
      text: control.text
      font: control.font
      verticalAlignment: Text.AlignVCenter
      leftPadding: control.indicator.width + control.spacing
      // A fixed line keeps the colour of the others - see shownAsFixed.
      color: control.enabled || control.shownAsFixed ? Stylesheet.textColor
                                                     : Stylesheet.disabledColor
   }
}
