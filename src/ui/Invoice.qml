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

import "../base/invoice.js" as Invoice

QtObject {
    // Constants
    readonly property int type_invoice: 0
    readonly property int type_estimate: 1

    // Properties
    property var json: null
    property int type: type_invoice
    property var tabPos: null

    property bool isModified: false
    property bool isNewDocument: false
    property bool isReadOnly: false

    property bool error: false
    property string errorString: ""

    // Private properties
    property var docChange: null

    /* Which operation was added to the DocumentChange last: its kind and the row it was for.
       Saving the same document twice must replace that operation rather than add a second one,
       which for a new document would add its row twice. */
    property string docChangeLastOperationKey: ""

    /* Tells one new document from the next. */
    property int newDocumentSerial: 0

    // Signals
    signal invoiceChanged()
    signal invoiceSaved()
    signal documentDeleted()

    property int signalInvoiceChanged: 1

    // Methods

    function calculate() {
        clearError()
        Invoice.invoiceUpdateCreatorInfo(json)
        Invoice.invoiceUpdateSupplierInfo(json)

        // Calculate
        var jsonData = JSON.stringify(json)
        jsonData = Banana.document.calculateInvoice(jsonData)
        if (jsonData && jsonData.length) {
            try {
                // Update json
                json = JSON.parse(jsonData)
                setIsModified(true)
                return true
            } catch(err) {
                error = true
                errorString = err.message
            }
        }
        return false
    }

    function clearError() {
        error = false
        errorString = null
    }

    function isEstimate() {
        return type === type_estimate;
    }

    /* How a row reaches its table.

       An extension hands Banana a DocumentChange when its action ends, which for this dialog
       means when it closes: a document saved an hour ago was nowhere to be seen in the
       Invoices table until then, and the same went for a contact created here.

       So a row is written as it is saved, through Banana.document.applyDocumentChange. That
       method is in the application but not in the documentation that could be reached, so it
       is used as an offer and not as a promise: whenever it is not there or does not go
       through, the row goes into the DocumentChange exactly as before and reaches the table
       when the dialog closes. Both ways save the document; they differ in when the table
       shows it. See applyRowNow.

       The file on disk is untouched either way. Writing a row makes the document modified in
       Banana, and saving the file stays the user's own gesture. */

    /** What stopped the last attempt to write a row at once, "" when it went through. Kept
        for when this has to be looked into: a refused write is not a failed save and is not
        worth saying to the user, it only means the row is written later. */
    property string lastApplyError: ""

    /** Writes one row of one table now, instead of leaving it for the close of the dialog.
        The change is the structure DocumentChange builds - see documentchange.js - put
        together here because that class belongs to the script side and this file is QML.

        operationName is "modify", and then rowNr is the row to write, counted from 0; or
        "add", and then rowNr is the row the new one goes after, written as the sequence
        "N.1" - without it an added row does not land where it was meant to.

        cursorColumn, for an added row, is the column Banana's own cursor is moved to, as
        the DocumentChange handed back on closing used to ask for.

        True when the row was written. False means it was refused or the method is not there
        at all, and the caller must go on as before. */
    function applyRowNow(tableName, operationName, rowNr, fields, cursorColumn) {
        lastApplyError = ""
        if (!Banana.document.applyDocumentChange) {
            lastApplyError = "applyDocumentChange is not available"
            return false
        }

        let operation = { "name": operationName }
        if (operationName === "add") {
            // After the last row there is. On an empty table there is nothing to go after.
            if (rowNr >= 0)
                operation.sequence = rowNr.toString() + ".1"
        } else {
            operation.sequence = rowNr.toString()
        }

        let row = { "operation": operation }
        // A deleted row carries no fields: there is nothing left to write into it.
        if (fields)
            row.fields = fields

        let document = {
            "fileVersion": "1.0.0",
            "dataUnits": [{
                "nameXml": tableName,
                "data": {
                    "rowLists": [{ "rows": [row] }]
                }
            }]
        }

        if (cursorColumn) {
            document.cursorPosition = {
                "operation": "move",
                "tableName": tableName,
                "rowNr": rowNr + 1,
                "columnName": cursorColumn
            }
        }

        let change = {
            "format": "documentchange",
            "error": "",
            "creator": {
                "executionDate": "",
                "executionTime": "",
                "name": "ch.banana.application.invoice",
                "version": "1.0"
            },
            "data": [{ "document": document }]
        }

        try {
            // Nothing says what it gives back; a plain false is taken as a refusal.
            if (Banana.document.applyDocumentChange(change) === false) {
                lastApplyError = "refused"
                return false
            }
        } catch (err) {
            lastApplyError = err.message ? err.message : String(err)
            return false
        }

        return true
    }

    function save() {
        Invoice.invoiceUpdateCreatorInfo(invoice.json);
        Invoice.invoiceUpdateSupplierInfo(invoice.json)

        var invoiceRow = invoiceRowGet(invoice.tabPos)
        var changedRowFields = invoiceChangedFieldsGet(invoice.json, invoiceRow)
        var invoiceDataField = invoiceUpdatedInvoiceDataFieldGet(invoice.tabPos, invoice.json)
        changedRowFields["InvoiceData"] = invoiceDataField

        // What this save is about to add. Only an operation of the very same kind, for the
        // very same document, may be replaced - see docChangeLastOperationKey. A new
        // document is told apart by its serial and not by its row, which it does not have
        // yet - see newDocumentSerial.
        var operationKey = (invoiceRow ? "modify" : "add|" + newDocumentSerial) + "|" +
                invoice.tabPos.tableName + "|" +
                (invoice.tabPos.listName ? invoice.tabPos.listName : "") + "|" +
                invoice.tabPos.rowNr

        if (invoiceRow) {
            // existing invoice / estimate

            if (applyRowNow(invoice.tabPos.tableName, "modify",
                            invoice.tabPos.rowNr, changedRowFields)) {
                /* Written already, so there is nothing of this document left in the
                   DocumentChange and nothing for the next save to take back out of it. */
                docChangeLastOperationKey = ""
                setIsModified(false)
                invoiceSaved()
                return
            }

            if (docChangeLastOperationKey === operationKey)
                invoice.docChange.removeLastOperation()

            docChange.addOperationRowModify(
                        invoice.tabPos.tableName,
                        invoice.tabPos.rowNr,
                        changedRowFields);
        } else {
            // new invoice / estimate

            /* The row goes at the end of the table, which is where tabPos.rowNr already
               points: it was set to the number of rows when the document was opened - see
               DlgInvoice.loadNewDocument. So once the row is there, that same rowNr names
               it, invoiceRowGet finds it, and the next save goes through the branch above
               as a modify rather than adding the document a second time. */
            if (applyRowNow(tabPos.tableName, "add",
                            invoice.tabPos.rowNr - 1, changedRowFields, "RowId")) {
                docChangeLastOperationKey = ""
                // It is a row of the table now: the arrows and Delete may work on it.
                setIsNew(false)
                setIsModified(false)
                invoiceSaved()
                return
            }

            if (docChangeLastOperationKey === operationKey)
                docChange.removeLastOperation();

            docChange.addOperationRowAdd(tabPos.tableName, changedRowFields);
            docChange.setOperationCursorMove(
                        tabPos.tableName,
                        invoice.tabPos.rowNr,
                        "RowId");
        }

        docChangeLastOperationKey = operationKey

        setIsModified(false)
        invoiceSaved()
    }

    /* Called before a document that is not in the table yet is put on screen - a new one, a
       copy, an invoice created from an estimate - so that its save cannot be mistaken for
       the save of the previous one. See newDocumentSerial. */
    function beginNewDocument() {
        newDocumentSerial++
    }

    /** True when the row of the document deleted last left the table there and then, as
        opposed to being marked and taken out when the dialog closes. The two call for
        different things afterwards: the rows after it have moved up one in the first case
        and have not moved at all in the second - see DlgInvoice.deleteDocument. */
    property bool lastDeleteRemovedRow: false

    /* Deletes the open document: the row goes from the table now when it can, and otherwise
       is marked and taken out as the dialog closes. False when there is no row to delete -
       a document never saved.

       Taking a row out renumbers every row after it, and the dialog walks the table by row
       number: so this is the one operation that is never done both ways at once. While
       anything at all is still waiting in the DocumentChange - a write that did not go
       through - the row is marked instead, because that waiting operation names its row by
       a number that the deletion would move. */
    function deleteDocument() {
        if (!docChange || !tabPos)
            return false

        var invoiceRow = invoiceRowGet(tabPos)
        if (!invoiceRow)
            return false

        lastDeleteRemovedRow = false

        var operationKey = "delete|" + tabPos.tableName + "|" +
                (tabPos.listName ? tabPos.listName : "") + "|" + tabPos.rowNr

        // Deleting twice would mark the same row twice, and the second sequence would be
        // refused as a row that no longer exists.
        if (docChangeLastOperationKey === operationKey)
            return true

        if (docChange.isEmpty() &&
                applyRowNow(tabPos.tableName, "delete", tabPos.rowNr, null)) {
            lastDeleteRemovedRow = true
            docChangeLastOperationKey = ""
            setIsModified(false)
            documentDeleted()
            return true
        }

        docChange.addOperationRowDelete(tabPos.tableName, tabPos.rowNr)
        docChangeLastOperationKey = operationKey

        setIsModified(false)
        documentDeleted()
        return true
    }

    /* Adds a row to the Contacts table - the fields are built by contactRowFieldsGet. The
       key of the last operation is cleared afterwards: this row belongs to another table
       and must never be the one a following save replaces. */
    function addContact(fields) {
        if (!docChange || !fields)
            return false

        /* At the end of the Contacts table, as the document's own row is - see save(). The
           dialog never walks the Contacts table by row number, so nothing here has to be
           told where the row landed. */
        let contactsTable = Banana.document.table("Contacts")
        if (contactsTable && applyRowNow("Contacts", "add",
                                         contactsTable.rowCount - 1, fields)) {
            docChangeLastOperationKey = ""
            return true
        }

        docChange.addOperationRowAdd("Contacts", fields)
        docChangeLastOperationKey = ""
        return true
    }

    /* Writes over the row of a contact that is already in the Contacts table - rowNr counted
       from 0, the fields built by contactRowFieldsGet. Only the columns in fields are
       written: the rest of the row is left as it is, and no document is touched.

       False when the row could not be written at all. Unlike addContact there is no way to
       leave it for the close of the dialog: DocumentChange has no operation that modifies a
       row of another table. */
    function updateContact(rowNr, fields) {
        if (rowNr < 0 || !fields)
            return false

        if (!applyRowNow("Contacts", "modify", rowNr, fields))
            return false

        // This row belongs to another table and must never be the one a following save
        // replaces - see addContact.
        docChangeLastOperationKey = ""
        return true
    }

    function setIsNew(newDocument) {
        isNewDocument = newDocument
    }

    function setIsModified(modified) {
        isModified = modified
        invoiceChanged()
        signalInvoiceChanged++
    }

    function setIsEstimate(estimate) {
        if (estimate) {
            type = type_estimate
        } else {
            type = type_invoice
        }
    }

    function setDocumentChange(doc) {
        docChange = doc
    }

    function setInvoice(invoice) {
        json = invoice
        invoiceChanged()
        signalInvoiceChanged++
    }

    function setPosition(pos) {
        tabPos = pos
    }

    /** The table, or the row list of the table, the open document belongs to. */
    function tabPosTable() {
        if (!tabPos || !tabPos.tableName)
            return null
        let table = Banana.document.table(tabPos.tableName)
        // As invoiceRowGet() reads it: outside the base list the rows come from the list.
        if (table && tabPos.listName && tabPos.listName !== "Base")
            table = table.list(tabPos.listName)
        return table
    }

    /** How many rows that table has, and so the row number a document that is not in it yet
        takes once it is saved: a new row goes at the end - see save(). */
    function tabPosRowCount() {
        let table = tabPosTable()
        return table ? table.rowCount : 0
    }

    function setType(tp) {
        type = tp
    }

    function setVatMode(vatMode) {

        if (json && json.document_info.vat_mode !== vatMode) {
            // We will copy the unit price to the new mode (inclusive or excluve mwst)
            // The unit price will not change, but the invoice total with recalculated
            // if not the unit price is changed and from the experience this is not user friendly
            if (vatMode === "vat_excl") {
                // Copy displayed unit price to item unit price vat exlusive
                if (json.document_info.vat_mode !== "vat_excl") {
                    for (var i = 0; i < json.items.length; ++i) {
                        if (json.items[i].unit_price.amount_vat_inclusive) {
                            json.items[i].unit_price.amount_vat_exclusive = json.items[i].unit_price.amount_vat_inclusive;
                        } else if (json.items[i].unit_price.calculated_amount_vat_inclusive) {
                            json.items[i].unit_price.amount_vat_exclusive = json.items[i].unit_price.calculated_amount_vat_inclusive;
                        }

                        if (json.items[i].unit_price._vat_code) {
                            json.items[i].unit_price.vat_code = json.items[i].unit_price._vat_code
                        }
                        if (json.items[i].unit_price._vat_rate) {
                            json.items[i].unit_price.vat_rate = json.items[i].unit_price._vat_rate
                        }

                        json.items[i].unit_price.amount_vat_inclusive = null;
                        json.items[i].unit_price._vat_code = null
                        json.items[i].unit_price._vat_rate = null
                    }
                } else { // json.document_info.vat_mode === "vat_excl"
                    for (var i = 0; i < json.items.length; ++i) {
                        if (json.items[i].unit_price.amount_vat_exclusive) {
                            // Nothing to do
                        } else if (json.items[i].unit_price.calculated_amount_vat_exclusive) {
                            json.items[i].unit_price.amount_vat_exclusive = json.items[i].unit_price.calculated_amount_vat_exclusive;
                        }
                        json.items[i].unit_price.amount_vat_inclusive = null;
                     }
                }
            } else { // vatMode === "vat_none" | "vat_incl"
                // Copy displayed unit price to item unit price vat inclusive
                if (json.document_info.vat_mode === "vat_excl") {
                    // Copy unit price vat exclusive to vat inclusive
                    for (var i = 0; i < json.items.length; ++i) {
                        if (json.items[i].unit_price.amount_vat_exclusive) {
                            json.items[i].unit_price.amount_vat_inclusive = json.items[i].unit_price.amount_vat_exclusive;
                        } else if (json.items[i].unit_price.calculated_amount_vat_exclusive) {
                            json.items[i].unit_price.amount_vat_inclusive = json.items[i].unit_price.calculated_amount_vat_exclusive;
                        }
                        json.items[i].unit_price.amount_vat_exclusive = null;
                        if (vatMode === "vat_none") {
                            if (json.items[i].unit_price.vat_code) {
                                json.items[i].unit_price._vat_code = json.items[i].unit_price.vat_code
                            }
                            if (json.items[i].unit_price.vat_rate) {
                                json.items[i].unit_price._vat_rate = json.items[i].unit_price.vat_rate
                            }
                            json.items[i].unit_price.vat_code = null
                            json.items[i].unit_price.vat_rate = null
                        } else {
                            if (json.items[i].unit_price._vat_code) {
                                json.items[i].unit_price.vat_code = json.items[i].unit_price._vat_code
                            }
                            if (json.items[i].unit_price._vat_rate) {
                                json.items[i].unit_price.vat_rate = json.items[i].unit_price._vat_rate
                            }
                            json.items[i].unit_price._vat_code = null
                            json.items[i].unit_price._vat_rate = null
                        }

                    }
                } else { // json.document_info.vat_mode === "vat_none" | "vat_incl"
                     for (var i = 0; i < json.items.length; ++i) {
                        if (json.items[i].unit_price.amount_vat_inclusive) {
                            // Nothing to do
                        } else if (json.items[i].unit_price.calculated_amount_vat_inclusive) {
                            json.items[i].unit_price.amount_vat_inclusive = json.items[i].unit_price.calculated_amount_vat_inclusive;
                        }
                        json.items[i].unit_price.amount_vat_exclusive = null;
                        if (vatMode === "vat_none") {
                            if (json.items[i].unit_price.vat_code) {
                                json.items[i].unit_price._vat_code = json.items[i].unit_price.vat_code
                            }
                            if (json.items[i].unit_price.vat_rate) {
                                json.items[i].unit_price._vat_rate = json.items[i].unit_price.vat_rate
                            }
                            json.items[i].unit_price.vat_code = null
                            json.items[i].unit_price.vat_rate = null
                        } else {
                            if (json.items[i].unit_price._vat_code) {
                                json.items[i].unit_price.vat_code = json.items[i].unit_price._vat_code
                            }
                            if (json.items[i].unit_price._vat_rate) {
                                json.items[i].unit_price.vat_rate = json.items[i].unit_price._vat_rate
                            }
                            json.items[i].unit_price._vat_code = null
                            json.items[i].unit_price._vat_rate = null
                        }
                     }
                }
            }
            json.document_info.vat_mode = vatMode;
            setIsModified(true);
        }
    }

}
