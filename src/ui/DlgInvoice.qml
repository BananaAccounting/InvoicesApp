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
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts

import "."
import "./components"

import "../base/invoice.js" as InvoiceJs
import "../base/invoicesopen.js" as InvoicesOpenJs

/* The window of one estimate or invoice: a single page with a bar above and a bar below.
   The bar above says which document is open and holds the arrows that walk the table. */
Item {
    id: window

    // Never larger than the screen, and both axes go full screen together or a phone ends up
    // full width but not full height. Mobile is asked of the platform and not of the size: an
    // iPad in landscape passed the size test by coincidence.
    readonly property bool isSmallScreen: Qt.platform.os === "ios" || Qt.platform.os === "android" ||
                                          (Screen.width > 0 && Screen.height > 0 &&
                                           (Screen.width < 1000 * Stylesheet.pixelScaleRatio ||
                                            Screen.height < 600 * Stylesheet.pixelScaleRatio))

    width: Screen.width > 0 ? (isSmallScreen ? Screen.width : 1000 * Stylesheet.pixelScaleRatio)
                             : 1000 * Stylesheet.pixelScaleRatio
    height: Screen.height > 0 ? (isSmallScreen ? Screen.height : 600 * Stylesheet.pixelScaleRatio)
                              : 600 * Stylesheet.pixelScaleRatio

    focus: true

    // Placehoder for setTitle function, it is set by c++
    property var setTitle: null

    property int result: 0;

    // Pages

    readonly property int page_invoice: 0
    readonly property int page_settings: 1
    readonly property int page_source: 2
    readonly property int page_development: 3
    readonly property int page_changelog: 4

    property int currentPage: page_invoice

    readonly property string currentPageTitle: {
        switch (currentPage) {
        case page_settings: return qsTr("Settings")
        case page_source: return qsTr("Source")
        case page_development: return qsTr("Development")
        case page_changelog: return qsTr("Changelog")
        }
        return documentTitle
    }

    /* signalInvoiceChanged is read so the binding follows a change of number: the json
       itself notifies nothing. */
    readonly property string documentTitle: invoice.signalInvoiceChanged && invoice.json &&
                                            invoice.json.document_info ?
                                                getDocumentName().trim() : qsTr("Document")

    readonly property string documentState: {
        if (invoice.isReadOnly)
            return qsTr("Read only")
        if (invoice.signalInvoiceChanged && invoice.isModified)
            return qsTr("Not saved")
        return ""
    }

    /* Amber while there is something to save, accent for a document that is only shown. */
    readonly property string documentStateTone: invoice.isReadOnly ? "accent" : "warning"

    /* The same reading as the list of the magnifier, said about the document on screen. */
    readonly property string paymentState: {
        if (!invoice.signalInvoiceChanged || !canTellPaidState || invoice.isNewDocument)
            return ""
        if (!invoice.json || !invoice.json.payment_info)
            return ""

        let table = getNavTable()
        if (!table || navRowNr < 0)
            return ""

        if (table.value(navRowNr, "InvoiceDatePayment"))
            return qsTr("Paid")

        let dueDate = invoice.json.payment_info.due_date
        if (!dueDate)
            return ""
        dueDate = dueDate.split("T")[0]

        let daysLate = Math.max(0, InvoicesOpenJs.invoicesOpenDaysBetween(
                                    dueDate, InvoicesOpenJs.invoicesOpenToday()))
        return InvoicesOpenJs.invoicesOpenStateText({ 'dueDate': dueDate,
                                                      'daysLate': daysLate })
    }

    /* Red only once the date has gone by: a mark of attention on the ordinary case stops
       meaning anything. */
    readonly property string paymentStateTone: {
        if (!invoice.signalInvoiceChanged || !canTellPaidState || invoice.isNewDocument)
            return "neutral"
        if (!invoice.json || !invoice.json.payment_info)
            return "neutral"

        let table = getNavTable()
        if (!table || navRowNr < 0)
            return "neutral"
        if (table.value(navRowNr, "InvoiceDatePayment"))
            return "positive"

        let dueDate = invoice.json.payment_info.due_date
        if (!dueDate)
            return "neutral"
        return InvoicesOpenJs.invoicesOpenDaysBetween(
                   dueDate.split("T")[0], InvoicesOpenJs.invoicesOpenToday()) > 0 ?
                       "negative" : "neutral"
    }

    readonly property bool compactHeader: wdgInvoice.compactLayout

    /* On the document, and only while the bar has no room to show them itself. */
    readonly property bool documentCommandsInMenu: currentPage === page_invoice && compactHeader

    /* In the menu at every width: its icon cannot be told from the one for New invoice.
       Named here because the separator under it has to know whether anything is there. */
    readonly property bool createInvoiceInMenu: currentPage === page_invoice
                                                && invoice.isEstimate() && !invoice.isNewDocument

    Keys.onEscapePressed: function(event) {
        focus = true

        /* On a page other than the document, Escape leaves that page and not the window. */
        if (currentPage !== page_invoice) {
            currentPage = page_invoice
            event.accepted = true
            return
        }

        if (invoice.isModified) {
            cancelConfirmDialog.open()
            event.accepted = true
        } else {
            closeDialog()
            event.accepted = true
        }
    }

    Keys.onPressed: (event) => {
                        if ((event.key === Qt.Key_9) &&
                            (event.modifiers & Qt.AltModifier) &&
                            (event.modifiers & Qt.ControlModifier)) {
                            // Ctrl + Alt + 9
                            pixelMetricsDialog.visible = true
                            event.accepted = true
                        } else if (currentPage === page_invoice &&
                                   (event.key === Qt.Key_F) &&
                                   (event.modifiers & (Qt.ControlModifier | Qt.MetaModifier))) {
                            // Ctrl + F, or Cmd + F
                            openGoToDocument()
                            event.accepted = true
                        } else if (currentPage === page_invoice &&
                                   (event.modifiers & Qt.AltModifier) &&
                                   (event.key === Qt.Key_Left || event.key === Qt.Key_PageUp)) {
                            // Alt + Left: the previous document of the table
                            goToPreviousDocument()
                            event.accepted = true
                        } else if (currentPage === page_invoice &&
                                   (event.modifiers & Qt.AltModifier) &&
                                   (event.key === Qt.Key_Right || event.key === Qt.Key_PageDown)) {
                            // Alt + Right: the next document of the table
                            goToNextDocument()
                            event.accepted = true
                        } else if (currentPage === page_invoice &&
                                   (event.modifiers & Qt.AltModifier) &&
                                   event.key === Qt.Key_Home) {
                            // Alt + Home: Home on its own belongs to the field being written in, and to the items table.
                            goToFirstDocument()
                            event.accepted = true
                        } else if (currentPage === page_invoice &&
                                   (event.modifiers & Qt.AltModifier) &&
                                   event.key === Qt.Key_End) {
                            // Alt + End: the last document of the table
                            goToLastDocument()
                            event.accepted = true
                        }
                    }

    Keys.onReleased: (event) => {
                         if (event.key === Qt.Key_Help || event.key === Qt.Key_F1) {
                             showHelp()
                             event.accepted = true
                         }
                     }

    Component.onCompleted: {
        appSettings.loadSettings()
        /* A first guess from the table the cursor sits in: a document can be opened from a table
           that is neither Invoices nor Estimates, and the kind is then read from the document
           itself - see setInvoice. */
        setIsEstimate(Banana.document.cursor.tableName === "Estimates")
    }

    // Interface

    function getInvoice(invoice) {
        return invoice.json
    }

    function getTitle() {
        let title = getDocumentName()
        if (invoice.isReadOnly) {
            title += " [" + qsTr("Read only") + "]"
        } else if (invoice.isModified) {
            title += " *"
        }
        return title
    }

    // The title without the read only or modified markers - see documentTitle.
    function getDocumentName() {
        let title = qsTr("Document")
        if (invoice.json.document_info.number) {
            if (invoice.isEstimate()) {
                title = qsTr("Estimate %1").arg(invoice.json.document_info.number)
            } else  {
                title = qsTr("Invoice %1").arg(invoice.json.document_info.number)
            }
        } else {
            if (invoice.isEstimate()) {
                title = qsTr("New estimate %1").arg(invoice.json.document_info.number)
            } else  {
                title = qsTr("New invoice %1").arg(invoice.json.document_info.number)
            }
        }
        return title
    }

    function setIsNew(newDocument) {
        invoice.setIsNew(newDocument)
    }

    function setIsModified(modified) {
        invoice.setIsModified(modified)
    }

    function setIsEstimate(estimate) {
        invoice.setIsEstimate(estimate)
    }

    function setIsReadOnly(readOnly) {
        invoice.isReadOnly = readOnly
        updateTitle()
    }

    function setInvoice(json) {
        invoice.setInvoice(json)
        /* The kind is written in the document itself - "10" an invoice, "17" an estimate - and
           that is right whatever table it was opened from. main.js reads it from the table name,
           which says nothing for a row reached through an Extract table. */
        if (json && json.document_info && json.document_info.doc_type)
            invoice.setIsEstimate(json.document_info.doc_type === "17")
        wdgInvoice.updateView()
        updateTitle()
    }

    function setPosition(tabPos) {
        invoice.setPosition(tabPos)
        signalPositionChanged++
    }

    function setDocumentChange(docChange) {
        invoice.setDocumentChange(docChange)
    }

    function showHelp() {
        if (currentPage === page_settings) {
            Banana.Ui.showHelp("dlginvoiceedit::settings");
        } else {
            Banana.Ui.showHelp("dlginvoiceedit");
        }
    }

    function updateTitle() {
        let title = getTitle()
        if (setTitle) {
            window.setTitle(title)
        }
    }

    function closeDialog() {
        appSettings.saveSettings()
        Qt.quit()
    }

    // Navigation through the documents of the table. The arrows move the window from one row
    // of the Invoices or Estimates table to the next; a document saved on the way out adds its
    // own operation to the same DocumentChange.

    /* The documents saved while this window was open, by the row they belong to. */
    property var savedDocuments: ({})

    /* The rows marked for deletion while this window was open. They are still rows of the
       table until Banana applies the DocumentChange, so the arrows walk past them. */
    property var deletedRows: ({})

    /* Bumped when a row is marked for deletion: deletedRows notifies nothing on its own. */
    property int signalDeletedRowsChanged: 1

    /* Bumped whenever the row the window stands on changes. */
    property int signalPositionChanged: 1

    readonly property int navRowCount: signalPositionChanged && invoice.signalInvoiceChanged ?
                                           getNavTableRowCount() : 0
    readonly property int navRowNr: signalPositionChanged && invoice.signalInvoiceChanged &&
                                    invoice.tabPos ? invoice.tabPos.rowNr : -1

    /* A document that is not a row of the table yet has nowhere to walk from. */
    readonly property bool canNavigate: navRowCount > 0 && navRowNr >= 0 && navRowNr < navRowCount
    readonly property bool canGoPrevious: signalDeletedRowsChanged ? findLiveRow(navRowNr, -1) >= 0 : false
    readonly property bool canGoNext: signalDeletedRowsChanged ? findLiveRow(navRowNr, 1) >= 0 : false

    /* As opposed to a document not saved yet, which has nothing in the table to remove. */
    readonly property bool canDelete: !invoice.isReadOnly && canNavigate

    readonly property string navPositionText: canNavigate ?
                                                  qsTr("%1 of %2").arg(navRowNr + 1).arg(navRowCount) : ""

    // What to do once the question about unsaved changes has been answered.
    property string pendingAction: ""
    property int pendingNavRowNr: -1

    /** The table, or the row list of the table, the open document belongs to. Worked out by
        Invoice: a copy has to find the same table from the other side of the window. */
    function getNavTable() {
        return invoice.tabPosTable()
    }

    function getNavTableRowCount() {
        return invoice.tabPosRowCount()
    }

    /** The first row from navRowNr in the given direction that is not marked for deletion,
        or -1 when there is none left that way. */
    function findLiveRow(fromRowNr, step) {
        if (fromRowNr < 0 || navRowCount <= 0)
            return -1
        for (let rowNr = fromRowNr + step; rowNr >= 0 && rowNr < navRowCount; rowNr += step) {
            if (!isRowDeleted(rowNr))
                return rowNr
        }
        return -1
    }

    function goToPreviousDocument() {
        let rowNr = findLiveRow(navRowNr, -1)
        if (rowNr >= 0)
            goToDocument(rowNr)
    }

    function goToNextDocument() {
        let rowNr = findLiveRow(navRowNr, 1)
        if (rowNr >= 0)
            goToDocument(rowNr)
    }

    /** The first row that is not marked for deletion, counted from whichever end the step
        says. -1 when every row of the table is on its way out. */
    function findEdgeLiveRow(step) {
        if (navRowCount <= 0)
            return -1
        let rowNr = step > 0 ? 0 : navRowCount - 1
        for (; rowNr >= 0 && rowNr < navRowCount; rowNr += step) {
            if (!isRowDeleted(rowNr))
                return rowNr
        }
        return -1
    }

    function goToFirstDocument() {
        let rowNr = findEdgeLiveRow(1)
        if (rowNr >= 0 && rowNr !== navRowNr)
            goToDocument(rowNr)
    }

    function goToLastDocument() {
        let rowNr = findEdgeLiveRow(-1)
        if (rowNr >= 0 && rowNr !== navRowNr)
            goToDocument(rowNr)
    }

    function goToDocument(rowNr) {
        if (rowNr < 0 || rowNr >= navRowCount || isRowDeleted(rowNr))
            return

        // Acquire focus, if a text field is in edit mode it will commit changes
        focus = true

        if (invoice.isModified && !invoice.isReadOnly) {
            pendingAction = "goto"
            pendingNavRowNr = rowNr
            navConfirmDialog.open()
            return
        }

        loadDocument(rowNr)
    }

    /** Opens a brand new document at the end of the same table. It is a row of the table only
        once it has been saved, so the arrows and Delete stay off until then. */
    function newDocument() {
        // Acquire focus, if a text field is in edit mode it will commit changes
        focus = true

        if (invoice.isReadOnly)
            return

        if (invoice.isModified) {
            pendingAction = "new"
            navConfirmDialog.open()
            return
        }

        loadNewDocument()
    }

    function loadNewDocument() {
        let tabPos = invoice.tabPos
        if (!tabPos)
            return

        // At the end of the table, which is where a saved new document is added.
        tabPos.rowNr = getNavTableRowCount()

        invoice.beginNewDocument()

        let invoiceObj = InvoiceJs.invoiceCreateNew(tabPos)

        invoice.setPosition(tabPos)
        invoice.setIsNew(true)
        invoice.setInvoice(invoiceObj)
        invoice.setIsModified(true)
        signalPositionChanged++

        wdgInvoice.updateView()
        updateTitle()

        wdgInvoice.notify(invoice.isEstimate() ? qsTr("New estimate") : qsTr("New invoice"),
                          "info")
    }

    /** Deletes the open document and moves on to the one beside it. When the row could not
        leave the table at once it is marked and taken out as this window closes. */
    function deleteDocument() {
        // Acquire focus, if a text field is in edit mode it will commit changes
        focus = true

        if (!canDelete)
            return

        // Where to go afterwards, worked out while this row still counts as alive.
        let nextRowNr = findLiveRow(navRowNr, 1)
        if (nextRowNr < 0)
            nextRowNr = findLiveRow(navRowNr, -1)

        let deletedRowNr = navRowNr

        if (!invoice.deleteDocument())
            return

        if (invoice.lastDeleteRemovedRow) {
            /* Every row after it has moved up one, so nothing remembered by row number is about the
               right row any more. Thrown away rather than renumbered: savedDocuments only spares a
               read of the table. */
            savedDocuments = ({})
            deletedRows = ({})
            signalDeletedRowsChanged++

            /* The row that moved up into its place is the document after it; none when the row
               deleted was the last one. */
            let rowCount = getNavTableRowCount()
            let rowNr = deletedRowNr < rowCount ? deletedRowNr : rowCount - 1
            if (rowNr < 0) {
                // Nothing left in the table to show.
                closeDialog()
                return
            }

            loadDocument(rowNr)
            wdgInvoice.notify(invoice.isEstimate() ? qsTr("Estimate deleted")
                                                   : qsTr("Invoice deleted"))
            return
        }

        deletedRows[rowKey(deletedRowNr)] = true
        // Whatever was saved for it is no longer worth showing: the row is going.
        delete savedDocuments[rowKey(deletedRowNr)]
        signalDeletedRowsChanged++

        if (nextRowNr < 0) {
            // The deletion is in the DocumentChange and is applied as the window closes.
            closeDialog()
            return
        }

        loadDocument(nextRowNr)
        wdgInvoice.notify(invoice.isEstimate() ? qsTr("Estimate deleted") : qsTr("Invoice deleted"))
    }

    /* The documents of the table, for the list that goes straight to one of them. */
    function collectDocuments() {
        let table = getNavTable()
        if (!table)
            return []

        let documents = []
        for (let rowNr = 0; rowNr < table.rowCount; ++rowNr) {
            if (isRowDeleted(rowNr))
                continue

            let saved = savedDocuments[rowKey(rowNr)]
            let entry

            if (saved) {
                entry = {
                    'rowNr': rowNr,
                    'dueDate': saved.payment_info && saved.payment_info.due_date ?
                                   saved.payment_info.due_date : "",
                    // Only the row knows: the payment date is a column of the table, not part of the document.
                    'paymentDate': table.value(rowNr, "InvoiceDatePayment"),
                    'number': saved.document_info.number ? saved.document_info.number : "",
                    'date': saved.document_info.date ? saved.document_info.date : "",
                    'customer': InvoiceJs.invoiceCustomerAddressBriefDescriptionGet(saved),
                    'description': saved.document_info.description ? saved.document_info.description : "",
                    'amount': saved.billing_info.total_to_pay ? saved.billing_info.total_to_pay : "",
                    'currency': saved.document_info.currency ? saved.document_info.currency : ""
                }
            } else {
                entry = {
                    'rowNr': rowNr,
                    'dueDate': table.value(rowNr, "InvoiceDateExpiration"),
                    'paymentDate': table.value(rowNr, "InvoiceDatePayment"),
                    'number': table.value(rowNr, "RowId"),
                    'date': table.value(rowNr, "InvoiceDate"),
                    'customer': table.value(rowNr, "InvoiceAddress"),
                    'description': table.value(rowNr, "Description"),
                    'amount': table.value(rowNr, "InvoiceTotalAmount"),
                    'currency': table.value(rowNr, "Currency")
                }
            }

            // A row with nothing on it has nothing to show and nothing to search it by.
            if (!entry.number && !entry.customer && !entry.description)
                continue

            documents.push(prepareDocumentEntry(entry))
        }

        return documents
    }

    /** Puts the dates and the amounts of one entry the way they are read, and builds the
        one string the search is matched against. */
    function prepareDocumentEntry(entry) {
        let date = entry.date ? entry.date.split("T")[0] : ""
        let localeDate = date ? Banana.Converter.toLocaleDateFormat(date) : ""
        let localeAmount = entry.amount ? Banana.Converter.toLocaleNumberFormat(entry.amount) : ""

        // Only invoices: an estimate is never paid, and a file without the column cannot say.
        let paid = Boolean(entry.paymentDate)
        /* Never called "state": a delegate of the list is an Item, and every Item already has
           a property of that name - the one its state machine uses. */
        let paymentState = ""
        if (canTellPaidState && !paid) {
            let dueDate = entry.dueDate ? entry.dueDate.split("T")[0] : ""
            paymentState = dueDate ? InvoicesOpenJs.invoicesOpenStateText({
                                  'dueDate': dueDate,
                                  'daysLate': Math.max(0, InvoicesOpenJs.invoicesOpenDaysBetween(
                                                  dueDate, InvoicesOpenJs.invoicesOpenToday()))
                                     })
                                   : ""
        }

        return {
            'rowNr': entry.rowNr,
            'number': entry.number ? entry.number : "",
            'date': localeDate,
            'customer': entry.customer ? entry.customer : "",
            'amount': entry.currency ? (entry.currency.toUpperCase() + " " + localeAmount)
                                     : localeAmount,
            'paid': paid,
            'paymentState': paymentState,
            'isLate': paymentState.length > 0 && entry.dueDate &&
                      InvoicesOpenJs.invoicesOpenDaysBetween(
                          entry.dueDate.split("T")[0], InvoicesOpenJs.invoicesOpenToday()) > 0,
            'isCurrent': entry.rowNr === navRowNr,
            // Everything the entry shows, plus the object of the document, which the list has no room for.
            'search': [entry.number, localeDate, entry.customer, entry.description,
                       localeAmount].join(" ")
        }
    }

    /* The Invoices table, in a file whose Invoices table has the payment date column. */
    readonly property bool canTellPaidState: {
        if (!invoice.tabPos || invoice.tabPos.tableName !== "Invoices")
            return false
        return InvoicesOpenJs.invoicesPaymentDateColumnExists()
    }

    function openGoToDocument() {
        // Acquire focus, if a text field is in edit mode it will commit changes
        focus = true
        goToDocumentDialog.openWith(collectDocuments(), navRowNr, canTellPaidState)
    }

    /** The key under which a row is remembered - see savedDocuments and deletedRows. */
    function rowKey(rowNr) {
        let tabPos = invoice.tabPos
        if (!tabPos || !tabPos.tableName)
            return ""
        return tabPos.tableName + "|" + (tabPos.listName ? tabPos.listName : "") + "|" + rowNr
    }

    /** Carries out what the question about unsaved changes was asked for. */
    function runPendingAction() {
        let action = pendingAction
        let rowNr = pendingNavRowNr
        pendingAction = ""
        pendingNavRowNr = -1

        if (action === "new") {
            loadNewDocument()
        } else if (action === "goto" && rowNr >= 0) {
            loadDocument(rowNr)
        }
    }

    function isRowDeleted(rowNr) {
        let key = rowKey(rowNr)
        return key.length > 0 && deletedRows[key] === true
    }

    function rememberSavedDocument() {
        let tabPos = invoice.tabPos
        let key = tabPos ? rowKey(tabPos.rowNr) : ""
        if (key.length > 0 && invoice.json) {
            // A copy, not the object itself: the form goes on editing the one it holds.
            savedDocuments[key] = JSON.parse(JSON.stringify(invoice.json))
        }
    }

    /** Opens the document of the given row of the same table, as if the window had been
        opened on it. Any unsaved change has already been dealt with by goToDocument(). */
    function loadDocument(rowNr) {
        let tabPos = invoice.tabPos
        tabPos.rowNr = rowNr

        let invoiceObj = null
        let isNewDocument = false

        let saved = savedDocuments[rowKey(rowNr)]
        if (saved) {
            invoiceObj = JSON.parse(JSON.stringify(saved))
        } else {
            // Read as the extension reads it when the window is opened: a row that carries no
            // document yet gets a new one, waiting to be saved.
            invoiceObj = InvoiceJs.invoiceObjGet(tabPos)
            if (!invoiceObj) {
                invoiceObj = InvoiceJs.invoiceCreateNew(tabPos)
                isNewDocument = true
            }
        }

        invoice.setPosition(tabPos)
        invoice.setIsNew(isNewDocument)
        invoice.setInvoice(invoiceObj)
        // Unless the window is only showing documents, where nothing is ever saved.
        invoice.setIsModified(isNewDocument && !invoice.isReadOnly)
        signalPositionChanged++

        wdgInvoice.updateView()
        updateTitle()
    }

    // Data objects

    DevSettings {
        id: devSettings
    }

    AppSettings {
        id: appSettings
        devSettings: devSettings
    }

    Invoice {
        id: invoice
        onInvoiceChanged: {
            updateTitle()
        }
        onInvoiceSaved: {
            // The row of the table is now out of date - see savedDocuments.
            rememberSavedDocument()
        }
    }

    // Room the system keeps for itself on a phone: notch, status bar, gesture bar. Read from
    // the root, which the host positions: an item positioned from its own SafeArea would be a
    // binding loop.
    //
    // SafeArea needs Qt 6.9 and Banana Plus carries 6.8.6, where reading it raises a
    // ReferenceError. typeof is the one way to ask about a name that may not exist.
    readonly property bool hasSafeArea: typeof SafeArea !== "undefined"
    readonly property real safeAreaTop: hasSafeArea ? SafeArea.margins.top : 0
    readonly property real safeAreaBottom: hasSafeArea ? SafeArea.margins.bottom : 0
    readonly property real safeAreaLeft: hasSafeArea ? SafeArea.margins.left : 0
    readonly property real safeAreaRight: hasSafeArea ? SafeArea.margins.right : 0

    // Visual content

    Rectangle {
        anchors.fill: parent
        color: Stylesheet.pageColor
    }

    Rectangle { // The bar above the page
        id: headerBar

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        implicitHeight: headerLayout.implicitHeight + 2 * Stylesheet.defaultMargin + safeAreaTop
        height: implicitHeight
        color: Stylesheet.pageColor

        ColumnLayout {
            id: headerLayout

            anchors.fill: parent
            anchors.margins: Stylesheet.defaultMargin
            anchors.topMargin: Stylesheet.defaultMargin + safeAreaTop
            anchors.leftMargin: Stylesheet.defaultMargin + safeAreaLeft
            anchors.rightMargin: Stylesheet.defaultMargin + safeAreaRight
            spacing: Stylesheet.spacingTight

            RowLayout {
                Layout.fillWidth: true
                spacing: Stylesheet.spacingBase

                StyledButton {
                    id: backButton

                    quiet: true
                    visible: window.currentPage !== window.page_invoice
                    // The word is the button's own text, drawn by the content item below beside the chevron.
                    text: qsTr("Back")
                    Accessible.name: text
                    onClicked: window.currentPage = window.page_invoice

                    contentItem: RowLayout {
                        spacing: Stylesheet.spacingTight

                        StyledIcon {
                            name: "chevron-left"
                            size: Stylesheet.iconSize
                            color: Stylesheet.textColor
                            Layout.alignment: Qt.AlignVCenter
                        }

                        StyledLabel {
                            text: backButton.text
                            color: Stylesheet.textColor
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }
                }

                /* The four steps of the table, two on either side of the name of the document: the ends
                   outside, the single steps inside. Alt + Home / End and Alt + Left / Right do the same. */

                StyledButton {
                    /* The two ends are a desktop thing: on a phone the thumb is on the single step. */
                    id: firstButton
                    quiet: true
                    visible: window.currentPage === window.page_invoice && !window.compactHeader
                    enabled: window.canGoPrevious
                    Layout.minimumWidth: 40 * Stylesheet.pixelScaleRatio
                    Accessible.name: qsTr("First document")
                    toolTip: commandToolTip
                    toolTipText: Accessible.name
                    contentItem: StyledIcon {
                        name: "first"
                        size: Stylesheet.iconSize
                        color: firstButton.enabled ? Stylesheet.textColor
                                                   : Stylesheet.disabledColor
                    }
                    onClicked: window.goToFirstDocument()
                }

                StyledButton {
                    id: previousButton
                    quiet: true
                    visible: window.currentPage === window.page_invoice
                    enabled: window.canGoPrevious
                    Layout.minimumWidth: 40 * Stylesheet.pixelScaleRatio
                    Accessible.name: qsTr("Previous document")
                    toolTip: commandToolTip
                    toolTipText: Accessible.name
                    contentItem: StyledIcon {
                        name: "chevron-left"
                        size: Stylesheet.iconSize
                        color: previousButton.enabled ? Stylesheet.textColor
                                                      : Stylesheet.disabledColor
                    }
                    onClicked: window.goToPreviousDocument()
                }

                ColumnLayout { // Which document, and where it sits in the table
                    /* Only as wide as what it holds, so the two arrows sit against the name. Rounded up and
                       then a pixel more, here and below: the half pixel between what a text asks for and the
                       whole width it is given was enough to drop its last letter for an ellipsis. */
                    Layout.fillWidth: true
                    Layout.maximumWidth: Math.max(Math.ceil(titleLabel.implicitWidth) + 1,
                                                  Math.ceil(navPositionLabel.implicitWidth) + 1)
                    /* Never cut, but half the window all the same, or a long name would leave no room for
                       the commands. */
                    Layout.minimumWidth: Math.min(Math.ceil(titleLabel.implicitWidth) + 1,
                                                  window.width / 2)
                    spacing: 0

                    StyledLabel {
                        id: titleLabel
                        /* Nothing stands beside the name: every mark is outside the steps - see documentMarks. */
                        Layout.fillWidth: true
                        color: Stylesheet.textColor
                        font: Stylesheet.documentTitleFont
                        elide: Text.ElideRight
                        text: window.currentPageTitle
                    }

                    StyledLabel { // Where the document sits in the table
                        id: navPositionLabel
                        Layout.fillWidth: true
                        visible: window.currentPage === window.page_invoice
                                 && text.length > 0
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: window.navPositionText
                    }
                }

                StyledButton {
                    id: nextButton
                    quiet: true
                    visible: window.currentPage === window.page_invoice
                    enabled: window.canGoNext
                    Layout.minimumWidth: 40 * Stylesheet.pixelScaleRatio
                    Accessible.name: qsTr("Next document")
                    toolTip: commandToolTip
                    toolTipText: Accessible.name
                    contentItem: StyledIcon {
                        name: "chevron-right"
                        size: Stylesheet.iconSize
                        color: nextButton.enabled ? Stylesheet.textColor
                                                  : Stylesheet.disabledColor
                    }
                    onClicked: window.goToNextDocument()
                }

                StyledButton {
                    id: lastButton
                    quiet: true
                    // Not on a narrow window - see firstButton.
                    visible: window.currentPage === window.page_invoice && !window.compactHeader
                    enabled: window.canGoNext
                    Layout.minimumWidth: 40 * Stylesheet.pixelScaleRatio
                    Accessible.name: qsTr("Last document")
                    toolTip: commandToolTip
                    toolTipText: Accessible.name
                    contentItem: StyledIcon {
                        name: "last"
                        size: Stylesheet.iconSize
                        color: lastButton.enabled ? Stylesheet.textColor
                                                  : Stylesheet.disabledColor
                    }
                    onClicked: window.goToLastDocument()
                }

                Flow {
                    /* Every mark the document carries, outside the group of the name and the steps: a mark
                       that came and went between the name and the arrows would shift the arrows.
                    
                       A Flow and not a row: a mark carries its full width and cannot give it up, so on a
                       narrow window the second drops to the line below instead of pushing the bar wider. The
                       width is worked out from what the marks ask for: reading it back from the Flow's own
                       arrangement would feed into the arrangement again. */
                    id: documentMarks

                    Layout.leftMargin: Stylesheet.spacingBase
                    Layout.alignment: Qt.AlignVCenter
                    Layout.fillWidth: true
                    Layout.maximumWidth: contentWidth
                    spacing: Stylesheet.spacingBase

                    readonly property real contentWidth:
                            (stateMark.visible ? Math.ceil(stateMark.implicitWidth) : 0)
                            + (paymentMark.visible ? Math.ceil(paymentMark.implicitWidth) : 0)
                            + (stateMark.visible && paymentMark.visible ? spacing : 0)

                    StatePill { // What is waiting to be written to the file
                        id: stateMark
                        visible: window.currentPage === window.page_invoice
                                 && window.documentState.length > 0
                        text: window.documentState
                        tone: window.documentStateTone
                    }

                    StatePill { // How it stands with the customer - overdue, due, paid
                        id: paymentMark
                        visible: window.currentPage === window.page_invoice
                                 && window.paymentState.length > 0
                        text: window.paymentState
                        tone: window.paymentStateTone
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                RowLayout { // The commands, and the menu of what did not fit among them
                    /* One group with nothing between its parts, so the ⋮ sits against the last icon. */
                    spacing: 0

                    RowLayout { // The commands of the document
                        /* On the same line as the title: two bars above the form meant the document began a
                           third of the way down the window. The names of the icons are in the tooltip. */
                        id: toolBar

                        visible: window.currentPage === window.page_invoice && !window.compactHeader
                        spacing: 0

                        StyledToolButton {
                            iconName: "search"
                            text: qsTr("Go to document")
                            showLabel: false
                            toolTip: commandToolTip
                            enabled: window.navRowCount > 0
                            Accessible.name: text
                            onClicked: window.openGoToDocument()
                        }

                        StyledToolButton {
                            iconName: "new"
                            text: invoice.isEstimate() ? qsTr("New estimate") : qsTr("New invoice")
                            showLabel: false
                            toolTip: commandToolTip
                            enabled: !invoice.isReadOnly
                            Accessible.name: text
                            onClicked: window.newDocument()
                        }

                        StyledToolButton {
                            /* "Duplicate" and not "Copy": the clipboard's Copy is in the menu of every field, and
                               both came out as "Copia" in Italian. */
                            iconName: "copy"
                            text: qsTr("Duplicate")
                            showLabel: false
                            toolTip: commandToolTip
                            enabled: !invoice.isNewDocument
                            Accessible.name: text
                            onClicked: wdgInvoice.duplicateInvoice()
                        }

                        StyledToolButton {
                            iconName: "delete"
                            text: invoice.isEstimate() ? qsTr("Delete estimate") : qsTr("Delete invoice")
                            showLabel: false
                            toolTip: commandToolTip
                            enabled: window.canDelete
                            Accessible.name: text
                            onClicked: deleteConfirmDialog.visible = true
                        }

                        StyledToolButton {
                            iconName: "print"
                            text: qsTr("Print")
                            showLabel: false
                            toolTip: commandToolTip
                            Accessible.name: text
                            onClicked: wdgInvoice.printInvoice()
                        }
                    }

                    StyledToolButton {
                        /* What the bar does not hold, and the commands of the document where it has no room. */
                        id: menuButton
                        iconName: "more"
                        text: qsTr("More commands")
                        showLabel: false
                        toolTip: commandToolTip
                        Accessible.name: text
                        onClicked: commandsMenu.popup(menuButton, 0, menuButton.height)
                    }
                }
            }
        }
    }

    StackLayout {
        id: pageStackLayout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: headerBar.bottom
        anchors.bottom: buttonBar.top
        anchors.leftMargin: safeAreaLeft
        anchors.rightMargin: safeAreaRight

        currentIndex: window.currentPage

        WdgInvoice {
            id: wdgInvoice
            invoice: invoice
            appSettings: appSettings
            toolTip: commandToolTip
            // The list of predefined texts ends with the way to the page that holds them.
            onSettingsRequested: window.currentPage = window.page_settings
        }

        WdgSettings {
            id: wdgAppSettings
            invoice: invoice
            appSettings: appSettings
            wdgInvoice: wdgInvoice
        }

        WdgSource {
            id: wdgSource
            format: "json"
            isReadOnly: invoice.isReadOnly

            onRevertRequested: {
                wdgSource.clearError()
                text = JSON.stringify(invoice.json, null, "    ")
                isModified = false
            }

            onVisibleChanged: {
                if (visible) {
                    if (!error) {
                        text = JSON.stringify(invoice.json, null, "    ")
                    }

                } else {
                    if (isModified) {
                        try {
                            let invoiceObj = JSON.parse(text)
                            invoiceObj = JSON.parse(Banana.document.calculateInvoice(JSON.stringify(invoiceObj)));
                            invoice.json = invoiceObj
                            invoice.setIsModified(true)
                            wdgInvoice.updateView()

                        } catch (err) {
                            setError(err.message, err.lineNumber)
                            jsonErrorMessageDialog.text = err.toString()
                            jsonErrorMessageDialog.visible = true
                            error = true

                        }
                    }
                }
            }
        }

        WdgDevelopment {
            id: wdgMessages
            appSettings: appSettings
            devSettings: devSettings
            invoice: invoice
            onGoToHome: {
                window.currentPage = window.page_invoice
            }
        }

        WdgChangelog {
            text: getText()
            textFormat: TextEdit.MarkdownText
            function getText() {
                let file = Banana.IO.getLocalFile("file:script/changelog.md")
                return file.read()
            }
        }

    }

    Rectangle {
        // The bar below the page, mirroring the one above it.
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: buttonBar.top
        anchors.topMargin: -Stylesheet.defaultMargin
        anchors.bottom: parent.bottom
        color: Stylesheet.barColor

        Rectangle { // Divides the bar from the page above it
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 1
            color: Stylesheet.borderColor
        }
    }

    RowLayout { // Save and Close, and nothing else
        id: buttonBar

        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Stylesheet.defaultMargin
        anchors.bottomMargin: Stylesheet.defaultMargin + safeAreaBottom
        anchors.leftMargin: Stylesheet.defaultMargin + safeAreaLeft
        anchors.rightMargin: Stylesheet.defaultMargin + safeAreaRight

        spacing: Stylesheet.defaultMargin

        RowLayout {
            visible: window.currentPage === window.page_invoice
            Layout.minimumWidth: implicitWidth
            spacing: Stylesheet.spacingBase

            StyledLabel {
                Layout.alignment: Qt.AlignBaseline
                text: wdgInvoice.invoiceTotalLabel
            }

            StyledLabel {
                Layout.alignment: Qt.AlignBaseline
                font: Stylesheet.grandTotalFont
                color: Stylesheet.textColor
                text: wdgInvoice.invoiceTotalAmountText
            }
        }

        Item {
            Layout.fillWidth: true
        }

        StyledButton {
            /* Allowed to shrink below its label: a long translation would push the last column off
               the edge. */
            Layout.minimumWidth: 0
            text: qsTr("Save")
            primary: true
            visible: !invoice.isReadOnly && window.currentPage === window.page_invoice
            enabled: invoice.isModified
            onClicked: {
                /* Saves and stays open: the row is written to its table straight away - see
                   Invoice.save - while the file itself is saved by the user, as always. */
                // Acquire focus, if a text field is in edit mode it will commit changes
                focus = true
                if (!invoice.isReadOnly && invoice.isModified) {
                    invoice.save()
                    result = 1
                    wdgInvoice.notifySaved()
                }
            }
        }

        StyledButton {
            // Allowed to shrink below its label, and only on the document - see above.
            Layout.minimumWidth: 0
            visible: window.currentPage === window.page_invoice
            text: invoice.isModified && !invoice.isReadOnly ? qsTr("Cancel") : qsTr("Close")
            onClicked: {
                // Acquire focus, if a text field is in edit mode it will commit changes
                focus = true
                if (invoice.isModified && !invoice.isReadOnly) {
                    cancelConfirmDialog.open()
                } else {
                    closeDialog()
                }
            }
        }
    }


    /* A word about the document, on a ground of its own, beside its name. */
    component StatePill: Rectangle {
        id: pill

        property alias text: pillLabel.text

        /** "warning", "negative", "positive", "accent", or anything else for the quiet one. A
            string and not an enum: an enum declared in an inline component cannot be named from
            outside it on every Qt this runs on. */
        property string tone: "neutral"

        readonly property color toneColor:
            tone === "warning" ? Stylesheet.warningColor :
                tone === "negative" ? Stylesheet.negativeColor :
                    tone === "positive" ? Stylesheet.positiveColor :
                        tone === "accent" ? Stylesheet.accentColor :
                            Stylesheet.textColor

        readonly property color toneSurfaceColor:
            tone === "warning" ? Stylesheet.warningSurfaceColor :
                tone === "negative" ? Stylesheet.negativeSurfaceColor :
                    tone === "positive" ? Stylesheet.positiveSurfaceColor :
                        tone === "accent" ? Stylesheet.accentSurfaceColor :
                            Stylesheet.hoverColor

        implicitWidth: pillLabel.implicitWidth + 2 * Stylesheet.spacingBase
        implicitHeight: pillLabel.implicitHeight + 2 * Stylesheet.spacingTight
        radius: height / 2
        color: pill.toneSurfaceColor

        StyledLabel {
            id: pillLabel
            anchors.centerIn: parent
            font: Stylesheet.pillFont
            color: pill.toneColor
        }
    }

    StyledMenu {
        // Opening the menu takes the active focus, which commits whatever field was being edited.
        id: commandsMenu

        /* The commands of the toolbar, for the narrow screen that has no toolbar. The four steps
           of the table are in the bar above and nowhere else. */

        StyledMenuItem {
            iconName: "search"
            text: qsTr("Find document")
            visible: window.documentCommandsInMenu
            enabled: window.navRowCount > 0
            onTriggered: window.openGoToDocument()
        }

        StyledMenuItem {
            iconName: "new"
            text: invoice.isEstimate() ? qsTr("New estimate") : qsTr("New invoice")
            visible: window.documentCommandsInMenu && !invoice.isReadOnly
            onTriggered: window.newDocument()
        }

        StyledMenuItem {
            iconName: "print"
            text: qsTr("Print")
            visible: window.documentCommandsInMenu
            onTriggered: wdgInvoice.printInvoice()
        }

        StyledMenuItem {
            // Here at every width: its icon cannot be told from the one for New invoice at a glance.
            iconName: "convert"
            text: qsTr("Create invoice")
            visible: window.createInvoiceInMenu
            onTriggered: wdgInvoice.createInvoiceFromEstimate()
        }

        StyledMenuItem {
            // See the button of the same command in the bar above.
            iconName: "copy"
            text: qsTr("Duplicate")
            visible: window.documentCommandsInMenu && !invoice.isNewDocument
            onTriggered: wdgInvoice.duplicateInvoice()
        }

        /* Last and under a rule of its own: the one command in this menu that cannot be taken back. */

        StyledMenuSeparator {
            visible: window.documentCommandsInMenu && window.canDelete
        }

        StyledMenuItem {
            iconName: "delete"
            text: invoice.isEstimate() ? qsTr("Delete estimate") : qsTr("Delete invoice")
            destructive: true
            visible: window.documentCommandsInMenu && window.canDelete
            onTriggered: deleteConfirmDialog.visible = true
        }

        /* What follows is about the dialog and not about the document, so it is here on every screen. */

        StyledMenuSeparator {
            /* Only where there is something above to be separated from. */
            visible: window.documentCommandsInMenu || window.createInvoiceInMenu
        }

        StyledMenuItem {
            iconName: "settings"
            text: qsTr("Settings")
            /* Not while it is the page on screen. */
            visible: window.currentPage !== window.page_settings
            onTriggered: window.currentPage = window.page_settings
        }

        StyledMenuItem {
            iconName: "help"
            text: qsTr("Help")
            onTriggered: showHelp()
        }

        StyledMenuItem {
            text: qsTr("Source")
            // Not while it is the page on screen - see Settings above.
            visible: appSettings.isInternalVersion()
                     && window.currentPage !== window.page_source
            onTriggered: window.currentPage = window.page_source
        }

        StyledMenuItem {
            text: qsTr("Development")
            // Not while it is the page on screen - see Settings above.
            visible: appSettings.isInternalVersion()
                     && window.currentPage !== window.page_development
            onTriggered: window.currentPage = window.page_development
        }

        StyledMenuItem {
            text: qsTr("Changelog")
            // Not while it is the page on screen - see Settings above.
            visible: appSettings.isInternalVersion()
                     && window.currentPage !== window.page_changelog
            onTriggered: window.currentPage = window.page_changelog
        }
    }

    SimpleMessageDialog { // Error message dialog
        id: errorMessageDialog
        visible: false
    }

    SimpleMessageDialog { // Error message dialog
        id: jsonErrorMessageDialog
        visible: false
        onAccepted: {
            window.currentPage = window.page_source
        }
    }

    SimpleMessageDialog { // Confirm discard edit dialog
        id: cancelConfirmDialog
        /* What is lost is named here, and the document it belongs to with it: the question is
           asked while another document may well have been in mind. */
        kind: "warning"
        title: qsTr("Unsaved changes")
        text: qsTr("The changes to %1 will be lost.").arg(window.documentTitle)
        confirmText: ""
        discardText: qsTr("Don't save")
        cancelText: qsTr("Cancel")
        visible: false;
        onRejected: {
            cancelConfirmDialog.close()
        }
        onDiscarded: {
            closeDialog()
        }
    }

    SimpleMessageDialog { // Unsaved changes, on the way to another document
        /* Saving writes an operation into the DocumentChange, and that is the user's to ask for. */
        id: navConfirmDialog
        kind: "warning"
        title: qsTr("Unsaved changes")
        text: qsTr("The changes to %1 have not been saved.").arg(window.documentTitle)
        confirmText: qsTr("Save")
        discardText: qsTr("Don't save")
        cancelText: qsTr("Cancel")
        visible: false
        onAccepted: {
            invoice.save()
            window.runPendingAction()
        }
        onDiscarded: {
            // Nothing is written: the document is read again from its row.
            invoice.setIsModified(false)
            window.runPendingAction()
        }
        onRejected: {
            window.pendingAction = ""
            window.pendingNavRowNr = -1
            navConfirmDialog.close()
        }
    }

    SimpleMessageDialog { // Confirm the deletion of the open document
        id: deleteConfirmDialog
        /* Named Delete rather than Yes, which says nothing about what it is agreeing to. */
        kind: "delete"
        title: qsTr("Delete %1?").arg(window.documentTitle)
        text: qsTr("It is removed from the table when this window is closed.")
        confirmText: qsTr("Delete")
        confirmDestructive: true
        cancelText: qsTr("Cancel")
        visible: false
        onAccepted: {
            window.deleteDocument()
        }
        onRejected: {
            deleteConfirmDialog.close()
        }
    }

    DlgGoToDocument {
        id: goToDocumentDialog
        visible: false
        topY: pageStackLayout.y
        // A list to read, not a question to answer, so it is not centred like the confirmations.
        centered: wdgInvoice.compactLayout
        title: invoice.isEstimate() ? qsTr("Find estimate") : qsTr("Find invoice")

        onDocumentChosen: function(rowNr) {
            // Through the same door the arrows use, so unsaved changes are asked about as they are there.
            window.goToDocument(rowNr)
        }
    }

    DlgPixelMetrics {
        id: pixelMetricsDialog
    }

    StyledToolTip {
        /* Declared last and given a z of its own, so the bubble is painted over the form: it is
           a layer over the whole window, not a thing in the bar. */
        id: commandToolTip

        anchors.fill: parent
        z: 100
    }
}
