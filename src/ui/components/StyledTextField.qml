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

TextField {
   id: textField
   implicitHeight: Stylesheet.fieldHeight

   selectByMouse: true
   property bool selected: false
   property bool borderless: false
   property bool modified: false

   /** A cell of the items table rather than a field of a form: it carries the colour of
       its row and has no frame of its own at rest. */
   property bool cellMode: false
   property color cellBackground: "transparent"

   /** A field of the form, as opposed to a cell of the table. A marker: the frame of a
       field comes from not being a cell - see the background below. */
   property bool filled: false

   // True while the field is the one the keyboard or the pointer is on. "selected" is the
   // current cell of the items table, which keeps the keyboard on itself and sends what is
   // typed to that cell: marked like a focused field, because that is what it behaves like.
   // Whoever sets it has to clear it when the keyboard goes elsewhere, or a cell is left
   // looking as though it were still being edited.
   readonly property bool edited: activeFocus || selected
   readonly property bool pointedAt: edited || hovered

   color: Stylesheet.textColor
   selectionColor : Stylesheet.selectionColor
   selectedTextColor: Stylesheet.selectedTextColor

   /* Tabular figures: every digit on the same advance, so a column of amounts lines up on
      its decimal point and a figure does not change width while it is typed. */
   font.features: { "tnum": 1 }

   background: Rectangle {
      /* A cell carries the colour of its row whether or not it can be written in:
         "borderless" is about the frame, not about painting nothing at all. */
      color: textField.cellMode ? (textField.pointedAt ? Stylesheet.baseColor
                                                       : textField.cellBackground)
                                : borderless ? "transparent"
                                             : Stylesheet.baseColor

      /* A field of the form carries its frame at rest - that is what says something can be
         typed there - and as faintly as a line can be and still be found, since twenty of them
         made the form heavier than the table beside it. */
      border.color: textField.edited ? Stylesheet.accentColor :
                        borderless ? "transparent" :
                            textField.cellMode ?
                                (textField.hovered ? Stylesheet.borderColor : "transparent") :
                                (textField.hovered ? Stylesheet.fieldBorderHoverColor
                                                   : Stylesheet.fieldBorderColor)
      border.width: textField.activeFocus || textField.selected ? 2 : 1

      /* Square at rest, so the colour of a row runs unbroken from one cell into the next;
         rounded, a tinted row came out as eleven separate lozenges. The corners come back
         when the cell itself is what is being drawn. */
      radius: textField.cellMode && !textField.pointedAt ? 0 : Stylesheet.cornerRadiusSmall

      Behavior on border.color {
          ColorAnimation { duration: 120 }
      }
   }

   /** Context menu of text field */
   property var contextMenu: baseContextMenu

   property bool _copyAllOnCopy: false

   Keys.onReturnPressed: function(event) {
       focus = false
   }

   Keys.onEscapePressed: function(event){
       undo()
       modified = false
       focus = false
       event.accepted = true
   }

   Keys.onReleased: function(event) {
      if (event.key === Qt.Key_Home) {
         cursorPosition = 0
         event.accepted = true
      } else if (event.key === Qt.Key_End) {
         cursorPosition = text.length
         event.accepted = true
      }
   }

   // If the text is widther than the widget we have to position the cursor to 0
   // so that the begin of the text is showed, if not the text is aligned to the right
   autoScroll: focus

   onEditingFinished: function() {
       cursorPosition = 0
       ensureVisible(0)
       modified = true
   }

   onTextEdited: function() {
       /** Questa segnale viene chiamato solamente se nella colonna della quantità vengono
           inseriti almeno 2 caratteri, con un solo carattere il segnale non viene chiamato, non
           sappiamo esattamente perchè, ma di conseguenza il valore inserito non viene salvato
           nel modello dei dati e quindi la quantitâ durante il ricacolo della fattura, risulta
           vuota. */
       //Banana.console.debug("onTextEdited");
       modified = true
   }

   onFocusChanged: function() {
       if (!focus) {
           modified = false
       }
   }

   /* A cell that is worked out rather than typed says so before it is tried: no caret
      where the pointer lands, and an arrow instead of the writing cursor. It can still be
      picked and copied. */
   cursorVisible: !textField.readOnly && textField.activeFocus

   /* Not cursorShape on the MouseArea below: it accepts no buttons unless there is a
      context menu, and an area that accepts nothing is transparent to the mouse. */
   HoverHandler {
      enabled: textField.readOnly
      cursorShape: Qt.ArrowCursor
   }

   MouseArea {
      anchors.fill: parent
      acceptedButtons: textField.contextMenu ? Qt.RightButton : Qt.NoButton

      onPressed: {
         if (mouse.button === Qt.RightButton) {
            mouse.accepted = true
            openMenu(mouse)
         }
      }

      function openMenu(mouse) {
         textField.persistentSelection = true
         if (!textField.focus) {
            textField.forceActiveFocus()
            if (!textField.readOnly) {
               textField.selectAll()
            } else {
               _copyAllOnCopy = true
            }
         }
         textField.contextMenu.x = mouse.x
         textField.contextMenu.y = mouse.y
         textField.contextMenu.open()
      }
   }

   Connections {
      target: contextMenu
      function onClosed()  {
         textField.forceActiveFocus()
         textField.persistentSelection = false
         _copyAllOnCopy = false
      }
   }

   StyledMenu {
      id: baseContextMenu
      focus: false


      StyledMenuItem {
         text: qsTr("Cut")
         enabled: !textField.readOnly && textField.selectedText.length > 0
         onClicked: textField.cut()
      }

      StyledMenuItem {
         text: qsTr("Copy")
         enabled: textField.readOnly || textField.selectedText.length > 0
         onClicked: {
            if (_copyAllOnCopy || textField.selectedText.length === 0) {
               textField.selectAll()
               textField.copy()
               textField.deselect()
            } else {
               textField.copy()
            }
         }
      }

      StyledMenuItem {
         text: qsTr("Paste")
         enabled: !textField.readOnly && textField.canPaste
         onClicked: textField.paste()
      }
   }
}
