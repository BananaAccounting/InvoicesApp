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

Button {
   id: button
   scale: state === "Pressed" ? 0.98 : 1.0

   /* The main action of a dialog, such as Save: the text colour filled with the page
      colour. Not the banana blue, which here means "this can be clicked". */
   property bool primary: false

   /* A button that is always on screen rather than reached for - the arrows of the
      header. A fill carries weight, and two of them beside the title weighed as much as
      the title. */
   property bool quiet: false

   /** Where to show this button's name while the pointer rests on it, and what to say -
       see StyledToolTip. Only for a button drawn as an icon alone. */
   property var toolTip: null
   property string toolTipText: ""

   onHoveredChanged: if (toolTip && toolTipText) toolTip.request(button, button.toolTipText)
   /* Not onClicked: a handler written here would be replaced by the one every instance
      declares for itself, and the button would stop doing what it is for. */
   onPressedChanged: if (toolTip && pressed) toolTip.dismiss()
   // An arrow that reaches the end of the table goes quiet under the pointer, so the name
   // hanging under it has to go as well.
   onEnabledChanged: if (toolTip && !enabled) toolTip.request(button, button.toolTipText)

   /* The one answer of a confirmation that destroys something: Delete. It is the main
      action of its dialog, so it takes the place of a primary button and replaces its
      colour with the red that means "cannot be taken back". */
   property bool destructive: false

   /** A word in a colour of its own on an otherwise plain button - the restore of the
       settings. Transparent means "not set": no alpha of zero is ever meant. */
   property color textColor: "transparent"
   readonly property bool hasTextColor: textColor.a > 0

   // Disabled buttons always fall back to the plain neutral look, primary or not:
   // a disabled accent-colored button reads as "active but oddly colored", not "off".
   readonly property bool showAsPrimary: primary && enabled
   readonly property bool showAsDestructive: destructive && enabled

   /** Filled and written in the colour of the page, whichever of the two fills it is. */
   readonly property bool showAsFilled: showAsPrimary || showAsDestructive
   readonly property color fillColor: showAsDestructive ? Stylesheet.negativeColor
                                                        : Stylesheet.primaryFillColor

   leftPadding: Stylesheet.defaultMargin
   rightPadding: Stylesheet.defaultMargin

   Behavior on scale {
        NumberAnimation {
            duration: 100
            easing.type: Easing.InOutQuad
        }
    }

   contentItem: Label {
      id: labelId
      text: button.text
      font.bold: button.showAsFilled
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      // Only ever takes effect where a button is deliberately allowed to shrink below its
      // label (Layout.minimumWidth: 0). Everywhere else the button is at least as wide as
      // its text, so there is nothing to elide.
      elide: Text.ElideRight
      color: !button.enabled ? Stylesheet.mutedTextColor :
                 button.hasTextColor ? button.textColor :
                     button.showAsDestructive ? Stylesheet.accentTextColor :
                         button.showAsPrimary ? Stylesheet.primaryTextColor : Stylesheet.textColor
   }

   states: [State {
      name: "Hovering"
         PropertyChanges {
            target: background
            color: button.showAsFilled ? Qt.lighter(button.fillColor, 1.35)
                                       : Stylesheet.hoverColor
         }
      },
   State {
      name: "Pressed"
      PropertyChanges {
         target: background
         color: button.showAsFilled ? Qt.lighter(button.fillColor, 1.6)
                                    : Stylesheet.pressedColor
      }
   }]

   transitions: [
       Transition {
           from: ""; to: "Hovering"
           ColorAnimation {
               duration: 300
               easing.type: Easing.InOutQuad
           }
       },
       Transition {
           from: "*"; to: "Pressed"
           ColorAnimation {
               duration: 40
               easing.type: Easing.InOutQuad
           }
       }
   ]

   background: Rectangle {
      color: button.showAsFilled ? button.fillColor :
                 button.quiet ? Stylesheet.pageColor : Stylesheet.buttonColor
      implicitHeight: Stylesheet.controlHeight
      // implicitWidth: contentItem.Width
      radius: Stylesheet.cornerRadius
      border.width: button.showAsFilled ? 0 : 1
      border.color: button.quiet ? Stylesheet.surfaceBorderColor : Stylesheet.borderColor
   }

   MouseArea {
        enabled: button.enabled
        hoverEnabled: true
        anchors.fill: button
        onEntered: { button.state='Hovering'}
        onExited: { button.state=''}
        onPressed: { button.state='Pressed'}
        onClicked: { button.clicked();}
        onReleased: {
            if (containsMouse)
              button.state="Hovering";
            else
              button.state="";
        }
    }
}
