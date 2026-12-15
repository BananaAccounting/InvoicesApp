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

   /** One line of a list inside a menu: a smaller mark, round rather than square and drawn
       rather than loaded, so that it can be shown set-and-out-of-reach as well as on and
       off, and the whole line - word included - is the control. */
   property bool menuIndicator: false

   /** Set and out of reach: ticked because it cannot be otherwise, not because the user
       chose it. Marked by the mark alone, which goes grey, while the word stays as legible
       as the others - greying both would read as a line that is merely switched off. */
   readonly property bool shownAsFixed: menuIndicator && !enabled

   /** The side of the box inside a menu. Smaller than the one of a form: a list of ten is
       read down, and a column of full sized boxes down a menu reads as ten commands. */
   readonly property real menuIndicatorSize: 17 * Stylesheet.pixelScaleRatio

   topPadding: menuIndicator ? Stylesheet.spacingTight / 2 : undefined
   bottomPadding: menuIndicator ? Stylesheet.spacingTight / 2 : undefined

   /* A line of a list is as tall as a line of a menu, whatever the box inside it measures:
      ten of them are read down one after the other, and lines of different heights come out
      as a list that has been typeset twice. */
   implicitHeight: menuIndicator ? Math.max(Stylesheet.popupItemHeight,
                                            contentItem.implicitHeight + topPadding + bottomPadding)
                                 : Math.max(implicitBackgroundHeight + topInset + bottomInset,
                                            implicitContentHeight + topPadding + bottomPadding,
                                            implicitIndicatorHeight + topPadding + bottomPadding)

   background: Rectangle {
      /* The line under the pointer, so that it is clear the whole of it can be clicked and
         not only the box. Nothing at all outside a menu: a checkbox of a form sits on the
         page and has no line of its own. */
      visible: control.menuIndicator
      radius: Stylesheet.cornerRadiusSmall
      color: control.hovered && control.enabled ? Stylesheet.popupHoverColor : "transparent"
   }

   indicator: Rectangle {
      implicitWidth: control.menuIndicator ? control.menuIndicatorSize
                                           : 22 * Stylesheet.pixelScaleRatio
      implicitHeight: implicitWidth
      /* Round in a menu, square on a form: a list of columns is a set of things that are
         either in or out, and the round mark says that more plainly than a box does. */
      radius: control.menuIndicator ? width / 2 : Stylesheet.cornerRadiusSmall
      x: control.leftPadding
      y: parent.height / 2 - height / 2

      color: {
         if (!control.menuIndicator)
            return "transparent"
         if (!control.checked)
            return Stylesheet.baseColor
         /* Set and out of reach: a filled box all the same, since the column is there - only
            in the grey of something that cannot be changed rather than in the accent. */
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
         // The box of a form: the image draws its own accent-coloured border and check mark.
         anchors.fill: parent
         source: "check-mark.png"
         visible: control.checked && !control.menuIndicator
      }

      StyledIcon {
         // The tick, cut out of the box rather than laid on it.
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
      /* A fixed line keeps the colour of the others - see shownAsFixed. Anything else that
         cannot be used goes grey, as a control that is off does everywhere else. */
      color: control.enabled || control.shownAsFixed ? Stylesheet.textColor
                                                     : Stylesheet.disabledColor
   }
}
