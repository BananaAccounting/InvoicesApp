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

/** The StyledKeyDescrComboBox use a model with the members 'key', 'value' and 'search'. It lets
    filter the items in the list by the description or search members. */
StyledComboBox {
    id: control

    // The property modified is true if the user modified the text or the selection
    property bool modified: false

    // Index the current key
    property int currentKeyIndex: -1

    // Index of current highlighted item
    property int currentHighlightIndex: -1

    // Text set when the user press esc
    property string undoKey: ""

    // If true the display text include the key
    property bool displayTextIncludesKey: false

    // If true the display text include the key
    property bool displayTextIncludesDescr: true

    // If true the ComboBox filter the model items
    property bool filterEnabled: false

    // If true the item text in the list includes the key
    property bool listItemTextIncludesKey: true

    /** If true the control output some debug info */
    property bool debugOut: false

    /* A cell of a table, or a field inside a card - see StyledTextField, where the same
       three properties do the same thing. */
    property bool cellMode: false
    property color cellBackground: "transparent"
    property bool filled: false

    /** What a cell shows while it holds nothing, through to the field inside: the name of
        its column on the trailing "*" row, so a row that is not a row yet still says what
        goes where now that the cells carry no frames. */
    property alias placeholderText: textField.placeholderText

    readonly property bool edited: activeFocus || selected
    readonly property bool pointedAt: edited || hovered

    /** This signal is emitted when the user selected or set a new key */
    signal currentKeySet(key: string, isExistingKey: bool)    

    /** The function cleanKey is used to clean the key inserted by the user */
    property var cleanKey: function(key) {
        return key.trim();
    }

    /** This object contains private filter properties */
    QtObject {
        id: filter

        // Internally used to determine if the filtered list have to be completely reloaded
        property string lastFilterText: ""

        // This property hold a reference to the ufilted (or original) model
        property var unfilteredModel: null

        // If true the ComboBox is filtering the items in the list
        property bool running: false

        // This property hold the reference to the filtered model
        property ListModel filteredModel
    }

    ListModel {
        id: filteredModel
    }

    hoverEnabled: true

    // Not the style's default padding: it is much larger on mobile, which left an empty
    // clickable strip beside the text field. The right side keeps room for the arrow.
    leftPadding: 0
    topPadding: 0
    bottomPadding: 0
    rightPadding: indicator.width

    background: Rectangle {
        // The colour of its row - see StyledTextField.
        color: control.cellMode ? (control.edited ? Stylesheet.baseColor
                                                  : control.cellBackground)
                                : Stylesheet.baseColor
        // This is the only visible box: it wraps the text field AND the dropdown
        // arrow, and carries the hover/focus cue (thin accent outline on hover,
        // thicker on focus). Replaces the one in StyledComboBox, so the current cell
        // of the items table has to be marked here as well - see "selected" there.
        border.width: control.activeFocus || control.selected ? 2 : 1
        border.color: control.pointedAt ? Stylesheet.accentColor :
                          control.cellMode ? "transparent" :
                              Stylesheet.fieldBorderColor
        // Square at rest so the row runs unbroken - see StyledTextField.
        // Square unless written in - see StyledTextField.
        radius: control.cellMode && !control.edited ? 0 : Stylesheet.cornerRadiusSmall

        Behavior on border.color {
            ColorAnimation { duration: 120 }
        }

        Rectangle { // The line between this row and the next
           /* Drawn by the cell and not by the table: the table has no ground of its own behind
              the rows to let a gap show through. Horizontal only - the cells of a row touch,
              so these lines run into one another and read as one rule across the table.

              Not under the cell being written in: that one is drawn as a box of its own, and
              a line through its foot would cut the box. A cell merely under the pointer keeps
              its line, or the rule would break wherever the pointer went. */
           visible: control.cellMode && !control.edited
           anchors.left: parent.left
           anchors.right: parent.right
           anchors.bottom: parent.bottom
           height: 1
           color: Stylesheet.rowSeparatorColor
        }
    }

    contentItem: StyledTextField {
        id: textField
        // Fully transparent, not just borderless: StyledTextField's own background is
        // an opaque rectangle that would cover the border drawn above.
        background: Item {}
        readOnly: !control.editable
        text: control.displayText

        onEditingFinished: {
            control.modified = modified
            if (control.modified) {
                if (debugOut)
                    console.log("ComboBox onEditingFinished: " + text)
                let keyMatchIndex = findKey(text)
                if (keyMatchIndex >= 0) {
                    // Current text match a key
                    if (debugOut)
                        console.log("ComboBox key match: " + currentHighlightIndex)
                    control.currentKeyIndex = keyMatchIndex
                    control.currentHighlightIndex = keyMatchIndex
                    let item = model.get(keyMatchIndex)
                    control.undoKey = item.key
                    control.setDisplayText(item.key, item.descr);
                    control.currentKeySet(item.key, true);
                } else {
                    if (control.popup.visible && currentHighlightIndex >= 0) {
                        // An item is hightlighted in the popup
                        if (debugOut)
                            console.log("ComboBox highlightedIndex: " + currentHighlightIndex)
                        control.currentKeyIndex = currentHighlightIndex
                        let item = model.get(currentHighlightIndex)
                        control.undoKey = item.key
                        control.setDisplayText(item.key, item.descr);
                        control.currentKeySet(item.key, true);
                    } else {
                        let index = findDescription(text)
                        if (index >= 0) {
                            // Current text match a description
                            if (debugOut)
                                console.log("ComboBox description match: " + text)
                            control.currentKeyIndex = index
                            control.currentHighlightIndex = index
                            let item = model.get(index)
                            control.undoKey = item.key
                            control.setDisplayText(item.key, item.descr);
                            control.currentKeySet(item.key, true);
                        } else {
                            // Current text doesn't match any key and any description
                            if (debugOut)
                                console.log("ComboBox text doesn't matck any key or any description")
                            control.currentKeyIndex = -1
                            control.currentHighlightIndex = -1
                            let cleanedText = cleanKey(text)
                            control.undoKey = cleanedText
                            control.setDisplayText(cleanedText, "")
                            control.currentKeySet(cleanedText, false);
                        }
                    }
                }
                textField.modified = false
            }
        }

        onTextEdited: {
            if (!control.popup.visible) {
                control.popup.open()
            }
            control.currentHighlightIndex = -1
            control.popup.listView.positionViewAtBeginning()
            control.modified = true
            if (filterEnabled) {
                filterModelTimer.restart()
            }
            control.updateCurrentIndex(text)
        }

        onFocusChanged: {
            if (focus) {
                control.selectAll()
                control.popup.open()
                if (currentKeyIndex >= 0) {
                    control.popup.listView.positionViewAtIndex(currentKeyIndex, ListView.Beginning)
                } else {
                    control.popup.listView.positionViewAtIndex(0, ListView.Beginning)
                }
            }
        }
    }

    // Width of the key column: four digits, so most descriptions line up, and no wider. The
    // tab that separated them jumps to the next 80 pixel stop, which on a phone threw away
    // most of the width and elided the description.
    TextMetrics {
        id: keyColumnMetrics
        font: control.font
        text: "0000"
    }

    delegate: ItemDelegate {
        id: itemDelegate

        // Captured from the model roles once, so the nested texts below don't have to
        // resolve them through the delegate's context.
        readonly property string itemKey: key
        readonly property string itemDescr: descr

        text: listItemTextIncludesKey ? key + " " + descr : descr
        width: control.popup.listView.width
        highlighted: currentHighlightIndex === index
        hoverEnabled: true

        /** The entry that is already the value of the field - see StyledComboBox, where the
            two states and their two colours are explained. */
        readonly property bool chosen: control.currentKeyIndex === index

        implicitHeight: Stylesheet.popupItemHeight
        leftPadding: Stylesheet.popupItemPadding
        rightPadding: Stylesheet.popupItemPadding

        // The pointer as well as the keyboard - see StyledComboBox.
        background: Rectangle {
            color: itemDelegate.chosen ? Stylesheet.popupSelectedColor :
                       (itemDelegate.highlighted || itemDelegate.hovered) ?
                           Stylesheet.popupHoverColor : "transparent"
            radius: Stylesheet.cornerRadiusSmall
        }

        contentItem: RowLayout {
            spacing: Stylesheet.spacingBase

            Text {
                id: keyLabel
                visible: listItemTextIncludesKey
                text: itemDelegate.itemKey
                font: itemDelegate.font
                /* The number of the customer, the code of the item: what the entry is
                   filed under rather than what it is. Quieter than the description beside
                   it, which is what is being looked for. */
                color: itemDelegate.chosen ? Stylesheet.accentColor : Stylesheet.mutedTextColor
                verticalAlignment: Text.AlignVCenter
                // Long keys keep their own width rather than being cut: it is the
                // description that gives way when there isn't room for everything.
                Layout.preferredWidth: Math.max(implicitWidth, keyColumnMetrics.width)
            }

            Text {
                text: itemDelegate.itemDescr
                font: itemDelegate.font
                color: itemDelegate.chosen ? Stylesheet.accentColor : Stylesheet.textColor
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.minimumWidth: 0
            }

            StyledIcon {
                visible: itemDelegate.chosen
                name: "check"
                size: Stylesheet.iconSizeSmall
                color: Stylesheet.accentColor
                Layout.alignment: Qt.AlignVCenter
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {
                control.currentKeyIndex = index
                control.currentHighlightIndex = index
                control.contentItem.focus = false
                control.modified = true
                let item = control.model.get(control.currentHighlightIndex)
                undoKey = item.key
                control.setDisplayText(item.key, item.descr);
                control.currentKeySet(item.key, true);
                control.popup.close()
            }
        }
    }

    Timer {
        id: filterModelTimer
        interval: 250
        repeat: false
        onTriggered: {
            if (filterEnabled) {
                if (!filter.filterRunningModel) {
                    filterModel()
                } else {
                    restart()
                }
            }
        }
    }

    Keys.onEscapePressed: {
        if (textField.focus) {
            textField.modified = false
            setCurrentKey(undoKey)
            textField.focus = false
        }
    }

    Keys.onDownPressed: {
        if (currentHighlightIndex + 1 < model.count) {
            currentHighlightIndex += 1
            control.popup.listView.positionViewAtIndex(currentHighlightIndex, ListView.Contain)
            textField.modified = true
            let item = model.get(currentHighlightIndex)
            setDisplayText(item.key, item.descr)
        }
    }

    Keys.onUpPressed: {
        if (currentHighlightIndex > 0) {
            currentHighlightIndex -= 1
            control.popup.listView.positionViewAtIndex(currentHighlightIndex, ListView.Contain)
            textField.modified = true
            let item = model.get(currentHighlightIndex)
            setDisplayText(item.key, item.descr)
        }
    }

    function filterModel() {
        if (!filterEnabled)
            return

        filter.running = true

        let text = control.editText.trim()

        if (!text.toLowerCase().startsWith(filter.lastFilterText)) {
            if (filter.unfilteredModel) {
                model = filter.unfilteredModel
                filter.unfilteredModel = null
            }
        }
        filter.lastFilterText = text

        if (!text) {
            if (filter.unfilteredModel) {
                model = filter.unfilteredModel
                filter.unfilteredModel = null
            }
            control.popup.listView.positionViewAtIndex(0, ListView.Beginning)
        } else {
            let partialKeyIndex = findPartialKey(text)
            if (partialKeyIndex >= 0) {
                if (!filter.unfilteredModel) {
                    filter.unfilteredModel = model
                }
                control.popup.listView.positionViewAtIndex(partialKeyIndex, ListView.Beginning)
            } else {
                filteredModel.clear()
                if (!filter.unfilteredModel) {
                    filter.unfilteredModel = model
                }
                for (let i = 0; i < filter.unfilteredModel.count; ++i) {
                    let obj = filter.unfilteredModel.get(i);
                    if (textMatchSearch(obj.descr, text)) {
                        filteredModel.append(obj)
                    } else if (obj.search && textMatchSearch(obj.search, text)) {
                        filteredModel.append(obj)
                    }
                }
                model = filteredModel
                control.popup.listView.positionViewAtIndex(0, ListView.Beginning)
            }
        }

        filter.running = false
    }

    function findDescription(descr) {
        if (!model || !descr || descr.length === 0) {
            return -1;
        }

        for (let i = 0; i < model.count; ++i) {
            let obj = model.get(i);
            if (obj.descr.toLowerCase() === descr.toLowerCase()) {
                return i;
            }
        }
        return -1;
    }

    function findKey(key) {
        if (!model || !key || key.length === 0) {
            return -1;
        }

        let lowerCaseKey = key.toLowerCase()
        for (let i = 0; i < model.count; ++i) {
            let obj = model.get(i);
            if (obj.key.toLowerCase() === lowerCaseKey) {
                return i;
            }
        }
        return -1;
    }

    function findPartialKey(key) {
        if (!model || !key || key.length === 0) {
            return 0;
        }

        let lowerCaseKey = key.toLowerCase()
        for (let i = 0; i < model.count; ++i) {
            let obj = model.get(i);
            if (obj.key.toLowerCase().startsWith(lowerCaseKey)) {
                return i;
            }
        }
        return -1;
    }

    function getCurrentItem() {
        if (currentKeyIndex >= 0)
            return model.get(currentKeyIndex);
        return null;
    }

    function getCurrentKey() {
        if (currentKeyIndex >= 0)
            return model.get(currentKeyIndex).key;
        return displayText;
    }

    function getDisplayTextForKey(key) {
        let index = findKey(key);
        if (index >= 0) {
            let item = model.get(findKey(key))
            if (item.descr)
                return item.descr
        }
        return key
    }

    function setCurrentKey(key) {
        undoKey = key
        let index = findKey(key);
        if (index >= 0) {
            currentHighlightIndex = index
            currentKeyIndex = index
            let item = model.get(index)
            undoKey = item.key
            setDisplayText(item.key, item.descr)
        } else {
            currentHighlightIndex = -1
            currentKeyIndex = -1
            undoKey = ""
            setDisplayText(key, "")
        }
    }

    function setDisplayText(key, descr) {
        if (textRole === "descr") {
            if (displayTextIncludesKey) {
                displayText = key ;
                if (displayTextIncludesDescr) {
                    displayText += "   " + descr;
                }
            } else if (descr) {
                displayText = descr;
            } else {
                displayText = key;
            }
        } else {
            displayText = key
        }
    }

    function updateCurrentIndex(text) {
        let index = findKey(text) // Highlight first exact match
        if (index < 0)
            index = findPartialKey(text) // Highlight first partial match
        if (index >= 0) {
            currentHighlightIndex = index
            control.popup.listView.positionViewAtIndex(index, ListView.Beginning)
        } else {
            currentHighlightIndex = -1
            control.popup.listView.positionViewAtIndex(0, ListView.Beginning)
        }
    }

    function textMatchSearch(text, search) {
        let descrWords = text.toLowerCase().split(" ")
        let searchWords = search.toLowerCase().split(" ")
        let matchsCount = 0;
        for (let si = 0; si < searchWords.length; ++si) {
            for (let di = 0; di < descrWords.length; ++di) {
                if (descrWords[di].startsWith(searchWords[si])) {
                    matchsCount++
                    break
                }
            }
        }
        if (matchsCount === searchWords.length) {
            return true
        }
        return false
    }

}
