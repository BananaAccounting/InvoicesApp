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

TextArea {
   id: textArea
   selectByMouse: true

   color: Stylesheet.textColor
   selectionColor : Stylesheet.selectionColor
   selectedTextColor: Stylesheet.selectedTextColor
   wrapMode: TextEdit.Wrap

   /* Material keeps a strip free above the box for a floating placeholder, which made this
      begin lower than the fields beside it. These carry no placeholder. */
   topInset: 0

   /* A cell of a table, or a field inside a card - see StyledTextField, where the same
      three properties do the same thing. */
   property bool cellMode: false
   property color cellBackground: "transparent"
   property bool filled: false

   readonly property bool edited: activeFocus || selected
   readonly property bool pointedAt: edited || hovered

   background: Rectangle {
      /* Material works the space above the text out from the height the background asks
         for, so a Rectangle asking for nothing put the text outside the box. The height of
         a control instead; Material's own 56 would make every description that tall. */
      implicitHeight: Qt.platform.os === "android" ? Stylesheet.controlHeight : 0

      color: textArea.cellMode ? (textArea.pointedAt ? Stylesheet.baseColor
                                                     : textArea.cellBackground)
                               : Stylesheet.baseColor
      // "selected" is the current cell of the items table - see StyledTextField.
      // The frame of a field of the form stays - see StyledTextField.
      // A cell of the table carries no frame at rest - see StyledTextField.
      border.color: textArea.edited ? Stylesheet.accentColor :
                        textArea.cellMode ?
                            (textArea.hovered ? Stylesheet.borderColor : "transparent") :
                            (textArea.hovered ? Stylesheet.fieldBorderHoverColor
                                              : Stylesheet.fieldBorderColor)
      border.width: textArea.activeFocus || textArea.selected ? 2 : 1
      // Square at rest so the row runs unbroken - see StyledTextField.
      radius: textArea.cellMode && !textArea.pointedAt ? 0 : Stylesheet.cornerRadiusSmall

      Behavior on border.color {
          ColorAnimation { duration: 120 }
      }
   }


   property bool modified: false
   property bool selected: false
   property var contextMenu: baseContextMenu
   property bool _copyAllOnCopy: false

   signal textEdited()

   onTextChanged: function() {
      if (focus) {
         textArea.textEdited()
         modified = true
      }
   }

   onFocusChanged: function() {
       if (focus)
           modified = false
   }

   Keys.onEscapePressed: function(event) {
       undo()
       modified = false
       focus = false
       event.accepted = true
   }

   MouseArea {
      anchors.fill: parent
      acceptedButtons: textArea.contextMenu ? Qt.RightButton : Qt.NoButton
      cursorShape: textArea.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor

      onPressed: {
         if (mouse.button === Qt.RightButton) {
            mouse.accepted = true
            openMenu(mouse)
         }
      }

      function openMenu(mouse) {
         textArea.persistentSelection = true
         if (!textArea.focus) {
            textArea.forceActiveFocus()
            if (!textArea.readOnly) {
               textArea.selectAll()
            } else {
               _copyAllOnCopy = true
            }
         }
         textArea.contextMenu.x = mouse.x
         textArea.contextMenu.y = mouse.y
         textArea.contextMenu.open()
      }
   }

   Connections {
      target: contextMenu
      function onClosed() {
         textArea.forceActiveFocus()
         textArea.persistentSelection = false
         _copyAllOnCopy = false
      }
   }

   StyledMenu {
      id: baseContextMenu
      focus: false


      StyledMenuItem {
         text: qsTr("Cut")
         enabled: !textArea.readOnly && textArea.selectedText.length > 0
         onClicked: textArea.cut()
      }

      StyledMenuItem {
         text: qsTr("Copy")
         enabled: textArea.readOnly || textArea.selectedText.length > 0
         onClicked: {
            if (_copyAllOnCopy || textArea.selectedText.length === 0) {
               textArea.selectAll()
               textArea.copy()
               textArea.deselect()
            } else {
               textArea.copy()
            }
         }
      }

      StyledMenuItem {
         text: qsTr("Paste")
         enabled: !textArea.readOnly && textArea.canPaste
         onClicked: textArea.paste()
      }
   }
}
