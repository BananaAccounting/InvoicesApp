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

import "./components"

import "../base/utils.js" as Utils

/** Finds one document of the table and opens it, instead of walking to it with the arrows. The
    list is handed in by whoever opens this - see DlgInvoice.collectDocuments(). */
Dialog {
    id: dialog

    /** The documents to choose from: see DlgInvoice.collectDocuments for their shape. */
    property var documents: []

    /** Which row of the table the open document is on, so it can be marked in the list. */
    property int currentRowNr: -1

    /** True when this table can say what has been paid - see DlgInvoice.canTellPaidState.
        When it cannot, the filter is not offered rather than offered and useless. */
    property bool canFilterUnpaid: false

    /** Narrows the list to the invoices with no payment date. */
    property bool unpaidOnly: false

    /** Centre it on a narrow screen, where the top of the screen belongs to the notch. */
    property bool centered: false
    property real topY: 0

    /* The widths of the columns, in one place: the heading row and the rows under it read
       them both, and a table whose heading has drifted from its body by three points is
       worse than one with no heading at all. The customer takes whatever is left. */
    readonly property real columnNumberWidth: 56 * Stylesheet.pixelScaleRatio
    readonly property real columnDateWidth: 86 * Stylesheet.pixelScaleRatio
    readonly property real columnStateWidth: 110 * Stylesheet.pixelScaleRatio
    readonly property real columnAmountWidth: 100 * Stylesheet.pixelScaleRatio

    /* Five columns need about four hundred points before the customer has anywhere to go.
       Below that a row is folded into two lines - nothing is dropped, since every column is a
       way of recognising the document you are looking for. */
    readonly property bool narrow: width < 520 * Stylesheet.pixelScaleRatio

    /** Inside the edge of the card, and the same amount on all four sides. */
    readonly property real rowHeight: narrow ? 58 * Stylesheet.pixelScaleRatio
                                             : 40 * Stylesheet.pixelScaleRatio

    signal documentChosen(int rowNr)

    x: Math.max(Stylesheet.defaultMargin, (parent.width - width) / 2)
    y: centered ? Math.max(Stylesheet.defaultMargin, (parent.height - height) / 2) : topY

    width: Math.min(720 * Stylesheet.pixelScaleRatio,
                    parent.width - 2 * Stylesheet.defaultMargin)
    height: Math.min(520 * Stylesheet.pixelScaleRatio,
                     parent.height - 2 * Stylesheet.defaultMargin)

    modal: true
    visible: false
    // Less of it on a narrow screen, where sixteen points on each side is a tenth of the
    // width given to air.
    padding: narrow ? Stylesheet.defaultMargin : 1.6 * Stylesheet.defaultMargin

    /* The same card everything else in this dialog opens on - see StyledPopupBackground -
       with a deeper shadow, because this one lies further above the page than a menu does
       and that is the only thing that says so. */
    background: StyledPopupBackground {
        radius: Stylesheet.dialogRadius
        shadowOffset: 8 * Stylesheet.pixelScaleRatio
        shadowSize: 24 * Stylesheet.pixelScaleRatio
        shadowStrength: 0.12
    }

    ListModel {
        id: results
    }

    /** Opens the list, with nothing typed and the open document picked out. */
    function openWith(documentList, rowNr, canFilter) {
        documents = documentList ? documentList : []
        currentRowNr = rowNr
        canFilterUnpaid = canFilter === true
        if (!canFilterUnpaid)
            unpaidOnly = false
        searchField.text = ""
        applyFilter("")
        visible = true
        searchField.forceActiveFocus()
    }

    /* Narrows the list to what was typed. The comparison is the one the customer selector
       uses - every word of the search has to begin a word of the entry - so that searching
       works the same way wherever it is offered in this dialog. */
    function applyFilter(search) {
        results.clear()

        let selected = 0
        let query = search ? search.trim() : ""

        for (let i = 0; i < documents.length; ++i) {
            let doc = documents[i]
            if (unpaidOnly && doc.paid)
                continue
            if (query.length > 0 && !Utils.textMatchSearch(doc.search, query))
                continue
            if (doc.rowNr === currentRowNr)
                selected = results.count
            results.append(doc)
        }

        resultsView.currentIndex = results.count > 0 ? selected : -1
        resultsView.positionViewAtIndex(resultsView.currentIndex, ListView.Contain)
    }

    function chooseCurrent() {
        if (resultsView.currentIndex < 0 || resultsView.currentIndex >= results.count)
            return
        let rowNr = results.get(resultsView.currentIndex).rowNr
        visible = false
        documentChosen(rowNr)
    }

    header: Item {
        implicitHeight: headerLabel.implicitHeight + 2 * dialog.padding - Stylesheet.spacingBase

        StyledLabel {
            id: headerLabel
            x: dialog.padding
            y: dialog.padding
            width: parent.width - 2 * dialog.padding
            elide: Text.ElideRight
            color: Stylesheet.textColor
            font: Stylesheet.sectionTitleFont
            text: dialog.title
        }
    }

    contentItem: ColumnLayout {
        spacing: Stylesheet.spacingBase

        StyledTextField {
            id: searchField

            Layout.fillWidth: true
            implicitHeight: 38 * Stylesheet.pixelScaleRatio

            // Room for the lens, which is drawn inside the field rather than beside it:
            // beside it, it is one more thing on the line; inside it, it is what the field
            // is for.
            leftPadding: 2 * Stylesheet.spacingBase + searchIcon.width
            placeholderText: qsTr("Number, customer, object, amount...")

            StyledIcon {
                id: searchIcon
                name: "search"
                x: Stylesheet.spacingBase
                anchors.verticalCenter: parent.verticalCenter
                size: Stylesheet.iconSizeSmall
                color: Stylesheet.mutedTextColor
            }

            onTextChanged: dialog.applyFilter(text)

            // The list is walked from the field, so that the hands never leave it.
            Keys.onDownPressed: function(event) {
                resultsView.incrementCurrentIndex()
                resultsView.positionViewAtIndex(resultsView.currentIndex, ListView.Contain)
                event.accepted = true
            }
            Keys.onUpPressed: function(event) {
                resultsView.decrementCurrentIndex()
                resultsView.positionViewAtIndex(resultsView.currentIndex, ListView.Contain)
                event.accepted = true
            }
            Keys.onReturnPressed: function(event) {
                dialog.chooseCurrent()
                event.accepted = true
            }
            Keys.onEnterPressed: function(event) {
                dialog.chooseCurrent()
                event.accepted = true
            }
            Keys.onEscapePressed: function(event) {
                dialog.visible = false
                event.accepted = true
            }
        }

        RowLayout { // What is being shown, and how much of it
            Layout.fillWidth: true
            spacing: Stylesheet.spacingBase

            StyledCheckBox {
                visible: dialog.canFilterUnpaid
                text: qsTr("Unpaid only")
                checked: dialog.unpaidOnly
                onToggled: {
                    dialog.unpaidOnly = checked
                    dialog.applyFilter(searchField.text)
                }
            }

            StyledLabel {
                // Beside the filter, because it is the filter's answer: how many documents
                // are left of the ones there are.
                text: qsTr("%1 documents").arg(results.count)
            }

            Item {
                Layout.fillWidth: true
            }
        }

        RowLayout { // The names of the columns
            /* Outside the list, so they stay put while the rows go past. Gone where the
               rows are folded into two lines: there are no columns left to name. */
            visible: !dialog.narrow
            Layout.fillWidth: true
            Layout.topMargin: Stylesheet.spacingTight
            spacing: Stylesheet.spacingBase

            // The same margins the rows carry, so the names stand over their columns.
            Item { implicitWidth: Stylesheet.spacingBase }

            StyledLabel {
                Layout.preferredWidth: dialog.columnNumberWidth
                text: qsTr("No.")
            }

            StyledLabel {
                Layout.preferredWidth: dialog.columnDateWidth
                text: qsTr("Date")
            }

            StyledLabel {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
                text: qsTr("Customer")
            }

            StyledLabel {
                visible: dialog.canFilterUnpaid
                Layout.preferredWidth: dialog.columnStateWidth
                horizontalAlignment: Text.AlignRight
                text: qsTr("Status")
            }

            StyledLabel {
                Layout.preferredWidth: dialog.columnAmountWidth
                horizontalAlignment: Text.AlignRight
                text: qsTr("Amount")
            }

            Item { implicitWidth: Stylesheet.spacingBase + Stylesheet.spacingTight }
        }

        Rectangle {
            visible: !dialog.narrow
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Stylesheet.separatorColor
        }

        ListView {
            id: resultsView

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: results
            currentIndex: -1
            // The keyboard stays in the search field, which drives this view by hand.
            keyNavigationEnabled: false
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar {}

            StyledLabel {
                // Said in the middle of the empty list rather than in the line above it:
                // the empty place is where the eye already is.
                anchors.centerIn: parent
                visible: results.count === 0
                color: Stylesheet.mutedTextColor
                text: qsTr("No document found")
            }

            delegate: Item {
                id: resultRow

                required property int index
                required property string number
                required property string date
                required property string customer
                required property string amount
                // Not "state": an Item already has one - see DlgInvoice.prepareDocumentEntry
                required property string paymentState
                required property bool isLate
                required property bool isCurrent

                width: ListView.view.width
                implicitHeight: dialog.rowHeight

                Rectangle {
                    /* The same two states as a list of a combo box, in the same two colours:
                       the row that is chosen, and the row the pointer is on. They are the
                       lists of one dialog and there is no reason for them to be told apart. */
                    anchors.fill: parent
                    anchors.rightMargin: Stylesheet.spacingTight
                    radius: Stylesheet.cornerRadiusSmall
                    color: resultRow.index === resultsView.currentIndex ?
                               Stylesheet.popupSelectedColor :
                               rowHover.hovered ? Stylesheet.popupHoverColor : "transparent"
                }

                ColumnLayout { // Folded into two lines, where there is no room for five columns
                    visible: dialog.narrow
                    anchors.fill: parent
                    anchors.leftMargin: Stylesheet.spacingBase
                    anchors.rightMargin: Stylesheet.spacingBase + Stylesheet.spacingTight
                    anchors.topMargin: Stylesheet.spacingTight
                    anchors.bottomMargin: Stylesheet.spacingTight
                    spacing: 0

                    RowLayout { // What the document is
                        Layout.fillWidth: true
                        spacing: Stylesheet.spacingBase

                        StyledLabel {
                            color: Stylesheet.textColor
                            font.bold: resultRow.isCurrent
                            text: resultRow.number
                        }

                        StyledLabel {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            color: Stylesheet.textColor
                            elide: Text.ElideRight
                            text: resultRow.customer
                        }

                        StyledLabel {
                            // The amount stays on the first line: it is half of what one
                            // invoice is told from another by.
                            color: Stylesheet.textColor
                            horizontalAlignment: Text.AlignRight
                            text: resultRow.amount
                        }
                    }

                    RowLayout { // When, and how it stands
                        Layout.fillWidth: true
                        spacing: Stylesheet.spacingBase

                        StyledLabel {
                            text: resultRow.date
                        }

                        Item { Layout.fillWidth: true }

                        StyledLabel {
                            visible: dialog.canFilterUnpaid
                            Layout.minimumWidth: 0
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideRight
                            color: resultRow.isLate ? Stylesheet.negativeColor
                                                    : Stylesheet.labelColor
                            text: resultRow.paymentState
                        }
                    }
                }

                RowLayout {
                    visible: !dialog.narrow
                    anchors.fill: parent
                    anchors.leftMargin: Stylesheet.spacingBase
                    anchors.rightMargin: Stylesheet.spacingBase + Stylesheet.spacingTight
                    spacing: Stylesheet.spacingBase

                    StyledLabel {
                        // The number, and a mark on the document that is already open.
                        Layout.preferredWidth: dialog.columnNumberWidth
                        color: Stylesheet.textColor
                        font.bold: resultRow.isCurrent
                        elide: Text.ElideRight
                        text: resultRow.number
                    }

                    StyledLabel {
                        Layout.preferredWidth: dialog.columnDateWidth
                        color: Stylesheet.textColor
                        text: resultRow.date
                    }

                    StyledLabel {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        color: Stylesheet.textColor
                        elide: Text.ElideRight
                        text: resultRow.customer
                    }

                    StyledLabel {
                        /* Red once the date has gone by - the same red as the mark beside
                           the number of the open invoice - and quiet while it has not. */
                        visible: dialog.canFilterUnpaid
                        Layout.preferredWidth: dialog.columnStateWidth
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideRight
                        color: resultRow.isLate ? Stylesheet.negativeColor : Stylesheet.labelColor
                        text: resultRow.paymentState
                    }

                    StyledLabel {
                        horizontalAlignment: Text.AlignRight
                        Layout.preferredWidth: dialog.columnAmountWidth
                        color: Stylesheet.textColor
                        text: resultRow.amount
                    }
                }

                HoverHandler {
                    id: rowHover
                }

                TapHandler {
                    /* One tap chooses the row, two open it. A single tap used to open, so
                       there was no way to look at a row - to read the whole of a customer's
                       name, or what it comes to - without leaving the dialog on it. */
                    onSingleTapped: resultsView.currentIndex = resultRow.index
                    onDoubleTapped: {
                        resultsView.currentIndex = resultRow.index
                        dialog.chooseCurrent()
                    }
                }
            }
        }
    }

    footer: ColumnLayout {
        spacing: 0

        Rectangle {
            // A rule across the whole card, edge to edge: the buttons are not part of the
            // list, and the padding of the dialog is not where that is said.
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Stylesheet.separatorColor
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: dialog.padding
            spacing: Stylesheet.spacingBase

            StyledLabel {
                /* What the keyboard does, said once in the quiet grey. Everything in this
                   dialog can be done without the pointer, and there is nothing on screen
                   that says so. */
                Layout.minimumWidth: 0
                elide: Text.ElideRight
                // Not where there is no keyboard to do any of it with, and no room to say so.
                visible: !dialog.narrow
                text: qsTr("↑↓ select · Enter opens · Esc closes")
            }

            Item {
                Layout.fillWidth: true
            }

            StyledButton {
                // Windows order: what the dialog is for first, and leaving it after.
                text: qsTr("Open")
                primary: true
                // Nothing picked out, nothing to open - the list is empty, or the filter
                // has emptied it.
                enabled: resultsView.currentIndex >= 0
                onClicked: dialog.chooseCurrent()
            }

            StyledButton {
                text: qsTr("Cancel")
                onClicked: dialog.visible = false
            }
        }
    }

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0.0; to: 1.0 }
    }

    onRejected: visible = false
}
