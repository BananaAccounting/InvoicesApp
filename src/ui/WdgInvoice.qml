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
import Qt.labs.qmlmodels

import "."
import "./components"

import "../base/utils.js" as Utils
import "../base/invoice.js" as Invoice
import "../base/contacts.js" as Contacts
import "../base/items.js" as Items
import "../base/settings.js" as Settings
import "../base/vatcodes.js" as VatCodes

/* The form of one estimate or invoice, read from top to bottom in the order the document is
   filled in: who it is for and what it is, what it is about, what is being charged, what it
   comes to, and last the internal notes. */
Item {
    id: window

    property bool isVatModeVatNone: false
    property bool isVatModeVatInclusive : true

    required property AppSettings appSettings
    required property Invoice invoice

    /** The window's tooltip layer, handed down so that a control in this form can ask for one -
        see StyledToolTip. */
    property var toolTip: null

    /* True when the customer and the document cannot sit side by side and stack into one
       column instead. Measured on the room available, not on Screen.width, whose unit differs
       across devices. */
    readonly property bool compactLayout: columnLayout.width > 0 &&
                                          columnLayout.width < 760 * Stylesheet.pixelScaleRatio

    /* What the document comes to, shown in the window's own bar below this form: defined here
       because this is where the figures and their formatting live. */
    readonly property string invoiceTotalLabel: qsTr("Total")

    readonly property string invoiceTotalAmountText:
        (invoice.signalInvoiceChanged && invoice.json && invoice.json.document_info.currency ?
             invoice.json.document_info.currency.toLocaleUpperCase() + " " : "") +
        toLocaleNumberFormat(invoice.json ? invoice.json.billing_info.total_to_pay : "", true)

    /* One form, one view. The appearance settings are still read for the widths of the
       items table's columns, which is what the "full" view stores. */
    readonly property string currentView: appSettings.view_id_full

    /* Whether the folded groups already hold something, and should therefore start open.
       Read through signalInvoiceChanged: the json notifies nothing on its own. */

    readonly property bool hasCustomerExtraFields: {
        if (!invoice.signalInvoiceChanged || !invoice.json || !invoice.json.customer_info)
            return false
        let customer = invoice.json.customer_info
        return Boolean(customer.courtesy ||
                       customer.business_unit || customer.business_unit2 ||
                       customer.business_unit3 || customer.business_unit4 ||
                       customer.address2 || customer.address3 ||
                       customer.phone || customer.email ||
                       customer.vat_number || customer.fiscal_number)
    }

    /* The discount percentage the open document carries, in the internal format, or empty
       when it has none. One of three keys holds it, decided by the VAT mode - see
       setDocumentDiscountPercentage. */
    readonly property string documentDiscountPercentage: {
        if (!invoice.signalInvoiceChanged || !invoice.json || !invoice.json.billing_info)
            return ""
        let discount = invoice.json.billing_info.discount
        if (!discount)
            return ""
        let percentage = discount.percent ? discount.percent :
                             discount.percent_vat_inclusive ? discount.percent_vat_inclusive :
                                 discount.percent_vat_exclusive ? discount.percent_vat_exclusive : ""
        if (!percentage || Banana.SDecimal.isZero(percentage))
            return ""
        return String(percentage)
    }

    readonly property bool hasDocumentExtraFields: {
        if (!invoice.signalInvoiceChanged || !invoice.json || !invoice.json.document_info)
            return false
        let documentInfo = invoice.json.document_info
        if (documentInfo.order_number || documentInfo.order_date)
            return true
        // The additional fields are part of this group: they are fields of the document and
        // are printed together with the rest of its data.
        for (let i = 1; i <= 8; ++i) {
            if (invoiceCustomFieldGet(invoice.json, "custom_field_" + i))
                return true
        }
        return false
    }

    /** Shows a short message over the form - a document copied, deleted, a contact added. */
    /* The one way in: the five places that said what had happened used to set the two
       properties of the popup themselves, which is how one sentence came to be written
       twice. */
    function notify(message, kind) {
        notificationPopUp.show(message, kind)
    }

    /* Says that the document has been saved. Here rather than where the Save button is, so
       the two sentences are the ones this file already has translated. */
    function notifySaved() {
        notify(invoice.isEstimate() ? qsTr("Estimate saved") : qsTr("Invoice saved"))
    }

    /* The contacts created while this dialog was open, by id. A contact is normally written
       to the Contacts table as it is created - see Invoice.addContact - but that write is
       not guaranteed to go through, and when it does not the row arrives only as the dialog
       closes. Kept here so the address is at hand whichever of the two happened. */
    property var createdContacts: ({})

    /* Bumped whenever a row of the Contacts table is written from here. The address is
       compared against the contact by reading the table, and reading a table tells a binding
       nothing: without this counter the two links below stay up after the contact they would
       write has been brought into line. */
    property int signalContactsChanged: 0

    /** True when there is an address worth keeping as a contact: a name of some kind. */
    readonly property bool hasAddressToSaveAsContact: {
        if (!invoice.signalInvoiceChanged || !invoice.json || !invoice.json.customer_info)
            return false
        let customer = invoice.json.customer_info
        return Boolean(customer.business_name || customer.last_name || customer.first_name)
    }

    /* The address as it is printed: the panel shows this instead of the eight boxes it is
       typed into, which are for the document addressed to somebody who is not a contact and
       for the correction of a line. */
    /* Who the document is addressed to: the company, the person, or both. */
    readonly property string customerNameSummary: {
        if (!invoice.signalInvoiceChanged || !invoice.json || !invoice.json.customer_info)
            return ""

        let customer = invoice.json.customer_info
        let lines = []

        if (customer.business_name)
            lines.push(customer.business_name)

        let name = []
        if (customer.first_name)
            name.push(customer.first_name)
        if (customer.last_name)
            name.push(customer.last_name)
        if (name.length > 0)
            lines.push(name.join(" "))

        return lines.join("\n")
    }

    /** Where it goes: the street and the town, under the name and quieter than it. */
    readonly property string customerPlaceSummary: {
        if (!invoice.signalInvoiceChanged || !invoice.json || !invoice.json.customer_info)
            return ""

        let customer = invoice.json.customer_info
        let lines = []

        let street = []
        if (customer.address1)
            street.push(customer.address1)
        if (customer.building_number)
            street.push(customer.building_number)
        if (street.length > 0)
            lines.push(street.join(" "))

        let town = []
        if (customer.postal_code)
            town.push(customer.postal_code)
        if (customer.city)
            town.push(customer.city)
        let townLine = town.join(" ")
        if (customer.country_code)
            townLine = townLine.length > 0 ? customer.country_code + "-" + townLine
                                           : customer.country_code
        if (townLine.length > 0)
            lines.push(townLine)

        return lines.join("\n")
    }

    /** The two halves together: whether there is an address at all, which is what decides
        between showing one and opening the fields. */
    readonly property string customerAddressSummary:
        customerNameSummary.length > 0 && customerPlaceSummary.length > 0 ?
            customerNameSummary + "\n" + customerPlaceSummary
          : customerNameSummary + customerPlaceSummary

    /** True while the address is open as a set of fields. */
    property bool customerAddressEditing: false

    /* Open either because it was asked for, or because there is no address to show instead -
       a new document, where the eight empty boxes are the only thing there is.

       The second half is what the panel falls back on; the flag is what normally holds it
       open, and updateView sets it on a document that arrives without an address. Open as
       long as there is nothing to show, so that a field emptied by hand does not shut the
       panel either. */
    readonly property bool customerAddressExpanded: customerAddressEditing ||
                                                    customerAddressSummary.length === 0

    /* Whether filing this address would add anything the Contacts table does not hold.
       Compared field by field and not against a flag saying that something was typed: a
       field changed and changed back has changed nothing. */
    readonly property bool addressDiffersFromContact: {
        if (!invoice.signalInvoiceChanged || !invoice.json || !invoice.json.customer_info)
            return false
        // Read so that writing a contact from here makes this answer again - see
        // signalContactsChanged. Compared with -1 only to use the value.
        if (window.signalContactsChanged < 0)
            return false
        // Only ever asked while the fields are open, and reading the contact means reading
        // the table: not a thing to do on every change of every document.
        if (!customerAddressExpanded)
            return false

        let customer = invoice.json.customer_info
        let id = customer.number
        if (!id)
            return true

        let contact = window.createdContacts[id] ? window.createdContacts[id]
                                                 : Contacts.contactAddressGet(id)
        if (!contact)
            return true

        let fields = ["courtesy", "business_name",
                      "business_unit", "business_unit2", "business_unit3", "business_unit4",
                      "first_name", "last_name",
                      "address1", "building_number", "address2", "address3",
                      "postal_code", "city", "country_code",
                      "phone", "email", "vat_number", "fiscal_number"]

        for (let i = 0; i < fields.length; ++i) {
            let mine = customer[fields[i]] ? customer[fields[i]] : ""
            let theirs = contact[fields[i]] ? contact[fields[i]] : ""
            if (mine !== theirs)
                return true
        }

        return false
    }

    /* The row of the Contacts table this address came from, counted from 0, or -1 when the
       document is addressed to somebody who is not a contact yet. Asked only while the fields
       are open, for the same reason addressDiffersFromContact is: it reads the table. */
    readonly property int addressContactRowNr: {
        if (!invoice.signalInvoiceChanged || !invoice.json || !invoice.json.customer_info)
            return -1
        if (window.signalContactsChanged < 0)
            return -1
        if (!customerAddressExpanded)
            return -1

        let id = invoice.json.customer_info.number
        if (!id)
            return -1

        return Contacts.contactRowNrGet(id)
    }

    /** True when the address can be written back over the contact it was read from. A contact
        made here whose row has not landed yet has no row number, and so is not one of these:
        there is nothing to write over. */
    readonly property bool addressIsExistingContact: addressContactRowNr >= 0

    /* The two paragraphs, which most documents do not have: a field each stood open and empty
       on every invoice, and an empty box is read before it is passed over. */
    property bool beginTextRequested: false
    property bool endTextRequested: false

    readonly property bool hasBeginText:
        Boolean(invoice.signalInvoiceChanged && invoice.json && invoice.json.document_info &&
                invoice.json.document_info.text_begin)

    readonly property bool hasEndText:
        Boolean(invoice.signalInvoiceChanged && invoice.json && invoice.json.note &&
                invoice.json.note[0] && invoice.json.note[0].description)

    readonly property bool beginTextShown: hasBeginText || beginTextRequested
    readonly property bool endTextShown: hasEndText || endTextRequested

    /** Asks the dialog for its settings page: the texts are kept there, and the list that
        offers them ends with the way to get to them. */
    signal settingsRequested()

    /* The language of the document, which is the one the texts are chosen by - not the
       language the program is running in. */
    readonly property string documentLocale:
        invoice.signalInvoiceChanged && invoice.json && invoice.json.document_info &&
        invoice.json.document_info.locale ? invoice.json.document_info.locale : ""

    function predefinedTextsFor(target) {
        return appSettings.predefinedTexts(target, documentLocale)
    }

    /* Matched on the name and on the text itself: a text is remembered by how it begins at
       least as often as by what it was called. */
    function filterPredefinedTexts(texts, query) {
        let search = query ? query.trim().toLowerCase() : ""
        if (!search)
            return texts

        return texts.filter(function (text) {
            return text.name.toLowerCase().indexOf(search) >= 0 ||
                   text.content.toLowerCase().indexOf(search) >= 0
        })
    }

    /* Which field a chosen text is on its way to, and the text itself, while the question
       of what to do with it is on screen. */
    property string pendingTextTarget: ""
    property string pendingTextContent: ""

    /* Puts a chosen text into its field. A field with something in it already is not
       written over without asking: what is there was typed by hand, and this is one click
       away from the book. */
    function applyPredefinedText(target, content) {
        let current = target === "end" ? ivoice_notes.text : ivoice_begin_text.text
        if (current && current.trim().length > 0) {
            pendingTextTarget = target
            pendingTextContent = content
            dlgPredefinedTextConflict.open()
            return
        }
        writePredefinedText(target, content, false)
    }

    /* Written into the document and into the field both: the field reads a sub-property of
       the json, and changing one of those does not tell the binding anything. Setting the
       text is what typing into it would have done anyway. */
    function writePredefinedText(target, content, append) {
        if (target === "end") {
            let endText = append && ivoice_notes.text ? ivoice_notes.text + "\n" + content
                                                      : content
            endTextRequested = true
            ivoice_notes.text = endText
            invoice.json.note = [{ 'date': null, 'description': endText }]
        } else {
            let beginText = append && ivoice_begin_text.text ?
                                ivoice_begin_text.text + "\n" + content : content
            beginTextRequested = true
            ivoice_begin_text.text = beginText
            invoice.json.document_info.text_begin = beginText
        }
        setDocumentModified()
    }

    /** Asks for the id of the new contact; the row itself is written by onContactConfirmed
        below, once the user has confirmed it. */
    function createContactFromAddress() {
        if (invoice.isReadOnly || !invoice.json || !invoice.json.customer_info)
            return

        // Acquire focus, if a text field is in edit mode it will commit changes
        window.forceActiveFocus()

        let customerInfo = invoice.json.customer_info
        dlgNewContact.openFor(Contacts.contactsGetNextId(),
                              Contacts.contactBriefDescriptionFromCustomerInfo("", customerInfo))
    }

    /** Writes this address back over the contact it was read from. Only the Contacts table is
        touched: the documents already made out to this contact keep the address they were
        made with, which is the address they were sent with.

        The language, the currency and the discount are left alone as well. They are the terms
        agreed with the contact, and what this document happens to use is not a correction of
        them - a single invoice in another currency would otherwise change them for good. */
    function updateExistingContactFromAddress() {
        if (invoice.isReadOnly || !invoice.json || !invoice.json.customer_info)
            return

        // Acquire focus, if a text field is in edit mode it will commit changes
        window.forceActiveFocus()

        let customerInfo = invoice.json.customer_info
        let contactId = customerInfo.number
        // Read again rather than taken from the binding: the focus just moved, and a field
        // that committed on the way out may have changed the address.
        let rowNr = Contacts.contactRowNrGet(contactId)
        if (rowNr < 0)
            return

        let fields = Contacts.contactRowFieldsGet(contactId, customerInfo)
        if (!invoice.updateContact(rowNr, fields))
            return

        /* Kept here too, as a created contact is: the comparison that hides the links reads
           this first, and it is the address as it was just written. */
        createdContacts[contactId] = JSON.parse(JSON.stringify(customerInfo))

        // The list of the selector is read once from the Contacts table: a row written
        // afterwards is not read again, so the line that names this contact is corrected here.
        for (let i = 0; i < customerAddressesModel.count; ++i) {
            if (customerAddressesModel.get(i).key === contactId) {
                customerAddressesModel.setProperty(
                            i, "descr",
                            Contacts.contactBriefDescriptionFromCustomerInfo(contactId, customerInfo))
                break
            }
        }

        signalContactsChanged++
        notify(qsTr("Contact updated"))
    }

    function createInvoiceFromEstimate() {
        if (invoice.isModified) {
            invoice.save()
        }
        // This is a document of its own, not another save of the one it comes from: see
        // Invoice.newDocumentSerial.
        invoice.beginNewDocument()
        invoice.setType(invoice.type_invoice)
        invoice.json = Invoice.invoiceCreateFromEstimateObj(invoice.json)
        invoice.tabPos.tableName = "Invoices"
        // At the end of the Invoices table, which it now belongs to - see duplicateInvoice
        // for what the -1 this replaces did to a document once it was saved.
        invoice.tabPos.rowNr = invoice.tabPosRowCount()

        invoice.isNewDocument = true
        invoice.isReadOnly = false

        updateView()
        setDocumentModified()

        notify(qsTr("Invoice created"))
    }

    function duplicateInvoice() {
        if (invoice.isModified && !invoice.isReadOnly) {
            invoice.save()
        }
        // This is a document of its own, not another save of the one it was copied from:
        // see Invoice.newDocumentSerial.
        invoice.beginNewDocument()
        invoice.json = Invoice.invoiceDuplicateObj(invoice.json, invoice.tabPos)
        // Check if doc_type is invoice or estimate
        if (invoice.json.document_info.doc_type === "10")
            invoice.setType(invoice.type_invoice)
        else
            invoice.setType(invoice.type_estimate)
        if (invoice.tabPos.tableName === "Archive" || invoice.tabPos.tableName === "Templates" ||
                invoice.tabPos.tableName === "Extract") {
            invoice.tabPos.tableName = invoice.tabPos.parentTableName
                }
        /* At the end of the table it is going to be saved into - the table it is read from
           last, as the line above may have changed it. This is what loadNewDocument sets on
           a document created empty, and the row number a save adds the row at.

           It used to be -1, which names no row: the copy was written at the wrong end of the
           table, and once saved it was a row the window could not find. The arrows and the
           Delete command, which both ask what row the document stands on, stayed off on a
           document that was in the table all along. */
        invoice.tabPos.rowNr = invoice.tabPosRowCount()

        invoice.isNewDocument = true
        invoice.isReadOnly = false

        updateView()
        setDocumentModified()

        // Said with the word the command is given under - see Duplicate in DlgInvoice.
        notify(invoice.isEstimate() ? qsTr("Estimate duplicated")
                                    : qsTr("Invoice duplicated"))
    }

    function printInvoice() {
        if (appSettings.modified) {
            // We have to save the settings before printing
            // if not the changes to customs fields are not taken over
            appSettings.saveSettings()
        }

        if (invoice.isModified) {
            invoice.save()

            // The same sentence as the Save button's, through the same function.
            notifySaved()
        }

        invoiceUpdateCustomFields()

        Invoice.invoicePrint(invoice.json,invoice.tabPos.tableName);
    }

    Component.onCompleted: {
        loadLanguages()
        loadCurrencies()
        loadCustomerAddresses()
        loadItems()
        loadTaxRates()
        invoiceItemsTable.updateColDescrWidth()
    }

    /* "Add initial text", "Add final text": a plus and a word, written like everything else in
       this dialog that does something. */
    component AddTextLink: Item {
        id: addLink

        property string label: ""

        /** The mark in front of the word: a plus for what it adds, a book for what it
            takes from the texts kept in the settings. */
        property string iconName: "plus"

        signal activated()

        implicitWidth: addLinkRow.implicitWidth
        implicitHeight: addLinkRow.implicitHeight

        Accessible.role: Accessible.Button
        Accessible.name: addLink.label

        /* Out of reach when there is nothing for it to do - see restoreLink: a command that
           is there and does nothing reads as a command that is broken. */
        readonly property color contentColor: !addLink.enabled ? Stylesheet.disabledColor
                                            : addLinkArea.containsMouse ?
                                                  Stylesheet.accentColorHover
                                                : Stylesheet.accentColor

        RowLayout {
            id: addLinkRow

            anchors.fill: parent
            spacing: Stylesheet.spacingTight

            StyledIcon {
                name: addLink.iconName
                size: Stylesheet.iconSizeSmall
                color: addLink.contentColor
                Layout.alignment: Qt.AlignVCenter
            }

            StyledLabel {
                text: addLink.label
                color: addLink.contentColor
                font: Stylesheet.scaledFont(1.0, Font.DemiBold)
                Layout.alignment: Qt.AlignVCenter
            }
        }

        MouseArea {
            id: addLinkArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: addLink.activated()
        }
    }

    /* The list of texts kept for one field, opened from the book beside its label.

       A Popup and not a StyledMenu: a menu is a list of commands and cannot hold a field to
       type in, and this list is searched once there are more than a handful of texts in it.
       It borrows the menu's card and its measurements so the two look like one thing. */
    component PredefinedTextMenu: Popup {
        id: textMenu

        /** Which field this list belongs to: "begin" or "end". A text written for one is
            never offered for the other. */
        property string target: "begin"

        signal chosen(string content)
        signal manageRequested()

        readonly property var texts: window.predefinedTextsFor(target)

        // Searched only when the list is long enough to be worth searching: a field over
        // three entries is furniture.
        readonly property bool searchable: texts.length > 6

        readonly property var shownTexts: window.filterPredefinedTexts(texts, searchField.text)

        readonly property real rowHeight: Stylesheet.popupItemHeight

        implicitWidth: 280 * Stylesheet.pixelScaleRatio
        // Never wider than the window it opens in, which on a phone is narrower than that.
        width: Math.min(implicitWidth, window.width - 2 * Stylesheet.defaultMargin)

        padding: Stylesheet.popupPadding
        modal: false
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

        background: StyledPopupBackground { }

        // A child is not measured by the popup it is declared in: without these two the
        // card draws at nothing and the list hangs outside it.
        contentWidth: availableWidth
        contentHeight: menuColumn.implicitHeight

        onAboutToShow: searchField.text = ""

        onOpened: {
            if (searchable)
                searchField.forceActiveFocus()
        }

        ColumnLayout {
            id: menuColumn

            width: textMenu.availableWidth
            spacing: Stylesheet.spacingTight

            StyledTextField {
                id: searchField

                visible: textMenu.searchable
                filled: true
                placeholderText: qsTr("Search text...")
                Layout.fillWidth: true
                Layout.bottomMargin: Stylesheet.spacingTight
            }

            StyledLabel {
                // Nothing to offer: said plainly, rather than an empty card that looks broken.
                visible: textMenu.shownTexts.length === 0
                Layout.fillWidth: true
                Layout.margins: Stylesheet.popupItemPadding
                wrapMode: Text.Wrap
                color: Stylesheet.labelColor
                text: textMenu.texts.length === 0 ? qsTr("No predefined text yet.")
                                                  : qsTr("No text matches the search.")
            }

            ListView {
                id: textList

                visible: textMenu.shownTexts.length > 0
                clip: true
                model: textMenu.shownTexts
                Layout.fillWidth: true
                // Five entries and then it scrolls, so a long list never grows past the
                // window it is opening in front of.
                Layout.preferredHeight: Math.min(contentHeight, 5 * textMenu.rowHeight)

                ScrollIndicator.vertical: ScrollIndicator { }

                delegate: Item {
                    id: textRow

                    required property var modelData

                    width: ListView.view.width
                    height: textMenu.rowHeight

                    Rectangle {
                        anchors.fill: parent
                        radius: Stylesheet.cornerRadiusSmall
                        color: rowArea.containsMouse ? Stylesheet.popupHoverColor : "transparent"
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Stylesheet.popupItemPadding
                        anchors.rightMargin: Stylesheet.popupItemPadding
                        spacing: Stylesheet.spacingTight

                        StyledLabel {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                            text: textRow.modelData.name
                        }

                        StyledLabel {
                            /* The one proposed first for this language and field. Said in a
                               word rather than with a tick: a tick here would read as "this
                               is the text the document already has". */
                            visible: Boolean(textRow.modelData.is_default)
                            font: Stylesheet.pillFont
                            color: Stylesheet.labelColor
                            text: qsTr("default")
                        }
                    }

                    MouseArea {
                        id: rowArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            textMenu.close()
                            textMenu.chosen(textRow.modelData.content)
                        }
                    }
                }
            }

            StyledMenuSeparator {
                Layout.fillWidth: true
            }

            Item {
                id: manageRow

                Layout.fillWidth: true
                implicitHeight: textMenu.rowHeight

                Rectangle {
                    anchors.fill: parent
                    radius: Stylesheet.cornerRadiusSmall
                    color: manageArea.containsMouse ? Stylesheet.popupHoverColor : "transparent"
                }

                StyledLabel {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Stylesheet.popupItemPadding
                    anchors.rightMargin: Stylesheet.popupItemPadding
                    elide: Text.ElideRight
                    color: Stylesheet.accentColor
                    text: qsTr("Manage predefined texts")
                }

                MouseArea {
                    id: manageArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        textMenu.close()
                        textMenu.manageRequested()
                    }
                }
            }
        }
    }

    component ColumnsMenu: Popup {
        /* Which columns of the items table are on screen. A popup with checkboxes rather than
           a Menu: a menu item closes the menu it is in, and this is a list to go down ticking
           and unticking - closing after every one would make showing three columns three
           trips. Not a dialog either: it changes the table under it, and a dialog would be in
           the way of the one thing the user is looking at. */
        id: columnsMenu

        implicitWidth: 240 * Stylesheet.pixelScaleRatio
        // Never wider than the window it opens in, which on a phone is narrower than that.
        width: Math.min(implicitWidth, window.width - 2 * Stylesheet.defaultMargin)

        padding: Stylesheet.popupPadding
        modal: false
        focus: true
        /* Outside the list and not outside its parent: its parent is the whole form now, and
           a press on the form is a press outside this. */
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        background: StyledPopupBackground { }

        // A child is not measured by the popup it is declared in - see PredefinedTextMenu.
        contentWidth: availableWidth
        contentHeight: columnsColumn.implicitHeight

        /** How much room the list of columns may take: everything the window has, less the
            line that names the list, the one that restores the columns, and a margin top and
            bottom. On a phone the window is short and the list scrolls; on a desktop there is
            room for all of it and nothing scrolls. */
        readonly property real listRoom: Math.max(2 * Stylesheet.popupItemHeight,
                                                  window.height
                                                  - 2 * Stylesheet.defaultMargin
                                                  - 2 * padding
                                                  - columnsTitle.implicitHeight
                                                  - restoreLink.implicitHeight
                                                  - 4 * Stylesheet.spacingTight)

        /** Put under the word that opened it, and inside the window whatever happens: worked
            out when it opens rather than bound, since where an item sits on screen is not a
            property that tells anybody when it changes. */
        function placeNear(anchorItem) {
            if (!anchorItem)
                return

            let margin = Stylesheet.defaultMargin
            let corner = anchorItem.mapToItem(window, 0, anchorItem.height)

            // Its trailing edge under the command's, and never off either side.
            let wantedX = corner.x + anchorItem.width - width
            x = Math.max(margin, Math.min(wantedX, window.width - width - margin))

            /* Under the command while there is room for the whole list under it; otherwise as
               far down as it can go and still be read to the end. */
            let wantedY = corner.y + Stylesheet.spacingTight
            if (wantedY + height > window.height - margin)
                wantedY = window.height - margin - height
            y = Math.max(margin, wantedY)
        }

        /** The list is read from the settings when the menu opens, and again whenever one of
            its own boxes writes to them. A plain object in the settings notifies nobody. */
        property var entries: []

        function reload() {
            entries = window.itemColumnEntries()
        }

        onAboutToShow: {
            reload()
            /* The list is measured before it is placed: where it goes depends on how tall it
               turned out to be. */
            placeNear(columnsAction)
        }

        Connections {
            /* The window is resized, or the form reflows into one column: the menu is placed
               again, since the command it hangs from has moved. */
            target: window
            function onWidthChanged() {
                if (columnsMenu.opened)
                    columnsMenu.placeNear(columnsMenu.columnsAction)
            }
            function onHeightChanged() {
                if (columnsMenu.opened)
                    columnsMenu.placeNear(columnsMenu.columnsAction)
            }
        }

        /* Placed again once it is open and once more whenever it changes height: how tall the
           list turned out to be is settled by the view after the model is handed to it, and a
           menu placed from the height it had a moment ago hangs over the bottom edge. */
        onOpened: placeNear(columnsAction)
        onHeightChanged: if (visible) placeNear(columnsAction)

        Connections {
            /* Scrolled away from, it is closed rather than left hanging over a table that has
               moved out from under it. */
            target: scrollView.contentItem
            function onContentYChanged() {
                if (columnsMenu.opened)
                    columnsMenu.close()
            }
        }

        onClosed: {
            /* Esc, or a click outside: the keyboard goes back to the word that opened this,
               and not to whatever cell happened to have it before. */
            if (columnsAction)
                columnsAction.forceActiveFocus()
        }

        /** The item the keyboard is handed back to when the menu closes. */
        property Item columnsAction: null

        ColumnLayout {
            id: columnsColumn

            width: columnsMenu.availableWidth
            spacing: 0

            StyledLabel {
                id: columnsTitle

                /* The list says what it is before it is read down: without the line, a column
                   of ticked words beside the table could be taken for the table's own. */
                text: qsTr("Visible columns")
                font: Stylesheet.cardTitleFont
                // The name of a list, not one of its lines: quieter than what it names.
                color: Stylesheet.labelColor
                Layout.fillWidth: true
                Layout.leftMargin: Stylesheet.popupItemPadding
                Layout.rightMargin: Stylesheet.popupItemPadding
                Layout.topMargin: Stylesheet.spacingTight
                Layout.bottomMargin: Stylesheet.spacingTight
            }

            ListView {
                /* A view and not a row of boxes one under the other: on a phone the window is
                   not as tall as the list, and the end of it was drawn below the bottom edge
                   where it could not be reached. */
                id: columnsList

                model: columnsMenu.entries
                clip: true
                interactive: contentHeight > height
                currentIndex: -1

                Layout.fillWidth: true
                Layout.leftMargin: Stylesheet.popupItemPadding
                Layout.preferredHeight: Math.min(contentHeight, columnsMenu.listRoom)

                ScrollIndicator.vertical: ScrollIndicator { }

                delegate: StyledCheckBox {
                    id: columnsEntry

                    required property var modelData

                    width: columnsList.width - leftPadding
                    text: modelData.title
                    checked: modelData.shown
                    // A line of a list - see StyledCheckBox.menuIndicator.
                    menuIndicator: true
                    /* A column the document cannot be read without is in the list, ticked and
                       out of reach: the list is the table, and one that showed only what can
                       be put away would read as the whole of it. */
                    enabled: modelData.canHide

                    onToggled: {
                        window.setItemColumnWanted(modelData.id, checked)
                        columnsMenu.reload()
                    }

                    StyledIcon {
                        /* Why that line cannot be changed, at the end of it: a box that is
                           ticked and does not answer says nothing by itself. */
                        visible: columnsEntry.shownAsFixed
                        name: "lock"
                        size: Stylesheet.iconSizeSmall
                        color: Stylesheet.disabledColor
                        anchors.right: parent.right
                        anchors.rightMargin: Stylesheet.spacingBase
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            StyledMenuSeparator {
                Layout.fillWidth: true
            }

            AddTextLink {
                id: restoreLink

                label: qsTr("Restore columns")
                // What it does: set again what was set to begin with, not tick everything.
                iconName: "rotate-ccw"
                // Nothing to restore, nothing to press - see AddTextLink.contentColor.
                enabled: !window.itemColumnsAtDefaults()
                Layout.fillWidth: true
                Layout.topMargin: Stylesheet.spacingTight
                Layout.leftMargin: Stylesheet.popupItemPadding
                Layout.bottomMargin: Stylesheet.spacingTight

                onActivated: {
                    window.restoreItemColumns()
                    columnsMenu.reload()
                }
            }
        }
    }

    TableModel {
        id: invoiceItemsModel

        TableModelColumn { display: "row"}
        TableModelColumn { display: "item_type"}
        TableModelColumn { display: "number"}
        TableModelColumn { display: "date"}
        TableModelColumn { display: "description"}
        TableModelColumn { display: "quantity"}
        TableModelColumn { display: "mesure_unit"}
        TableModelColumn { display: "price"}
        TableModelColumn { display: "discount"}
        TableModelColumn { display: "total"}
        TableModelColumn { display: "vat_code"}

        rows: [
            {
                "row": "",
                "item_type": "",
                "number": "",
                "date": "",
                "description": "",
                "quantity": "",
                "mesure_unit": "",
                "price": "",
                "discount": "",
                "total": "",
                "vat_code": ""
            },
        ]

        property var headers: [
            {
                'id': 'invoice_item_column_row_number',
                'align': Text.AlignLeft,
                'role':  'row',
                'title': qsTr("#"),
                'visible': true,
                'width': 30
            },
            {
                'id': 'invoice_item_column_type',
                'align': Text.AlignLeft,
                'role':  'item_type',
                'title': qsTr("Type"),
                'visible': true,
                'width': 80
            },
            {
                'id': 'invoice_item_column_number',
                'align': Text.AlignLeft,
                'role':  'number',
                'title': qsTr("Item"),
                'visible': true,
                'width': 80
            },
            {
                'id': 'invoice_item_column_date',
                'align': Text.AlignLeft,
                'role':  'date',
                'title': qsTr("Date"),
                'visible': true,
                'width': 80
            },
            {
                'id': 'invoice_item_column_description',
                'align': Text.AlignLeft,
                'role':  'description',
                'title': qsTr("Description"),
                'visible': true,
                'width': 220
            },
            {
                'id': 'invoice_item_column_quantity',
                'align': Text.AlignRight,
                'role':  'quantity',
                'title': qsTr("Qty"),
                'visible': true,
                'width': 65
            },
            {
                'id': 'invoice_item_column_unit',
                'align': Text.AlignRight,
                'role':  'mesure_unit',
                'title': qsTr("Unit"),
                'visible': true,
                'width': 45
            },
            {
                'id': 'invoice_item_column_price',
                'align': Text.AlignRight,
                'role':  'price',
                'title': qsTr("Price"), // TODO: isVatModeVatNone ? qsTr("Price") : isVatModeVatInclusive ? qsTr("Price incl.") : qsTr("Price excl."),
                'visible': true,
                'width': 80
            },
            {
                'id': 'invoice_item_column_discount',
                'align': Text.AlignRight,
                'role':  'discount',
                'title': qsTr("Discount"),
                'visible': true,
                'width': 65
            },
            {
                'id': 'invoice_item_column_total',
                'align': Text.AlignRight,
                'role':  'total',
                'title': qsTr("Total"),
                'visible': true,
                'width': 85
            },
            {
                'id': 'invoice_item_column_vat',
                'align': Text.AlignRight,
                'role':  'vat_code',
                'title': qsTr("VAT"),
                'visible': true,
                'width': 60
            }
        ]

        }

    VatModesModel {
        id: vatModesModel
    }

    InvoiceItemTypesModel {

        id: invoiceItemTypesModel
    }

    ListModel {
        id: taxRatesModel
    }

    ListModel {
        id: customerAddressesModel
    }

    ListModel {
        id: itemsModel
    }

    ListModel {
        id: languagesModel
    }

    ListModel {
        id: currenciesModel
    }

    ColumnLayout { // The form: one scrolling page
        /* A locked document says so in the mark beside its name in the bar above - see
           StatePill in DlgInvoice. It used to say it here too, in a banner across the whole
           width of the form, which took a line of the page away on every read only
           document to repeat what the mark already carries. */
        anchors.fill: parent
        anchors.margins: Stylesheet.defaultMargin
        spacing: Stylesheet.defaultMargin

        // Hack for qt6, to resolve overlapping items after dialog load
        visible: appSettings.loaded

        ScrollView { // The page
            id: scrollView
            clip: true

            /* Only where there is something to scroll: a short document on a tall window had
               a full-height bar beside it saying there was nowhere to go. */
            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            /* The room the bar takes, and none when it is not there. Taking it away widens the
               form, which can only make the page shorter - never tall enough to call the bar
               back - so the two settle at once instead of chasing each other. */
            readonly property real scrollBarWidth: ScrollBar.vertical.visible ?
                                                       ScrollBar.vertical.width : 0

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: columnLayout.height

            // The page never scrolls sideways: left unset, a ScrollView takes its content
            // width from its child, and one element wider than the screen drags the whole
            // form. The trade: such an element is cut off instead. The table scrolls itself.
            contentWidth: availableWidth - scrollBarWidth

            ColumnLayout {
                /* The form stops growing past a point and the margins grow instead, the way a
                   page does. */
                id: columnLayout

                readonly property real maximumPageWidth: 1200 * Stylesheet.pixelScaleRatio
                readonly property real availablePageWidth:
                    scrollView.availableWidth - scrollView.scrollBarWidth - Stylesheet.defaultMargin

                width: Math.min(maximumPageWidth, availablePageWidth)
                // Centred in what is left, so the margins are even on both sides.
                x: Math.max(0, (availablePageWidth - width) / 2)

                spacing: Stylesheet.defaultMargin

                GridLayout { // Who the document is for, and what it is
                    // Side by side while there is room for both, stacked otherwise, so a
                    // narrow screen never has to scroll sideways to reach the address.
                    columns: window.compactLayout ? 1 : 2
                    columnSpacing: Stylesheet.defaultMargin
                    rowSpacing: Stylesheet.defaultMargin

                    // Without this the grid takes the width of its content and the cards have
                    // nothing to fill against.
                    Layout.fillWidth: true

                    StyledCard { // The customer the document is addressed to
                        id: customerCard

                        iconName: "person"
                        title: qsTr("Customer")

                        /* The one control that opens and closes the address, in the title line
                           where it costs the panel nothing and stays in one place - it used to
                           be two links in two different rows, one beside the address and one
                           beside the word "Indirizzo", so the thing that closed the fields was
                           never where the thing that opened them had been. */
                        actionText: window.customerAddressSummary.length === 0 ? "" :
                                        window.customerAddressExpanded ? qsTr("Done")
                                                                       : qsTr("Edit")
                        // A pencil to open, a tick to close: the word says which, the
                        // drawing is what is found first in a line of text.
                        actionIconName: window.customerAddressExpanded ? "check" : "pencil"
                        onActionTriggered: {
                            /* The field being typed in writes what is in it when it loses the
                               focus, and a field that is hidden first never loses it: the last
                               thing typed would be dropped. */
                            window.forceActiveFocus()
                            window.customerAddressEditing = !window.customerAddressEditing
                        }
                        /* Both panels of this row are as tall as the taller, and the shorter
                           carries the difference as empty card under its last row - never
                           inside it, which would leave a gap in the middle. */
                        Layout.fillHeight: !window.compactLayout
                        Layout.fillWidth: true

                        RowLayout {
                            // The contact this document is addressed to, and the button that
                            // keeps the address below as a new contact.
                            Layout.fillWidth: true
                            Layout.bottomMargin: Stylesheet.spacingBase
                            spacing: Stylesheet.spacingTight

                            StyledKeyDescrComboBox {
                                id: address_customer_selector
                                filled: true
                                Layout.fillWidth: true
                                /* No minimum: the list opens exactly as wide as the field,
                                   which here is the whole panel. */
                                popupAlign: Qt.AlignRight

                                enabled: !invoice.isReadOnly
                                editable: true
                                model: customerAddressesModel
                                textRole: "descr"
                                filterEnabled: true
                                displayTextIncludesKey: true

                                Connections {
                                    target: invoice
                                    function onInvoiceChanged() {
                                        address_customer_selector.setCurrentKey(
                                                    invoice.json && invoice.json.customer_info.number ?
                                                        invoice.json.customer_info.number : ""
                                                    )
                                    }
                                }

                                onCurrentKeySet: function(key, isExistingKey) {
                                    if (isExistingKey) {
                                        var contactId = key
                                        /* Read from what was typed rather than from the
                                           Contacts table: a contact created here is usually
                                           in the table already, but when its row could not be
                                           written yet the table would hand back an empty
                                           address and wipe the one it was made from. */
                                        if (window.createdContacts[contactId]) {
                                            invoice.json.customer_info =
                                                    JSON.parse(JSON.stringify(window.createdContacts[contactId]))
                                            invoice.json.customer_info.number = contactId
                                            updateViewAddress()
                                        } else {
                                            invoice.json.customer_info = Contacts.contactAddressGet(contactId)
                                            invoice.json.customer_info.number = contactId
                                            setDocumentLocale(Contacts.contactLocaleGet(contactId))
                                            setDocumentCurrency(Contacts.contactCurrencyGet(contactId))
                                            setDocumentDueDate(Contacts.contactPaymentTermInDaysGet(contactId))
                                            setDocumentDiscountPercentage(Contacts.contactDiscountPercentageGet(contactId))
                                            invoice_due_date.update()
                                            updateViewAddress()
                                        }
                                        /* The whole address has just been replaced by the
                                           contact's: what is wanted now is to see it, not the
                                           boxes it went into. Unless the line chosen is the
                                           empty one at the top of the list, which leaves
                                           nothing to show and everything to type - decided
                                           here as updateView decides it on a document that
                                           arrives without an address.

                                           The document is marked first: the summary is read
                                           from it, and a binding that has not been told
                                           anything still holds the address of a moment ago. */
                                        setDocumentModified()
                                        window.customerAddressEditing =
                                                window.customerAddressSummary.length === 0
                                    } else {
                                        invoice.json.customer_info.number = ""
                                    }
                                    setDocumentModified()
                                }
                            }

                        }

                        StyledLabel {
                            /* The address as it is printed, which is what the panel shows
                               while there is nothing to correct: the eight boxes are what it
                               is typed into, not what it is. */
                            id: addressSummary

                            visible: !window.customerAddressExpanded
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            color: Stylesheet.textColor
                            font: Stylesheet.scaledFont(1.0, Font.DemiBold)
                            wrapMode: Text.WordWrap
                            text: window.customerNameSummary
                        }

                        StyledLabel {
                            id: placeSummary

                            visible: !window.customerAddressExpanded && text.length > 0
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            color: Stylesheet.labelColor
                            wrapMode: Text.WordWrap
                            text: window.customerPlaceSummary
                        }

                        /* No "Address" heading over the fields. */

                        StyledTextField {
                            id: address_business_name
                            visible: window.customerAddressExpanded
                            filled: true
                            Layout.fillWidth: true
                            readOnly: invoice.isReadOnly
                            placeholderText: qsTr("Business name")
                            onEditingFinished: {
                                if (modified) {
                                    invoice.json.customer_info.business_name = text
                                    setDocumentModified()
                                }
                            }
                        }

                        RowLayout {
                            // Must be able to shrink with the card: without this the row keeps
                            // the sum of its fields, which scales with pixelScaleRatio and
                            // overflows a narrow screen.
                            visible: window.customerAddressExpanded
                            Layout.fillWidth: true
                            spacing: Stylesheet.spacingTight

                            StyledTextField {
                                id: address_first_name
                                filled: true
                                Layout.fillWidth: true
                                Layout.minimumWidth: 60 * Stylesheet.pixelScaleRatio
                                readOnly: invoice.isReadOnly
                                placeholderText: qsTr("First name")
                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.first_name = text
                                        setDocumentModified()
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_last_name
                                filled: true
                                Layout.fillWidth: true
                                Layout.minimumWidth: 60 * Stylesheet.pixelScaleRatio
                                readOnly: invoice.isReadOnly
                                placeholderText: qsTr("Last name")
                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.last_name = text
                                        setDocumentModified()
                                    }
                                }
                            }
                        }

                        RowLayout {
                            visible: window.customerAddressExpanded
                            Layout.fillWidth: true
                            spacing: Stylesheet.spacingTight

                            StyledTextField {
                                id: address_address1
                                filled: true
                                Layout.fillWidth: true
                                Layout.minimumWidth: 80 * Stylesheet.pixelScaleRatio
                                readOnly: invoice.isReadOnly
                                placeholderText: qsTr("Street")
                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.address1 = text
                                        setDocumentModified()
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_building_number
                                filled: true
                                Layout.preferredWidth: 70 * Stylesheet.pixelScaleRatio
                                readOnly: invoice.isReadOnly
                                placeholderText: qsTr("Nr")
                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.building_number = text
                                        setDocumentModified()
                                    }
                                }
                            }
                        }

                        RowLayout {
                            visible: window.customerAddressExpanded
                            Layout.fillWidth: true
                            spacing: Stylesheet.spacingTight

                            StyledTextField {
                                id: address_country_code
                                filled: true
                                Layout.preferredWidth: 46 * Stylesheet.pixelScaleRatio
                                placeholderText: qsTr("CC")
                                //NB.: disable tooltips because crashing the app when closing the dialog
                                //ToolTip.visible: hovered
                                //ToolTip.text: qsTr("Country code")
                                readOnly: invoice.isReadOnly

                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.country_code = text
                                        setDocumentModified()
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_postal_code
                                filled: true
                                Layout.preferredWidth: 70 * Stylesheet.pixelScaleRatio
                                placeholderText: qsTr("Zip")
                                //NB.: disable tooltips because crashing the app when closing the dialog
                                //ToolTip.visible: hovered
                                //ToolTip.text: qsTr("Postal code")
                                readOnly: invoice.isReadOnly

                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.postal_code = text
                                        setDocumentModified()
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_city
                                filled: true
                                Layout.fillWidth: true
                                Layout.minimumWidth: 80 * Stylesheet.pixelScaleRatio
                                placeholderText: qsTr("City")
                                readOnly: invoice.isReadOnly
                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.city = text
                                        setDocumentModified()
                                    }
                                }
                            }
                        }

                        /* What to do with an address that is not the one the Contacts table
                           holds: correct the contact, or file this as one more contact. Both
                           are offered on a document addressed to a contact, and the choice is
                           left to the user - the same typing is a corrected address on one
                           document and a second address of the same company on another. */
                        /* A Flow and not a row, as under the texts: a row keeps both commands
                           on one line whatever it costs, and a command carries its full width
                           and cannot give it up - on a phone, with both of them there, the two
                           pushed the panel wider than the window and took the fields and the
                           Done beside the title out of line with it. Here the second drops to
                           the line below instead. */
                        Flow {
                            id: contactLinks

                            visible: window.customerAddressExpanded && !invoice.isReadOnly
                                     && window.hasAddressToSaveAsContact
                                     && window.addressDiffersFromContact
                            Layout.topMargin: Stylesheet.spacingTight
                            Layout.fillWidth: true
                            spacing: Stylesheet.spacingBase

                            AddTextLink {
                                /* Writes the address over the contact it came from. Not there
                                   on a document addressed to somebody who is not a contact:
                                   there would be nothing to write over. */
                                visible: window.addressIsExistingContact
                                iconName: "pencil"
                                label: qsTr("Update existing contact")
                                onActivated: window.updateExistingContactFromAddress()
                            }

                            AddTextLink {
                                // Somebody with a cross: this address becomes one more of
                                // them in the Contacts table.
                                iconName: "person-plus"
                                label: qsTr("Save as new contact")
                                onActivated: window.createContactFromAddress()
                            }
                        }

                        /* No line here saying that these fields change the document and not
                           the contact. */

                        RowLayout {
                            /* The discount agreed with the contact and copied onto the
                               document when it is picked - see setDocumentDiscountPercentage.
                               Said here because this is where it comes from; the figure lives
                               in the totals. Worth saying at all because picking a contact is
                               the one way a discount reaches the document without being typed,
                               and the totals are a long way down on a phone.

                               A note and not a command: it reports what the document carries,
                               while the two lines above it change something. Dressed as they
                               are it read as a third command - the more so since they stack on
                               a narrow window - so it is quiet text instead, held off them by
                               a line of air. */
                            visible: window.documentDiscountPercentage.length > 0
                            Layout.fillWidth: true
                            Layout.topMargin: Stylesheet.spacingBase
                            spacing: Stylesheet.spacingTight

                            StyledIcon {
                                name: "tag"
                                color: Stylesheet.mutedTextColor
                                size: Stylesheet.iconSizeSmall
                                Layout.alignment: Qt.AlignVCenter
                            }

                            StyledLabel {
                                /* The click is kept: the figure itself lives in the totals and
                                   this takes you to it. A shortcut for whoever finds it -
                                   hence the hand and the lift under the pointer - not a thing
                                   the line announces about itself. */
                                id: discountLink

                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                color: discountLinkArea.containsMouse ? Stylesheet.labelColor
                                                                      : Stylesheet.mutedTextColor
                                font: Stylesheet.scaledFont(1.0, Font.Normal)
                                text: qsTr("Customer discount %1%").arg(
                                          Banana.Converter.toLocaleNumberFormat(
                                              window.documentDiscountPercentage))

                                MouseArea {
                                    id: discountLinkArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        scrollIntoView(discount_amount)
                                        discount_amount.forceActiveFocus()
                                    }
                                }
                            }
                        }

                        StyledCard { // The rest of the address
                            /* Folded away, not taken away: most documents need none of these,
                               and the ones that do open the group by themselves. */
                            id: customerExtraGroup

                            // Part of the address, so it follows it: offering "More customer
                            // fields" under an address shown as four lines of text says that
                            // there are fields somewhere, without saying where.
                            visible: window.customerAddressExpanded
                            plain: true
                            collapsible: true
                            expanded: window.hasCustomerExtraFields
                            title: qsTr("More customer fields")
                            Layout.fillWidth: true
                            Layout.topMargin: Stylesheet.spacingBase

                            StyledTextField {
                                /* "Egregio signore", and almost always nothing. */
                                id: address_courtesy
                                filled: true
                                Layout.fillWidth: true
                                readOnly: invoice.isReadOnly
                                placeholderText: qsTr("Prefix")
                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.courtesy = text
                                        setDocumentModified()
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_business_unit
                                filled: true
                                Layout.fillWidth: true
                                readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_address_business_unit")
                                placeholderText: qsTr("Business unit")
                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.business_unit = text
                                        setDocumentModified()
                                    }
                                }
                                onPressed: {
                                    if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_address_business_unit")) {
                                        dlgLicense.visible = true
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_business_unit_2
                                filled: true
                                Layout.fillWidth: true
                                readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_address_business_unit_2")
                                placeholderText: qsTr("Business unit 2")
                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.business_unit2 = text
                                        setDocumentModified()
                                    }
                                }
                                onPressed: {
                                    if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_address_business_unit_2")) {
                                        dlgLicense.visible = true
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_business_unit_3
                                filled: true
                                Layout.fillWidth: true
                                readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_address_business_unit_3")
                                placeholderText: qsTr("Business unit 3")
                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.business_unit3 = text
                                        setDocumentModified()
                                    }
                                }
                                onPressed: {
                                    if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_address_business_unit_3")) {
                                        dlgLicense.visible = true
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_business_unit_4
                                filled: true
                                Layout.fillWidth: true
                                readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_address_business_unit_4")
                                placeholderText: qsTr("Business unit 4")
                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.business_unit4 = text
                                        setDocumentModified()
                                    }
                                }
                                onPressed: {
                                    if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_address_business_unit_4")) {
                                        dlgLicense.visible = true
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_address2
                                filled: true
                                Layout.fillWidth: true
                                readOnly: invoice.isReadOnly
                                placeholderText: qsTr("Extra")
                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.address2 = text
                                        setDocumentModified()
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_address3
                                filled: true
                                Layout.fillWidth: true
                                readOnly: invoice.isReadOnly
                                placeholderText: qsTr("P.O.Box")
                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.address3 = text
                                        setDocumentModified()
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_phone
                                filled: true
                                Layout.fillWidth: true
                                placeholderText: qsTr("Phone")
                                readOnly: invoice.isReadOnly

                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.phone = text
                                        setDocumentModified()
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_email
                                filled: true
                                Layout.fillWidth: true
                                placeholderText: qsTr("Email")
                                readOnly: invoice.isReadOnly

                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.email = text
                                        setDocumentModified()
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_vat_number
                                filled: true
                                Layout.fillWidth: true
                                placeholderText: qsTr("VAT number")
                                readOnly: invoice.isReadOnly

                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.vat_number = text
                                        setDocumentModified()
                                    }
                                }
                            }

                            StyledTextField {
                                id: address_fiscal_number
                                filled: true
                                Layout.fillWidth: true
                                placeholderText: qsTr("Fiscal number")
                                readOnly: invoice.isReadOnly

                                onEditingFinished: {
                                    if (modified) {
                                        invoice.json.customer_info.fiscal_number = text
                                        setDocumentModified()
                                    }
                                }
                            }
                        }
                    }

                    StyledCard { // The document's own data
                        id: documentCard

                        /* Level with the panel beside it - see there. */
                        iconName: "document"
                        title: invoice.isEstimate() ? qsTr("Estimate") : qsTr("Invoice")
                        Layout.fillHeight: !window.compactLayout
                        Layout.fillWidth: true

                        /* How many fields fit on a row. */
                        readonly property real fieldsWidth: width - 2 * cardPadding

                        readonly property int fieldColumns:
                            fieldsWidth >= 480 * Stylesheet.pixelScaleRatio ? 3 :
                                fieldsWidth >= 320 * Stylesheet.pixelScaleRatio ? 2 : 1

                        GridLayout {
                            /* Six fields in a grid that reflows, instead of six rows of a
                               label and a short value with the rest of the width empty: a date
                               is ten characters wide whatever room it is given. */
                            columns: documentCard.fieldColumns
                            rowSpacing: Stylesheet.spacingBase + Stylesheet.spacingTight
                            columnSpacing: Stylesheet.spacingBase + Stylesheet.spacingTight
                            Layout.fillWidth: true

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: Stylesheet.spacingTight

                                StyledLabel {
                                    text: invoice.isEstimate() ? qsTr("Estimate No") : qsTr("Invoice No")
                                }

                                StyledTextField {
                                    id: invoice_number
                                    filled: true
                                    Layout.fillWidth: true
                                    readOnly: invoice.isReadOnly
                                    /* Written by updateViewDocumentInfo and not bound to the
                                       json: a binding is worked out again only when the json
                                       is another object, and a document duplicated is the same
                                       object with a new number written into it - the field
                                       went on showing the number of the document it came from.
                                       Typing in the field would have undone the binding in any
                                       case. */
                                    onEditingFinished: {
                                        if (modified) {
                                            invoice.json.document_info.number = text
                                            setDocumentModified()
                                        }
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: Stylesheet.spacingTight

                                StyledLabel {
                                    text: invoice.isEstimate() ? qsTr("Estimate date") : qsTr("Invoice date")
                                }

                                StyledTextField {
                                    id: invoice_date
                                    filled: true
                                    Layout.fillWidth: true
                                    readOnly: invoice.isReadOnly
                                    // Written by updateViewDocumentInfo - see invoice_number.

                                    onEditingFinished: {
                                        if (modified) {
                                            // Check date
                                            let date = Banana.Converter.toInternalDateFormat(text)
                                            let localDate = Banana.Converter.toLocaleDateFormat(date)
                                            if (!localDate || localDate.length === 0) {
                                                errorMessageDialog.text = qsTr("Invalid date: " + text)
                                                errorMessageDialog.visible = true
                                                update()
                                                return
                                            }
                                            // Set date
                                            invoiceSetDate(invoice.json, date);
                                            invoice_due_date.update()
                                            setDocumentModified()
                                        }
                                    }
                                    function update() {
                                        text = getDate()
                                    }

                                    function getDate() {
                                        if (invoice.json && invoice.json.document_info.date) {
                                            var dateString = invoice.json.document_info.date.split('T')[0]
                                            return Banana.Converter.toLocaleDateFormat(dateString)
                                        }
                                        return ""
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: Stylesheet.spacingTight

                                StyledLabel {
                                    // Same field for both documents: on an estimate payment_info.due_date holds
                                    // the end of its validity, computed from the estimate validity days.
                                    text: invoice.isEstimate() ? qsTr("Validity") : qsTr("Due date")
                                }

                                StyledTextField {
                                    id: invoice_due_date
                                    filled: true
                                    Layout.fillWidth: true
                                    readOnly: invoice.isReadOnly
                                    // Written by updateViewDocumentInfo - see invoice_number.

                                    onEditingFinished: {
                                        if (modified) {
                                            // Check date
                                            let date = text
                                            if (date) {
                                                date = Banana.Converter.toInternalDateFormat(text)
                                                let localDate = Banana.Converter.toLocaleDateFormat(date)
                                                if (!localDate) {
                                                    errorMessageDialog.text = qsTr("Invalid date: " + text)
                                                    errorMessageDialog.visible = true
                                                    update()
                                                    return
                                                }
                                            }
                                            // Set date
                                            invoice.json.payment_info.due_date = date
                                            setDocumentModified()
                                        }
                                    }

                                    function update() {
                                        text = getDate()
                                    }

                                    function getDate() {
                                        if (invoice.json && invoice.json.payment_info.due_date) {
                                            var date = invoice.json.payment_info.due_date.split('T')[0]
                                            return Banana.Converter.toLocaleDateFormat(date)
                                        } else {
                                            return ""
                                        }
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: Stylesheet.spacingTight

                                StyledLabel {
                                    text: qsTr("Currency")
                                }

                                StyledKeyDescrComboBox {
                                    id: invoice_currency
                                    filled: true
                                    Layout.fillWidth: true
                                    editable: true
                                    enabled: !invoice.isReadOnly
                                    model: currenciesModel
                                    textRole: "key"

                                    cleanKey: function(text) {
                                        return text.trim().toUpperCase()
                                    }

                                    Connections {
                                        target: invoice
                                        function onInvoiceChanged() {
                                            invoice_currency.setCurrentKey(
                                                        invoice.json && invoice.json.document_info.currency ?
                                                            invoice.json.document_info.currency : ""
                                                        )
                                        }
                                    }

                                    onCurrentKeySet: function(key, isExistingKey) {
                                        invoice.json.document_info.currency = key
                                        setDocumentModified()
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: Stylesheet.spacingTight

                                StyledLabel {
                                    text: qsTr("Language")
                                }

                                StyledKeyDescrComboBox {
                                    id: invoice_language
                                    filled: true
                                    Layout.fillWidth: true
                                    enabled: !invoice.isReadOnly

                                    editable: true
                                    model: languagesModel
                                    textRole: "descr"

                                    Connections {
                                        target: invoice
                                        function onInvoiceChanged() {
                                            invoice_language.setCurrentKey(
                                                        invoice.json && invoice.json.document_info.locale ?
                                                            invoice.json.document_info.locale : ""
                                                        )
                                        }
                                    }

                                    onCurrentKeySet: function(key, isExistingKey) {
                                        setDocumentLocale(key)
                                    }

                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: Stylesheet.spacingTight

                                StyledLabel {
                                    text: qsTr("VAT mode")
                                }

                                StyledKeyDescrComboBox {
                                    id: invoice_vat_mode
                                    filled: true
                                    Layout.fillWidth: true
                                    enabled: !invoice.isReadOnly

                                    editable: false
                                    model: vatModesModel
                                    textRole: "descr"
                                    listItemTextIncludesKey: false

                                    Connections {
                                        target: invoice
                                        function onInvoiceChanged() {
                                            if (invoice.json && invoice.json.document_info.vat_mode) {
                                                invoice_vat_mode.setCurrentKey(invoice.json.document_info.vat_mode)
                                            }
                                        }
                                    }

                                    onCurrentKeySet: function(key, isExistingKey) {
                                        invoice.setVatMode(key)
                                        calculateInvoice()
                                    }

                                }
                            }

                        }

                        StyledCard { // The rest of the document's data
                            /* The order it answers to, and how the figures are rounded: set
                               once in the settings for most people, so folded away here. */
                            id: documentExtraGroup

                            plain: true
                            collapsible: true
                            expanded: window.hasDocumentExtraFields
                            title: qsTr("More document fields")
                            Layout.fillWidth: true
                            Layout.topMargin: Stylesheet.spacingBase

                            GridLayout {
                                columns: 2
                                rowSpacing: Stylesheet.spacingTight
                                columnSpacing: Stylesheet.spacingBase
                                Layout.fillWidth: true

                                StyledLabel {
                                    text: qsTr("Order No")
                                    Layout.minimumWidth: 100 * Stylesheet.pixelScaleRatio
                                }

                                StyledTextField {
                                    id: invoice_order_no
                                    filled: true
                                    Layout.fillWidth: true
                                    readOnly: invoice.isReadOnly
                                    text: invoice.json && invoice.json.document_info.order_number ? invoice.json.document_info.order_number : ""
                                    onEditingFinished: {
                                        if (modified) {
                                            invoice.json.document_info.order_number = text
                                            setDocumentModified()
                                        }
                                    }
                                }

                                StyledLabel {
                                    text: qsTr("Order date")
                                    Layout.minimumWidth: 100 * Stylesheet.pixelScaleRatio
                                }

                                StyledTextField {
                                    id: invoice_order_date
                                    filled: true
                                    Layout.fillWidth: true
                                    readOnly: invoice.isReadOnly
                                    text: invoice.json && invoice.json.document_info.order_date ? toLocaleDateTimeFormat(invoice.json.document_info.order_date) : ""
                                    onEditingFinished: {
                                        if (modified) {
                                            invoice.json.document_info.order_date = toInternalDateTimeFormat(text)
                                            setDocumentModified()
                                        }
                                    }
                                }

                                StyledLabel {
                                    text: qsTr("Decimal points")
                                    Layout.minimumWidth: 100 * Stylesheet.pixelScaleRatio
                                }

                                StyledTextField {
                                    id: invoice_decimal_amounts
                                    filled: true
                                    Layout.fillWidth: true
                                    text: invoice.json && invoice.json.document_info.decimals_amounts ? invoice.json.document_info.decimals_amounts : ""
                                    readOnly: invoice.isReadOnly

                                    onEditingFinished: {
                                        if (modified) {
                                            invoice.json.document_info.decimals_amounts = Number(text)
                                            setDocumentModified(true)
                                            calculateInvoice()
                                        }
                                    }
                                }

                                StyledLabel {
                                    text: qsTr("Total rounding")
                                    Layout.minimumWidth: 100 * Stylesheet.pixelScaleRatio
                                }

                                StyledTextField {
                                    id: invoice_rounding_total
                                    filled: true
                                    Layout.fillWidth: true
                                    text: invoice.json && invoice.json.document_info.rounding_total ?
                                              Banana.Converter.toLocaleNumberFormat(invoice.json.document_info.rounding_total) : ""
                                    readOnly: invoice.isReadOnly

                                    onEditingFinished: {
                                        if (modified) {
                                            invoice.json.document_info.rounding_total =
                                                    Banana.Converter.toInternalNumberFormat(text)
                                            window.setDocumentModified(true)
                                            window.calculateInvoice()
                                        }
                                    }
                                }

                                StyledLabel {
                                    // The fields whose names the user chooses, in the
                                    // settings. They are fields of the document and are
                                    // printed together with the data above them.
                                    Layout.columnSpan: 2
                                    Layout.topMargin: Stylesheet.spacingBase
                                    text: qsTr("Additional info")
                                }

                                StyledLabel {
                                    property string trId: "invoice_custom_field_1"
                                    text: appSettings.signalTranslationsChanged ?
                                              Settings.getTranslatedText(appSettings.data, trId, Banana.application.locale.substring(0, 2)) :
                                              trId
                                    Layout.minimumWidth: 100 * Stylesheet.pixelScaleRatio
                                }

                                StyledTextField {
                                    id: invoice_custom_field_1
                                    filled: true
                                    property string customFieldId: "custom_field_1"
                                    Layout.fillWidth: true
                                    readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_1")
                                    text: invoiceCustomFieldGet(invoice.json, customFieldId)
                                    onEditingFinished: {
                                        if (modified) {
                                            invoiceUpdateCustomFields();
                                            setDocumentModified()
                                        }
                                    }
                                    onPressed: {
                                        if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_1")) {
                                            dlgLicense.visible = true
                                        }
                                    }
                                }

                                StyledLabel {
                                    property string trId: "invoice_custom_field_2"
                                    text: appSettings.signalTranslationsChanged ?
                                              Settings.getTranslatedText(appSettings.data, trId, Banana.application.locale.substring(0, 2)) :
                                              trId
                                    Layout.minimumWidth: 100 * Stylesheet.pixelScaleRatio
                                }

                                StyledTextField {
                                    id: invoice_custom_field_2
                                    filled: true
                                    property string customFieldId: "custom_field_2"
                                    Layout.fillWidth: true
                                    readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_2")
                                    text: invoiceCustomFieldGet(invoice.json, customFieldId)
                                    onEditingFinished: {
                                        if (modified) {
                                            invoiceUpdateCustomFields();
                                            setDocumentModified()
                                        }
                                    }
                                    onPressed: {
                                        if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_2")) {
                                            dlgLicense.visible = true
                                        }
                                    }
                                }

                                StyledLabel {
                                    property string trId: "invoice_custom_field_3"
                                    text: appSettings.signalTranslationsChanged ?
                                              Settings.getTranslatedText(appSettings.data, trId, Banana.application.locale.substring(0, 2)) :
                                              trId
                                    Layout.minimumWidth: 100 * Stylesheet.pixelScaleRatio
                                }

                                StyledTextField {
                                    id: invoice_custom_field_3
                                    filled: true
                                    property string customFieldId: "custom_field_3"
                                    Layout.fillWidth: true
                                    readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_3")
                                    text: invoiceCustomFieldGet(invoice.json, customFieldId)
                                    onEditingFinished: {
                                        if (modified) {
                                            invoiceUpdateCustomFields();
                                            setDocumentModified()
                                        }
                                    }
                                    onPressed: {
                                        if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_3")) {
                                            dlgLicense.visible = true
                                        }
                                    }
                                }

                                StyledLabel {
                                    property string trId: "invoice_custom_field_4"
                                    text: appSettings.signalTranslationsChanged ?
                                              Settings.getTranslatedText(appSettings.data, trId, Banana.application.locale.substring(0, 2)) :
                                              trId
                                    Layout.minimumWidth: 100 * Stylesheet.pixelScaleRatio
                                }

                                StyledTextField {
                                    id: invoice_custom_field_4
                                    filled: true
                                    property string customFieldId: "custom_field_4"
                                    Layout.fillWidth: true
                                    readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_4")
                                    text: invoiceCustomFieldGet(invoice.json, customFieldId)
                                    onEditingFinished: {
                                        if (modified) {
                                            invoiceUpdateCustomFields();
                                            setDocumentModified()
                                        }
                                    }
                                    onPressed: {
                                        if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_4")) {
                                            dlgLicense.visible = true
                                        }
                                    }
                                }

                                StyledLabel {
                                    property string trId: "invoice_custom_field_5"
                                    text: appSettings.signalTranslationsChanged ?
                                              Settings.getTranslatedText(appSettings.data, trId, Banana.application.locale.substring(0, 2)) :
                                              trId
                                    Layout.minimumWidth: 100 * Stylesheet.pixelScaleRatio
                                }

                                StyledTextField {
                                    id: invoice_custom_field_5
                                    filled: true
                                    property string customFieldId: "custom_field_5"
                                    Layout.fillWidth: true
                                    readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_5")
                                    text: invoiceCustomFieldGet(invoice.json, customFieldId)
                                    onEditingFinished: {
                                        if (modified) {
                                            invoiceUpdateCustomFields();
                                            setDocumentModified()
                                        }
                                    }
                                    onPressed: {
                                        if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_5")) {
                                            dlgLicense.visible = true
                                        }
                                    }
                                }

                                StyledLabel {
                                    property string trId: "invoice_custom_field_6"
                                    text: appSettings.signalTranslationsChanged ?
                                              Settings.getTranslatedText(appSettings.data, trId, Banana.application.locale.substring(0, 2)) :
                                              trId
                                    Layout.minimumWidth: 100 * Stylesheet.pixelScaleRatio
                                }

                                StyledTextField {
                                    id: invoice_custom_field_6
                                    filled: true
                                    property string customFieldId: "custom_field_6"
                                    Layout.fillWidth: true
                                    readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_6")
                                    text: invoiceCustomFieldGet(invoice.json, customFieldId)
                                    onEditingFinished: {
                                        if (modified) {
                                            invoiceUpdateCustomFields();
                                            setDocumentModified()
                                        }
                                    }
                                    onPressed: {
                                        if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_6")) {
                                            dlgLicense.visible = true
                                        }
                                    }
                                }

                                StyledLabel {
                                    property string trId: "invoice_custom_field_7"
                                    text: appSettings.signalTranslationsChanged ?
                                              Settings.getTranslatedText(appSettings.data, trId, Banana.application.locale.substring(0, 2)) :
                                              trId
                                    Layout.minimumWidth: 100 * Stylesheet.pixelScaleRatio
                                }

                                StyledTextField {
                                    id: invoice_custom_field_7
                                    filled: true
                                    property string customFieldId: "custom_field_7"
                                    Layout.fillWidth: true
                                    readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_7")
                                    text: invoiceCustomFieldGet(invoice.json, customFieldId)
                                    onEditingFinished: {
                                        if (modified) {
                                            invoiceUpdateCustomFields();
                                            setDocumentModified()
                                        }
                                    }
                                    onPressed: {
                                        if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_7")) {
                                            dlgLicense.visible = true
                                        }
                                    }
                                }

                                StyledLabel {
                                    property string trId: "invoice_custom_field_8"
                                    text: appSettings.signalTranslationsChanged ?
                                              Settings.getTranslatedText(appSettings.data, trId, Banana.application.locale.substring(0, 2)) :
                                              trId
                                    Layout.minimumWidth: 100 * Stylesheet.pixelScaleRatio
                                }

                                StyledTextField {
                                    id: invoice_custom_field_8
                                    filled: true
                                    property string customFieldId: "custom_field_8"
                                    Layout.fillWidth: true
                                    readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_8")
                                    text: invoiceCustomFieldGet(invoice.json, customFieldId)
                                    onEditingFinished: {
                                        if (modified) {
                                            invoiceUpdateCustomFields();
                                            setDocumentModified()
                                        }
                                    }
                                    onPressed: {
                                        if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_custom_field_8")) {
                                            dlgLicense.visible = true
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                StyledCard { // Everything the document says in words
                    /* The three pieces of writing of a document in one panel. */
                    iconName: "text"
                    title: qsTr("Texts")
                    Layout.fillWidth: true

                    StyledLabel {
                        // A label of its own now that the panel is not named after it.
                        text: qsTr("Object")
                    }

                    StyledTextField {
                        id: invoice_description
                        filled: true
                        readOnly: invoice.isReadOnly
                        Layout.fillWidth: true
                        // Written by updateViewDocumentInfo - see invoice_number.
                        onEditingFinished: {
                            if (modified) {
                                invoice.json.document_info.description = text
                                setDocumentModified()
                            }
                        }
                    }

                    RowLayout {
                        /* The name of the field, and beside it the way to fill it from the
                           texts kept in the settings. */
                        visible: window.beginTextShown
                        Layout.fillWidth: true
                        Layout.topMargin: Stylesheet.spacingBase
                        spacing: Stylesheet.spacingBase

                        StyledLabel {
                            text: qsTr("Begin text")
                        }

                        Item { Layout.fillWidth: true }

                        AddTextLink {
                            visible: !invoice.isReadOnly
                            iconName: "book"
                            label: qsTr("Insert predefined text")
                            onActivated: beginTextMenu.open()

                            PredefinedTextMenu {
                                id: beginTextMenu

                                target: "begin"
                                // Hung from the right edge of the command, which sits at the
                                // right edge of the panel: from the left it would open out of
                                // the window.
                                x: parent.width - width
                                y: parent.height + Stylesheet.spacingTight

                                onChosen: function (content) {
                                    window.applyPredefinedText("begin", content)
                                }
                                onManageRequested: window.settingsRequested()
                            }
                        }
                    }

                    StyledTextArea {
                        id: ivoice_begin_text

                        visible: window.beginTextShown
                        filled: true
                        Layout.fillWidth: true
                        // Two or three lines to start with. Taller, and the table - which
                        // is what the document is - would begin below the fold.
                        Layout.minimumHeight: 54 * Stylesheet.pixelScaleRatio
                        readOnly: invoice.isReadOnly
                        text: invoice.json && invoice.json.document_info && invoice.json.document_info.text_begin
                              ? invoice.json.document_info.text_begin  : ""

                        onEditingFinished: {
                            if (modified) {
                                invoice.json.document_info.text_begin = text
                                setDocumentModified()
                            }
                        }

                        /* Emptied and left: the field goes away again and the command comes
                           back. Emptied and still being typed in: it stays, or it would vanish
                           from under the cursor on the first backspace. */
                        onActiveFocusChanged: {
                            if (!activeFocus && text.length === 0)
                                window.beginTextRequested = false
                        }

                        KeyNavigation.priority: KeyNavigation.BeforeItem
                        KeyNavigation.tab: window.endTextShown ? ivoice_notes
                                                               : invoiceItemsTable
                    }

                    RowLayout {
                        visible: window.endTextShown
                        Layout.fillWidth: true
                        Layout.topMargin: Stylesheet.spacingBase
                        spacing: Stylesheet.spacingBase

                        StyledLabel {
                            text: qsTr("End text")
                        }

                        Item { Layout.fillWidth: true }

                        AddTextLink {
                            visible: !invoice.isReadOnly
                            iconName: "book"
                            label: qsTr("Insert predefined text")
                            onActivated: endTextMenu.open()

                            PredefinedTextMenu {
                                id: endTextMenu

                                target: "end"
                                x: parent.width - width
                                y: parent.height + Stylesheet.spacingTight

                                onChosen: function (content) {
                                    window.applyPredefinedText("end", content)
                                }
                                onManageRequested: window.settingsRequested()
                            }
                        }
                    }

                    StyledTextArea {
                        id: ivoice_notes

                        visible: window.endTextShown
                        filled: true
                        Layout.fillWidth: true
                        Layout.minimumHeight: 54 * Stylesheet.pixelScaleRatio
                        readOnly: invoice.isReadOnly
                        text: invoice.json && invoice.json.note && invoice.json.note[0] &&
                              invoice.json.note[0].description ? invoice.json.note[0].description : ""

                        onEditingFinished: {
                            if (modified) {
                                var noteObj = {
                                    'date': null,
                                    'description': text
                                }
                                invoice.json.note = [noteObj]
                                setDocumentModified()
                            }
                        }

                        onActiveFocusChanged: {
                            if (!activeFocus && text.length === 0)
                                window.endTextRequested = false
                        }

                        KeyNavigation.priority: KeyNavigation.BeforeItem
                        KeyNavigation.tab: invoiceItemsTable
                    }

                    Flow {
                        /* What is not there yet, offered rather than left standing empty. A
                           Flow and not a row: two commands and a narrow window, and the second
                           one goes under the first instead of pushing the panel open. */
                        visible: !invoice.isReadOnly
                                 && (!window.beginTextShown || !window.endTextShown)
                        Layout.fillWidth: true
                        Layout.topMargin: Stylesheet.spacingBase
                        spacing: Stylesheet.spacingSection

                        AddTextLink {
                            visible: !window.beginTextShown
                            label: qsTr("Add initial text")
                            onActivated: {
                                window.beginTextRequested = true
                                ivoice_begin_text.forceActiveFocus()
                            }
                        }

                        /* Only the two commands that open a field here. The book that fills
                           it from the predefined texts belongs beside the field itself, once
                           it is open: here it stood in a row of commands that are all about
                           making the field appear. */

                        AddTextLink {
                            visible: !window.endTextShown
                            label: qsTr("Add final text")
                            onActivated: {
                                window.endTextRequested = true
                                ivoice_notes.forceActiveFocus()
                            }
                        }
                    }
                }

                StyledCard {
                    /* What is being charged and what it comes to: one panel, not two. As two,
                       with a gap of page between them, they read as two subjects when they are
                       the same subject read twice. */
                    id: itemsCard

                    title: qsTr("Items")
                    iconName: "list"

                    /* Which columns are on screen, at the end of the panel's own title line:
                       it is about the table and nothing else, and costs the table no height. */
                    actionText: qsTr("Columns")
                    actionIconName: "columns"
                    toolTip: window.toolTip

                    /* The names of the columns that are put away and are not empty, so that a
                       discount nobody can see is still announced. Worked out once here rather
                       than twice, since the mark and its words are the same question. */
                    readonly property var hiddenWithData: window.hiddenItemColumnsWithData()
                    actionMarked: hiddenWithData.length > 0
                    actionToolTipText: hiddenWithData.length > 0 ?
                                           qsTr("Hidden columns with data: %1").arg(hiddenWithData.join(", "))
                                         : ""

                    onActionTriggered: {
                        if (columnsMenu.opened)
                            columnsMenu.close()
                        else
                            columnsMenu.open()
                    }

                    ColumnsMenu {
                        id: columnsMenu

                        /* Held by the window and not by the panel, so that it can be kept
                           inside the window on a screen that is not as tall as the form - see
                           placeNear, which puts it under the word that opens it. */
                        parent: window

                        // Where it opens from, and what Esc gives the keyboard back to.
                        columnsAction: itemsCard.actionItem
                    }

                    Layout.fillWidth: true
                    contentSpacing: Stylesheet.spacingBase
                    // The names of the columns sit right under the name of the panel: two
                    // headings, one block - see StyledCard.titleSpacing.
                    titleSpacing: Stylesheet.spacingTight

                    GridLayout { // The lines of the document, and what they come to
                        // Side by side while there is room for both, stacked otherwise: the
                        // table scrolls sideways on a narrow screen, and a column of totals
                        // beside it would be scrolled out of sight with it.
                        id: itemsGrid

                        columns: window.compactLayout ? 1 : 3
                        columnSpacing: Stylesheet.defaultMargin
                        rowSpacing: Stylesheet.defaultMargin
                        Layout.fillWidth: true

                    ColumnLayout {
                        id: itemsColumn

                        /* Pinned to the top of the row, like the totals beside it. */
                        Layout.alignment: Qt.AlignTop
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingBase

                        RowLayout {
                            /* No heading over the table and no line of instructions beside it. */
                            visible: appSettings.isInternalVersion()
                            Layout.fillWidth: true
                            spacing: Stylesheet.spacingBase

                            StyledLabel {
                                text: "Cur.pos.: " + invoiceItemsTable.currentRow + ", " + invoiceItemsTable.currentColumn
                            }
                        }

                        // There is a warning on the HorizontalHeaderView row, but apparently nothing appens.
                        // Maybe some values are not immediately loaded
                        Item {
                            /* The place the names of the columns keep in the column, which
                               never moves; the heading itself sits inside it and slides down
                               with the page - see headerSlot in followOffsetOf. The same two
                               items as the totals, and for the same reason: a heading laid out
                               by the column would be put back at the next pass.

                               Painted over the rows rather than under them: once it moves it
                               stands on top of the table, and its cells carry a solid colour
                               for exactly this. */
                            id: headerSlot

                            Layout.fillWidth: true
                            Layout.preferredHeight: horizontalHeader.implicitHeight
                            implicitHeight: horizontalHeader.implicitHeight
                            z: 1

                            function updateFollow() {
                                // Flush with the top: see topMargin in followOffsetOf.
                                horizontalHeader.followOffset =
                                        window.followOffsetOf(headerSlot,
                                                              horizontalHeader.height, 0)
                            }

                            onHeightChanged: updateFollow()
                            onYChanged: updateFollow()
                            Component.onCompleted: updateFollow()

                            Connections { // The page being scrolled
                                target: scrollView.contentItem
                                function onContentYChanged() { headerSlot.updateFollow() }
                            }

                            Connections { // The table growing a row, or losing one
                                target: invoiceItemsTable
                                function onContentHeightChanged() { headerSlot.updateFollow() }
                                function onHeightChanged() { headerSlot.updateFollow() }
                            }

                            Connections { // The window being resized, the form relaid out
                                target: columnLayout
                                function onHeightChanged() { headerSlot.updateFollow() }
                                function onWidthChanged() { headerSlot.updateFollow() }
                            }
                            HorizontalHeaderView {
                                id: horizontalHeader
                                //Do NOT set 'model' when using syncView.
                                //From Qt 6.10 this causes the header to render one row per data row.
                                //Compatible with previous versions
                                // model: invoiceItemsModel
                                syncView: invoiceItemsTable
                                reuseItems: false
                                visible: true
                                // Unlike the items table this view had no clipping, so any header cell
                                // laid out past its right edge stayed painted instead of being cut off.
                                clip: true

                                /* Inside the slot and not in the column, so this y is the
                                   heading's own and stays where it is put. */
                                property real followOffset: 0

                                width: headerSlot.width
                                height: implicitHeight
                                y: followOffset

                                Component.onCompleted: {
                                    if (resizableColumns) {
                                        resizableColumns = false; // otherwise QTBUG-111013 happens
                                        // NB.: resizableColumns was introduced in Qt 6.5
                                    }
                                }

                                delegate: DelegateChooser {
                                    DelegateChoice {
                                        Item {
                                            /* As tall as the name it holds and no taller. */
                                            implicitHeight: headerCellLabel.implicitHeight
                                                            + 2 * Stylesheet.spacingTight

                                            Rectangle {
                                                /* The colour of the panel, so the heading is part
                                                   of the table rather than a band laid over it. */
                                                anchors.fill: parent
                                                color: Stylesheet.rowColorOpaque
                                            }

                                            StyledLabel {
                                                id: headerCellLabel
                                                anchors.fill: parent
                                                anchors.leftMargin: 4 * Stylesheet.pixelScaleRatio
                                                anchors.rightMargin: 4 * Stylesheet.pixelScaleRatio
                                                verticalAlignment: Qt.AlignVCenter

                                                clip: true
                                                /* A column is as wide as the setting says, not as
                                                   wide as its name: a name that no longer fits
                                                   ends in an ellipsis rather than being cut
                                                   through the middle of a letter. */
                                                elide: Text.ElideRight
                                                text: invoiceItemsTable.columnTitle(model.column)
                                                horizontalAlignment: invoiceItemsTable.columnAlign(model.column)
                                                /* The name of a column, which has to be legible
                                                   from any row of the table: at the size of a
                                                   field label, and in the same grey, it was the
                                                   faintest thing on the page. Full strength, and
                                                   the weight is what tells it from the figures
                                                   rather than the colour. */
                                                color: Stylesheet.textColor
                                                font: Stylesheet.tableHeaderFont
                                            }

                                            Rectangle {
                                                /* Ends the heading. Stronger than the lines
                                                   between the rows, which are a help in reading
                                                   across one line and nothing more: this one is
                                                   where the names stop and the document starts. */
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.bottom: parent.bottom
                                                height: 1
                                                color: Stylesheet.separatorColor
                                            }
                                        }
                                    }
                                }

                                MouseArea {
                                    id: headerdragarea
                                    anchors.fill: parent
                                    preventStealing: true
                                    hoverEnabled: true

                                    drag.axis: Drag.XAxis
                                    drag.smoothed: false
                                    drag.minimumX: 0
                                    drag.maximumX: 1200

                                    property bool isDragging: false
                                    property real dragInitialPos: 0
                                    property int dragColumnNo: 0
                                    property int dragColumnWidth: 0

                                    onPositionChanged: function(event) {
                                        if (isDragging) {
                                            cursorShape = Qt.SplitHCursor
                                            let newColWidth = dragColumnWidth + (event.x - dragInitialPos)
                                            if (newColWidth >= 20) {
                                                let header = invoiceItemsModel.headers[dragColumnNo]
                                                let columnWidthId = 'width_' + header.id
                                                saveInvoiceItemColumnWidth(columnWidthId, newColWidth)
                                                //invoiceItemsTable.forceLayout()
                                            }
                                        } else if (isOverDragHandle(event.x)) {
                                            cursorShape = Qt.SplitHCursor
                                        } else {
                                            cursorShape = Qt.ArrowCursor
                                        }
                                    }

                                    onPressed: function(event) {
                                        if (isOverDragHandle(event.x)) {
                                            isDragging = true
                                            dragInitialPos = event.x
                                            dragColumnWidth = invoiceItemsTable.columnWidth(dragColumnNo)
                                        }
                                    }

                                    onReleased: function(event) {
                                        isDragging = false
                                        if (dragColumnNo !== 3) {
                                            invoiceItemsTable.updateColDescrWidth()
                                        }
                                    }

                                    function isOverDragHandle(posx) {
                                        dragColumnNo = -1
                                        let colPos = 0;
                                        for (let c = 0; c < horizontalHeader.columns; ++c) {
                                            /* Where this column ends. */
                                            colPos += horizontalHeader.columnWidth(c) + horizontalHeader.columnSpacing
                                            if (Math.abs(colPos - posx) < 7) {
                                                dragColumnNo = c
                                                return true;
                                            }
                                        }
                                        return false;
                                    }

                                }

                            }
                        } // the place the column names keep

                        TableView {
                            // Items table
                            id: invoiceItemsTable
                            model: invoiceItemsModel
                            reuseItems: false
                            clip: true

                            Layout.fillWidth: true
                            contentHeight: getTableHeigth()
                            // Room under the rows for the horizontal bar, so it does not sit on top
                            // of the last one. The view is exactly as tall as its content, so the
                            // strip has to be asked for.
                            Layout.minimumHeight: contentHeight + horizontalBarHeight
                            /* The cells touch: a gap between them would cut the tint of a row
                               into pieces, and the tint is what tells one row from the next
                               now that the cells carry no frame. Each cell pads its own text. */
                            rowSpacing: 0
                            columnSpacing: 0

                            /* A bar to drag the table sideways with: on a touch screen a drag
                               started on a cell puts it into edit and raises the keyboard. */
                            /* Reserved only where a bar will occupy it, or the desktop carries
                               an empty strip under the table. */
                            readonly property real overflowTolerance: 1
                            readonly property int horizontalBarHeight: (window.compactLayout
                                                                       || contentWidth > width + overflowTolerance)
                                                                      ? 14 * Stylesheet.pixelScaleRatio : 0

                            ScrollBar.horizontal: ScrollBar {
                                // Always there when narrow, since the table is wider than the screen
                                // whatever the document contains. On a wide screen only when the columns
                                // really do not fit - a dialog left narrow, or every column switched on.
                                policy: window.compactLayout ? ScrollBar.AlwaysOn : ScrollBar.AsNeeded
                                // Thickness through implicitHeight, never height: Qt places an attached
                                // scroll bar from its implicit size, and setting height outright moves
                                // it over the first row. Same value as the strip reserved above.
                                implicitHeight: invoiceItemsTable.horizontalBarHeight
                            }

                            flickableDirection: Flickable.AutoFlickIfNeeded
                            pointerNavigationEnabled: !invoice.isReadOnly
                            keyNavigationEnabled: !invoice.isReadOnly

                            selectionModel: ItemSelectionModel {}

                            property int signalUpdateRowHeights: 1
                            property int signalUpdateTableHeight: 1

                            Connections {
                                target: appSettings
                                function onFieldsVisibilityChanged() {
                                    // Toggling a column in the Settings tab changes what
                                    // columnWidthProvider() returns, but the view is not notified.
                                    invoiceItemsTable.updateColDescrWidth()
                                }
                            }

                            Connections {
                                target: invoiceItemsTable
                                function onLayoutChanged() {
                                let curContentHeight = invoiceItemsTable.contentHeight
                                let desiredHeight = invoiceItemsTable.getTableHeigth()
                                if (curContentHeight !== desiredHeight)
                                    invoiceItemsTable.contentHeight = desiredHeight
                                }
                            }


                            Keys.onPressed: function(event) {
                                let curItem = null
                                if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return || event.key === Qt.Key_Tab) {
                                    if (!invoice.isReadOnly) {
                                        curItem = invoiceItemsTable.itemAtCell(invoiceItemsTable.currentColumn, invoiceItemsTable.currentRow)
                                        if (curItem.contentItem) {
                                            curItem.contentItem.focus = false
                                        }
                                        if (curItem) {
                                            curItem.focus = false
                                        }
                                        event.accepted = true
                                        if (event.modifiers & Qt.ShiftModifier) {
                                            invoiceItemsTable.selectPreviousItem()
                                        } else if (event.modifiers & Qt.ControlModifier) {
                                            var rowIndex = invoiceItemsTable.selectionModel.currentIndex.row
                                            if (rowIndex < 0 || (rowIndex + 1 < rowIndex.count)) {
                                                invoice.json.items.push(emptyInvoiceItem())
                                            } else {
                                                invoice.json.items.splice(rowIndex + 1, 0, emptyInvoiceItem())
                                            }
                                            invoice.setIsModified(true)
                                            updateViewItems()
                                            invoiceItemsTable.signalUpdateTableHeight++
                                            event.accepted = true
                                        } else {
                                            invoiceItemsTable.selectNextItem()
                                        }

                                    } else {
                                        event.accepted = true
                                    }
                                } else if (event.key === Qt.Key_Backspace) {
                                    if (!invoice.isReadOnly) {
                                        curItem = invoiceItemsTable.itemAtCell(invoiceItemsTable.currentColumn, invoiceItemsTable.currentRow)
                                        if (curItem) {
                                            if ('text' in curItem) {
                                                // we are on a textfield or textarea
                                                curItem.focus = true
                                                curItem.text = ""
                                                event.accepted = true
                                            } else if (curItem.contentItem && ('text' in curItem.contentItem)) {
                                                // we are on a combobox
                                                curItem.focus = true
                                                curItem.contentItem.focus = true
                                                curItem.contentItem.text = ""
                                                event.accepted = true
                                            }
                                        }
                                    } else {
                                        event.accepted = true
                                    }
                                } else if (/[A-Za-z0-9\-\.,]+/.test(event.text)) {
                                    if (!invoice.isReadOnly) {
                                        curItem = invoiceItemsTable.itemAtCell(invoiceItemsTable.currentColumn, invoiceItemsTable.currentRow)
                                        if (curItem) {
                                            if ('text' in curItem) {
                                                // we are on a textfield or textarea
                                                curItem.focus = true
                                                curItem.text = event.text
                                                curItem.cursorPosition = 1
                                                event.accepted = true
                                            } else if (curItem.contentItem && ('text' in curItem.contentItem)) {
                                                // we are on a combobox
                                                curItem.focus = true
                                                curItem.contentItem.focus = true
                                                curItem.contentItem.text = event.text
                                                curItem.contentItem.cursorPosition = 1
                                                event.accepted = true
                                            }
                                        }
                                    } else {
                                        event.accepted = true
                                    }
                                }
                            }

                            /* How much wider than its own width each column is drawn. */
                            property real columnStretch: 1

                            /* The width a column asks for before any of that: what was stored
                               for it, or what its header says. */
                            function baseColumnWidth(column) {
                                let header = invoiceItemsModel.headers[column]
                                if (!header)
                                    return 0

                                /* Whether the column is there at all is settled in one place -
                                   window.isItemColumnShown - which the heading, the rows, the
                                   trailing row and the Columns menu all read. A width of zero
                                   is how this table hides a column. */
                                if (!window.isItemColumnShown(header.id))
                                    return 0

                                let settingIdColumnWidth = 'width_' + header.id
                                let viewAppearance = appSettings.data.interface.invoice.views[currentView].appearance

                                // Room for the menu affordance beside the row number, only
                                // where that menu exists. After the visibility checks above,
                                // so a column switched off still reports zero.
                                if (column === 0 && !invoice.isReadOnly)
                                    return 46 * Stylesheet.pixelScaleRatio

                                if (settingIdColumnWidth in viewAppearance) {
                                    let storedWidth = viewAppearance[settingIdColumnWidth]
                                    if (storedWidth > 10)
                                        return storedWidth
                                }
                                return header.width
                            }

                            columnWidthProvider: function(column) {
                                /* Worked out in one place - baseColumnWidth - and only
                                   stretched here. */
                                let base = baseColumnWidth(column)
                                if (base <= 0)
                                    return 0

                                // The room beside the row number is a fixed amount, not a
                                // share of the table: it holds a drawing, not a figure.
                                if (column === 0)
                                    return base

                                /* Description is sized by applyColDescrWidth and is never
                                   stretched: it is the column the others are stretched instead
                                   of. */
                                return column === 4 ? base : base * columnStretch
                            }

                            /* The row the pointer is on, -1 when it is elsewhere. One handler
                               for the table rather than one per cell: there are eleven kinds of
                               cell, and each would have had to find its row and agree with the
                               others about it. The handler only watches - it takes no clicks
                               away from the cells under it. */
                            property int hoveredRow: -1

                            HoverHandler {
                                id: rowHoverHandler
                                onPointChanged: {
                                    let cell = invoiceItemsTable.cellAtPosition(point.position, true)
                                    invoiceItemsTable.hoveredRow = cell ? cell.y : -1
                                }
                                onHoveredChanged: {
                                    if (!hovered)
                                        invoiceItemsTable.hoveredRow = -1
                                }
                            }

                            rowHeightProvider: function(row) {
                                /* A negative value sizes the row from its cells, so it grows
                                   by one line per line of description; the original threw
                                   instead, which Qt treats the same way. */
                                return -1
                            }

                            delegate: DelegateChooser {

                                DelegateChoice {
                                    // Column row number
                                    column: 0
                                    StyledTextField {
                                        id: rowNumberCell
                                        required property bool current
                                        /* Declared rather than taken from the context: the
                                           colour of the row is read at binding time, and a
                                           context property that is not there yet reads as
                                           undefined - every row would come out the same. */
                                        required property int row
                                        // A cell of the table: the colour of its row, no
                                        // frame of its own - see StyledTextField.cellMode.
                                        cellMode: true
                                        cellBackground: invoiceItemsTable.rowColor(row)
                                        // Only while the keyboard is on the table: the current cell
                                        // stays set afterwards, and would go on looking like it is being
                                        // edited once the focus has moved to a field outside.
                                        selected: current && invoiceItemsTable.activeFocus

                                        // Captured from the model, so the mouse area below does not have
                                        // to resolve them through its own context.
                                        readonly property int cellRow: model.row
                                        readonly property int cellColumn: model.column

                                        readOnly: true
                                        borderless: true
                                        horizontalAlignment: invoiceItemsTable.columnAlign(model.column)
                                        /* A "+" on the trailing row instead of the "*" the
                                           model puts there. */
                                        text: invoiceItemsTable.isNewRow(row) ? "+" : model.display
                                        /* Quieter than what the row says: the number is how a
                                           line is referred to, not part of what is charged.
                                           The "+" keeps the accent - it is a command. */
                                        color: invoiceItemsTable.isNewRow(row) ? Stylesheet.accentColor
                                                                               : Stylesheet.mutedTextColor
                                        /* Only the weight, never the whole font group: the
                                           base sets font.features for tabular figures, and
                                           assigning font here would throw that away along with
                                           everything else in it. */
                                        font.bold: invoiceItemsTable.isNewRow(row)
                                        verticalAlignment: Qt.AlignVCenter

                                        onFocusChanged: {
                                            if (focus) {
                                                let index = invoiceItemsModel.index(row, column)
                                                invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                            }
                                        }

                                        /* The row's own menu, which is where the commands of
                                           the items table live at every width. In the row
                                           number cell: it is read only, and adding a column
                                           would shift the hard coded indices below. */
                                        Item {
                                            /* The ⋮ and the ground it is hovered on. The icon
                                               is a drawing and nothing more - it has no hover
                                               state of its own and nothing to hang a name on -
                                               so it is wrapped in something that has both. */
                                            id: rowMenuHandle

                                            visible: !invoice.isReadOnly
                                            width: Stylesheet.iconSize
                                            height: Stylesheet.iconSize
                                            anchors.right: parent.right
                                            anchors.rightMargin: Stylesheet.spacingBase
                                            anchors.verticalCenter: parent.verticalCenter

                                            /** What StyledToolTip.request asks of whatever it
                                                is handed. A Control carries one of these; a
                                                plain Item does not, so it is kept here and the
                                                handler below sets it. */
                                            property bool hovered: false

                                            StyledIcon {
                                                /* Drawn, not the character "⋮": that is text,
                                                   so it comes out at the size of the text
                                                   around it and in whatever shape the font of
                                                   the platform gives it - which was small
                                                   enough to be missed. */
                                                anchors.centerIn: parent
                                                name: "more"
                                                size: Stylesheet.iconSize
                                                color: Stylesheet.mutedTextColor
                                            }

                                            HoverHandler {
                                                /* Not a MouseArea: the cell already has one,
                                                   and a second one over it would take the
                                                   click that opens the menu. A handler watches
                                                   the pointer without taking anything from it. */
                                                onHoveredChanged: {
                                                    rowMenuHandle.hovered = hovered
                                                    if (window.toolTip) {
                                                        window.toolTip.request(rowMenuHandle,
                                                                               qsTr("Row actions"))
                                                    }
                                                }
                                            }
                                        }

                                        MouseArea {
                                            // Clicking the cell makes its row the current one and
                                            // opens the menu of that row.
                                            enabled: !invoice.isReadOnly
                                            anchors.fill: parent
                                            onClicked: {
                                                // The name of the command is of no use once the
                                                // command has been given.
                                                if (window.toolTip)
                                                    window.toolTip.dismiss()
                                                let index = invoiceItemsModel.index(rowNumberCell.cellRow,
                                                                                    rowNumberCell.cellColumn)
                                                invoiceItemsTable.selectionModel.setCurrentIndex(
                                                            index, ItemSelectionModel.SelectCurrent)
                                                itemRowMenu.targetRow = rowNumberCell.cellRow
                                                itemRowMenu.popup(rowNumberCell, 0, rowNumberCell.height)
                                            }
                                        }
                                    }
                                }

                                DelegateChoice {
                                    // Column item type
                                    column: 1
                                    StyledKeyDescrComboBox {
                                        id: invoice_item_types
                                        required property bool current
                                        /* Declared rather than taken from the context: the
                                           colour of the row is read at binding time, and a
                                           context property that is not there yet reads as
                                           undefined - every row would come out the same. */
                                        required property int row
                                        // A cell of the table: the colour of its row, no
                                        // frame of its own - see StyledTextField.cellMode.
                                        cellMode: true
                                        cellBackground: invoiceItemsTable.rowColor(row)
                                        selected: current && invoiceItemsTable.activeFocus

                                        Layout.preferredWidth: 300 * Stylesheet.pixelScaleRatio
                                        enabled: !invoice.isReadOnly

                                        editable: false
                                        model: invoiceItemTypesModel
                                        textRole: "descr"
                                        filterEnabled: true
                                        currentIndex: -1
                                        listItemTextIncludesKey: false

                                        displayText: {
                                            // NB.: can't use model.row bz the widget has his hown model property, use simply row instead
                                            undoKey = display
                                            getDisplayText()
                                        }

                                        Connections {
                                            //                                    target: invoice
                                            //                                    function onInvoiceChanged() {
                                            //                                        if (invoice.json && invoice.json.document_info.vat_mode) {
                                            //                                            invoice_vat_mode.setCurrentKey(invoice.json.document_info.vat_mode)
                                            //                                        }
                                            //                                    }
                                        }

                                        onCurrentKeySet: function(key, isExistingKey) {
                                            if (!invoiceItemsTable.ensureItemForRow(row, key !== "")) {
                                                return
                                            }
                                            if (isExistingKey) {
                                                invoice.json.items[row].item_type = key
                                                if (!invoice.json.items[row].description) {
                                                    if (key === "total" || key === "total1" || key === "total2") {
                                                        let index = findKey(key)
                                                        invoice.json.items[row].description = invoiceItemTypesModel.get(index).descr
                                                    }
                                                }
                                                setDocumentModified()
                                                calculateInvoice()
                                            }
                                        }

                                        onFocusChanged: {
                                            if (focus) {
                                                let index = invoiceItemsModel.index(row, column)
                                                invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                            }
                                        }

                                        function getDisplayText() {
                                            if (row >= 0 && invoice.json && row < invoice.json.items.length) {
                                                let itemType = invoice.json.items[row].item_type
                                                let index = findKey(itemType)
                                                if (index > 0) {
                                                    return invoiceItemTypesModel.get(index).descr
                                                }
                                            }
                                            return "";
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_item_column_type")
                                            onClicked: {
                                                dlgLicense.visible = true
                                            }
                                        }

                                    }
                                }

                                DelegateChoice {
                                    // Column article number
                                    column: 2
                                    StyledKeyDescrComboBox {
                                        required property bool current
                                        /* Declared rather than taken from the context: the
                                           colour of the row is read at binding time, and a
                                           context property that is not there yet reads as
                                           undefined - every row would come out the same. */
                                        required property int row
                                        // A cell of the table: the colour of its row, no
                                        // frame of its own - see StyledTextField.cellMode.
                                        cellMode: true
                                        cellBackground: invoiceItemsTable.rowColor(row)
                                        // The name of the column while the row holds nothing - see the "*" row.
                                        placeholderText: invoiceItemsTable.isNewRow(row) ?
                                                             invoiceItemsTable.columnTitle(model.column) : ""
                                        selected: current && invoiceItemsTable.activeFocus

                                        // Capped to the dialog width, see address_customer_selector.
                                        popupMinWidth: Math.min(300 * Stylesheet.pixelScaleRatio, columnLayout.width)
                                        editable: true
                                        enabled: !invoice.isReadOnly
                                        model: itemsModel
                                        /** Usiamo "descr" al posto di "key" come già viene fatto dai altri combobox (vedi address_customer_selector) per
                                            risolvere il problema della selezione con il click dalla lista*/
                                        textRole: "descr"
                                        filterEnabled: true

                                        //currentIndex: -1
                                        displayText: {
                                            // NB.: can't use model.row bz the widget has his hown model property, use simply row instead
                                            undoKey = display
                                            display
                                        }

                                        onCurrentKeySet: function(key, isExistingKey) {
                                            // NB.: can't use model.row bz the widget has his hown model property, use simply row instead
                                            if (!invoiceItemsTable.ensureItemForRow(row, key !== "")) {
                                                return
                                            }

                                            if (isExistingKey) {
                                                var itemId = key
                                                var vatExclusive = !isVatModeVatNone && !isVatModeVatInclusive
                                                let item = Items.itemGet(itemId, vatExclusive)
                                                if (item) {
                                                    var vatCode = VatCodes.vatCodeGet(item.unit_price.vat_code)
                                                    if (vatCode) {
                                                        item.unit_price.vat_rate = vatCode.rate
                                                    } else {
                                                        // Fill with the default vat amount
                                                        let hasAmount = item.unit_price.amount_vat_inclusive ||
                                                            item.unit_price.amount_vat_exclusive;
                                                        if (hasAmount && !isVatModeVatNone && !item.unit_price.vat_rate) {
                                                            if (appSettings.data.new_documents.default_vat_code) {
                                                                item.unit_price.vat_code = appSettings.data.new_documents.default_vat_code
                                                                var defaultVatCode = VatCodes.vatCodeGet(item.unit_price.vat_code)
                                                                if (defaultVatCode) {
                                                                    item.unit_price.vat_rate = defaultVatCode.rate
                                                                }
                                                            }
                                                        }
                                                    }
                                                } else {
                                                    item = emptyInvoiceItem()
                                                }
                                                invoice.json.items[row] = item
                                                setDocumentModified()
                                                calculateInvoice()
                                            } else {
                                                invoice.json.items[row].number = key
                                                setDocumentModified()
                                            }
                                        }

                                        onFocusChanged: {
                                            if (focus) {
                                                let index = invoiceItemsModel.index(row, column)
                                                invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                            }
                                        }
                                    }
                                }

                                DelegateChoice {
                                    // Column date
                                    column: 3
                                    StyledTextField {
                                        required property bool current
                                        /* Declared rather than taken from the context: the
                                           colour of the row is read at binding time, and a
                                           context property that is not there yet reads as
                                           undefined - every row would come out the same. */
                                        required property int row
                                        // A cell of the table: the colour of its row, no
                                        // frame of its own - see StyledTextField.cellMode.
                                        cellMode: true
                                        cellBackground: invoiceItemsTable.rowColor(row)
                                        // The name of the column while the row holds nothing - see the "*" row.
                                        placeholderText: invoiceItemsTable.isNewRow(row) ?
                                                             invoiceItemsTable.columnTitle(model.column) : ""
                                        selected: current && invoiceItemsTable.activeFocus

                                        property int updateText: 1  // Binding for updating the text
                                        horizontalAlignment: invoiceItemsTable.columnAlign(model.column)
                                        text: updateText && model.display ? Banana.Converter.toLocaleDateFormat( model.display) : ""
                                        readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_item_column_date")

                                        onEditingFinished: {
                                            if (modified) {
                                                if (!invoiceItemsTable.ensureItemForRow(row, text.trim() !== "")) {
                                                    modified = false
                                                    focus = false
                                                    return
                                                }

                                                let date = text
                                                if (date) {
                                                    date = Banana.Converter.toInternalDateFormat(date)
                                                    // Check date
                                                    let localDate = Banana.Converter.toLocaleDateFormat(date)
                                                    if (!localDate || localDate.length === 0) {
                                                        errorMessageDialog.text = qsTr("Invalid date: " + text)
                                                        errorMessageDialog.visible = true
                                                        updateText++
                                                        modified = false
                                                        focus = false
                                                        return
                                                    }
                                                }
                                                invoice.json.items[model.row].date = date
                                                let index = invoiceItemsModel.index(model.row, model.column)
                                                setItemsModelDisplay(index, date)

                                                setDocumentModified()
                                                modified = false
                                            }
                                            focus = false // call at the end, if not with the tab key the edited text is lost
                                        }

                                        onPressed: {
                                            if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_item_column_date")) {
                                                dlgLicense.visible = true
                                            }
                                        }

                                        onFocusChanged: {
                                            if (focus) {
                                                let index = invoiceItemsModel.index(model.row, model.column)
                                                invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                            }
                                        }
                                    }
                                }

                                DelegateChoice {
                                    // Column description
                                    column: 4
                                    StyledTextArea {
                                        required property bool current
                                        /* Declared rather than taken from the context: the
                                           colour of the row is read at binding time, and a
                                           context property that is not there yet reads as
                                           undefined - every row would come out the same. */
                                        required property int row
                                        // A cell of the table: the colour of its row, no
                                        // frame of its own - see StyledTextField.cellMode.
                                        cellMode: true
                                        cellBackground: invoiceItemsTable.rowColor(row)
                                        // The name of the column while the row holds nothing - see the "*" row.
                                        placeholderText: invoiceItemsTable.isNewRow(row) ?
                                                             invoiceItemsTable.columnTitle(model.column) : ""
                                        id: textArea
                                        selected: current && invoiceItemsTable.activeFocus

                                        horizontalAlignment: invoiceItemsTable.columnAlign(model.column)
                                        text: model.display
                                        readOnly: invoice.isReadOnly

                                        // As these rows come out on the printed document. The
                                        // signalInvoiceChanged dependency is what re-evaluates this
                                        // when the row type is changed from the Type combo box.
                                        font.bold: invoice.signalInvoiceChanged &&
                                                   (invoiceItemsTable.isHeaderRow(model.row) ||
                                                    invoiceItemsTable.isTotalRow(model.row))

                                        Keys.onTabPressed: function (event) {
                                            // Steal tab key
                                            if (focus) {
                                                focus = false
                                            }
                                            if (event.modifiers & Qt.ShiftModifier) {
                                                invoiceItemsTable.selectPreviousItem()
                                            } else {
                                                invoiceItemsTable.selectNextItem()
                                            }
                                            event.accepted = true;
                                        }

                                        onEditingFinished: {
                                            if (modified) {
                                                if (!invoiceItemsTable.ensureItemForRow(row, text.trim() !== "")) {
                                                    modified = false
                                                    focus = false
                                                    return
                                                }

                                                invoice.json.items[model.row].description = text
                                                let index = invoiceItemsModel.index(model.row, model.column)
                                                setItemsModelDisplay(index, text)

                                                setDocumentModified()
                                                modified = false
                                            }
                                            focus = false // call at the end, if not with the tab key the edited text is lost
                                        }

                                        // In case the lines count change we emit a signal to update the row heigth
                                        property int textLinesCount: 1

                                        onFocusChanged: {
                                            if (focus) {
                                                let index = invoiceItemsModel.index(model.row, model.column)
                                                invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                            }
                                        }

                                        onTextChanged: {
                                            /** Abbiamo aggiunto il nuovo controllo
                                                sull'esistenza della riga del modello perchè è
                                                apparso un warning nuovo che prima non cera,
                                                inizialmente non viene trovato l'oggetto:
                                                invoice.json.items[model.row]. */
                                            /* Edits typed by the user only: this also runs
                                               when `text` is re-evaluated from
                                               `model.display`, which pushed text into rows
                                               nobody had touched. Replaces StyledTextArea's
                                               guard. */
                                            if (!focus)
                                                return

                                            if (invoice.json.items[model.row]){
                                                if (model.row >= 0 && model.row < invoice.json.items.length) {
                                                    invoice.json.items[model.row].description = text;
                                                }
                                            }
                                        }

                                        onImplicitHeightChanged: {
                                            // The height the text needs has changed: a line break, the
                                            // text wrapping on its own, a bold font, a new column width.
                                            // Counting lines from the text instead missed the wrapping.
                                            invoiceItemsTable.updateRowHeights()
                                        }
                                    }
                                }

                                DelegateChoice {
                                    // Column quantity
                                    column: 5
                                    StyledTextField {
                                        required property bool current
                                        /* Declared rather than taken from the context: the
                                           colour of the row is read at binding time, and a
                                           context property that is not there yet reads as
                                           undefined - every row would come out the same. */
                                        required property int row
                                        // A cell of the table: the colour of its row, no
                                        // frame of its own - see StyledTextField.cellMode.
                                        cellMode: true
                                        cellBackground: invoiceItemsTable.rowColor(row)
                                        // The name of the column while the row holds nothing - see the "*" row.
                                        placeholderText: invoiceItemsTable.isNewRow(row) ?
                                                             invoiceItemsTable.columnTitle(model.column) : ""
                                        selected: current && invoiceItemsTable.activeFocus

                                        horizontalAlignment: invoiceItemsTable.columnAlign(model.column)
                                        /** Abbiamo rimosso il "Banana.Converter.toLocaleNumberF
                                            ormat(model.display)" per permettere all'utente di
                                            inserire la quantità come un testo libero, in modo
                                            che i decimali non vengano sempre formattati allo
                                            stesso modo. */
                                        text: model.display  ? model.display: "";
                                        readOnly: invoice.isReadOnly
                                        enabled: !invoiceItemsTable.isTotalRow(model.row)

                                        onEditingFinished: {
                                            if (modified) {
                                                if (!invoiceItemsTable.ensureItemForRow(row, text.trim() !== "")) {
                                                    modified = false
                                                    focus = false
                                                    return
                                                }
                                                let quantity = text ? Banana.Converter.toInternalNumberFormat(text) : ""
                                                invoice.json.items[model.row].quantity = quantity
                                                let index = invoiceItemsModel.index(model.row, model.column)
                                                setItemsModelDisplay(index, text)
                                                setDocumentModified()
                                                calculateInvoice()
                                                modified = false
                                            }
                                            focus = false // call at the end, if not with the tab key the edited text is lost
                                        }

                                        onFocusChanged: {
                                            if (focus) {
                                                let index = invoiceItemsModel.index(model.row, model.column)
                                                invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                            }
                                        }
                                    }
                                }

                                DelegateChoice {
                                    // Column mesure unit
                                    column: 6
                                    StyledTextField {
                                        required property bool current
                                        /* Declared rather than taken from the context: the
                                           colour of the row is read at binding time, and a
                                           context property that is not there yet reads as
                                           undefined - every row would come out the same. */
                                        required property int row
                                        // A cell of the table: the colour of its row, no
                                        // frame of its own - see StyledTextField.cellMode.
                                        cellMode: true
                                        cellBackground: invoiceItemsTable.rowColor(row)
                                        // The name of the column while the row holds nothing - see the "*" row.
                                        placeholderText: invoiceItemsTable.isNewRow(row) ?
                                                             invoiceItemsTable.columnTitle(model.column) : ""
                                        selected: current && invoiceItemsTable.activeFocus

                                        horizontalAlignment: invoiceItemsTable.columnAlign(model.column)
                                        text: model.display
                                        readOnly: invoice.isReadOnly
                                        enabled: !invoiceItemsTable.isTotalRow(model.row)

                                        onEditingFinished: {
                                            if (modified) {
                                                if (!invoiceItemsTable.ensureItemForRow(row, text.trim() !== "")) {
                                                    modified = false
                                                    focus = false
                                                    return
                                                }

                                                invoice.json.items[model.row].mesure_unit = text
                                                let index = invoiceItemsModel.index(model.row, model.column)
                                                setItemsModelDisplay(index, text)

                                                setDocumentModified()
                                                modified = false
                                            }
                                            focus = false // call at the end, if not with the tab key the edited text is lost
                                        }

                                        onFocusChanged: {
                                            if (focus) {
                                                let index = invoiceItemsModel.index(model.row, model.column)
                                                invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                            }
                                        }
                                    }
                                }

                                DelegateChoice {
                                    // Column quantity
                                    column: 7
                                    StyledTextField {
                                        required property bool current
                                        /* Declared rather than taken from the context: the
                                           colour of the row is read at binding time, and a
                                           context property that is not there yet reads as
                                           undefined - every row would come out the same. */
                                        required property int row
                                        // A cell of the table: the colour of its row, no
                                        // frame of its own - see StyledTextField.cellMode.
                                        cellMode: true
                                        cellBackground: invoiceItemsTable.rowColor(row)
                                        // The name of the column while the row holds nothing - see the "*" row.
                                        placeholderText: invoiceItemsTable.isNewRow(row) ?
                                                             invoiceItemsTable.columnTitle(model.column) : ""
                                        selected: current && invoiceItemsTable.activeFocus

                                        horizontalAlignment: invoiceItemsTable.columnAlign(model.column)
                                        text: toLocaleItemNumberFormat(model.display)
                                        readOnly: invoice.isReadOnly
                                        enabled: !invoiceItemsTable.isTotalRow(model.row)

                                        onEditingFinished: {
                                            if (modified) {
                                                if (!invoiceItemsTable.ensureItemForRow(row, text.trim() !== "")) {
                                                    modified = false
                                                    focus = false
                                                    return
                                                }

                                                let item = invoice.json.items[row];
                                                let internalAmountFormat = text ? toInternalItemNumberFormat(text) : ""
                                                if (isVatModeVatInclusive) {
                                                    item.unit_price.amount_vat_inclusive = internalAmountFormat
                                                    item.unit_price.amount_vat_exclusive = null
                                                } else {
                                                    item.unit_price.amount_vat_inclusive = null
                                                    item.unit_price.amount_vat_exclusive = internalAmountFormat
                                                }
                                                if (internalAmountFormat && !invoice.json.items[model.row].quantity) {
                                                    // Set quantity if a price is set
                                                    invoice.json.items[model.row].quantity = "1"
                                                    // Fill quantity if a price is set
                                                    item.quantity = "1"
                                                }
                                                if (internalAmountFormat && !isVatModeVatNone && !item.unit_price.vat_rate) {
                                                    // Set default vat code
                                                    if (appSettings.data.new_documents.default_vat_code) {
                                                        item.unit_price.vat_code = appSettings.data.new_documents.default_vat_code
                                                        var vatCode = VatCodes.vatCodeGet(item.unit_price.vat_code)
                                                        if (vatCode) {
                                                            item.unit_price.vat_rate = vatCode.rate
                                                        }
                                                    }
                                                }

                                                setDocumentModified()
                                                calculateInvoice()
                                                modified = false
                                            }

                                            focus = false // call at the end, if not with the tab key the edited text is lost
                                        }

                                        onFocusChanged: {
                                            if (focus) {
                                                let index = invoiceItemsModel.index(model.row, model.column)
                                                invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                            }
                                        }
                                    }
                                }

                                DelegateChoice {
                                    // Column discount
                                    column: 8
                                    StyledTextField {
                                        required property bool current
                                        /* Declared rather than taken from the context: the
                                           colour of the row is read at binding time, and a
                                           context property that is not there yet reads as
                                           undefined - every row would come out the same. */
                                        required property int row
                                        // A cell of the table: the colour of its row, no
                                        // frame of its own - see StyledTextField.cellMode.
                                        cellMode: true
                                        cellBackground: invoiceItemsTable.rowColor(row)
                                        selected: current && invoiceItemsTable.activeFocus

                                        horizontalAlignment: invoiceItemsTable.columnAlign(model.column)
                                        text: toLocaleItemDiscountFormat(model.display)
                                        placeholderText: invoiceItemsTable.isNewRow(row) ?
                                                             invoiceItemsTable.columnTitle(model.column) :
                                                             (hovered ? qsTr("30% or 30.00") : "")
                                        readOnly: invoice.isReadOnly || !appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_item_column_discount")
                                        enabled: !invoiceItemsTable.isTotalRow(model.row)

                                        onEditingFinished: {
                                            if (modified) {
                                                if (!invoiceItemsTable.ensureItemForRow(row, text.trim() !== "")) {
                                                    modified = false
                                                    focus = false
                                                    return
                                                }

                                                let discount = parseDiscountFormat(text)
                                                if (discount.isZero) {
                                                    delete invoice.json.items[model.row].discount
                                                } else if (discount.isPercentage) {
                                                    invoice.json.items[model.row].discount = {
                                                        'percent' : discount.value
                                                    }
                                                } else {
                                                    invoice.json.items[model.row].discount = {
                                                        'amount' : discount.value
                                                    }
                                                }
                                                setDocumentModified()
                                                calculateInvoice()
                                                modified = false
                                            }

                                            focus = false // call at the end, if not with the tab key the edited text is lost
                                        }
                                        onPressed: {
                                            if (!appSettings.meetInvoiceFieldLicenceRequirement("show_invoice_item_column_discount")) {
                                                dlgLicense.visible = true
                                            }
                                        }
                                    }
                                }

                                DelegateChoice {
                                    // Column total
                                    column: 9
                                    StyledTextField {
                                        required property bool current
                                        /* Declared rather than taken from the context: the
                                           colour of the row is read at binding time, and a
                                           context property that is not there yet reads as
                                           undefined - every row would come out the same. */
                                        required property int row
                                        // A cell of the table: the colour of its row, no
                                        // frame of its own - see StyledTextField.cellMode.
                                        cellMode: true
                                        cellBackground: invoiceItemsTable.rowColor(row)
                                        selected: current && invoiceItemsTable.activeFocus

                                        readOnly: true
                                        horizontalAlignment: invoiceItemsTable.columnAlign(model.column)
                                        text: toLocaleItemTotalFormat(model.display, model.row)
                                        /* A shade heavier than the figures it is worked out
                                           from, so the eye finds the end of the line without
                                           the column having to be marked off. Only the weight,
                                           never the whole font - see rowNumberCell. */
                                        font.weight: Font.Medium
                                        // Subtotal rows carry the figure that matters on that line
                                        font.bold: invoice.signalInvoiceChanged &&
                                                   invoiceItemsTable.isTotalRow(model.row)

                                        onFocusChanged: {
                                            if (focus) {
                                                let index = invoiceItemsModel.index(model.row, model.column)
                                                invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                            }
                                        }
                                    }
                                }

                                DelegateChoice {
                                    // Column vat
                                    column: 10
                                    StyledKeyDescrComboBox {
                                        id: invoice_item_vat
                                        required property bool current
                                        /* Declared rather than taken from the context: the
                                           colour of the row is read at binding time, and a
                                           context property that is not there yet reads as
                                           undefined - every row would come out the same. */
                                        required property int row
                                        // A cell of the table: the colour of its row, no
                                        // frame of its own - see StyledTextField.cellMode.
                                        cellMode: true
                                        cellBackground: invoiceItemsTable.rowColor(row)
                                        selected: current && invoiceItemsTable.activeFocus

                                        // Capped to the dialog width, see address_customer_selector.
                                        popupMinWidth: Math.min(300 * Stylesheet.pixelScaleRatio, columnLayout.width)
                                        popupAlign: Qt.AlignRight

                                        currentIndex: getCurrentVatCodeIndex()
                                        displayText: getDisplayText()

                                        model: taxRatesModel
                                        textRole: "key"
                                        editable: true // set to true to make tab navitation working
                                        enabled: !invoice.isReadOnly && !invoiceItemsTable.isTotalRow(row)

                                        onCurrentKeySet: function(key, isExistingKey) {
                                            // NB.: can't use model.row bz the widget has his hown model property, use simply row instead
                                            let vatItem = invoice_item_vat.getCurrentItem()
                                            if (!invoiceItemsTable.ensureItemForRow(row, vatItem ? true : false)) {
                                                return
                                            }

                                            if (vatItem) {
                                                invoice.json.items[row].unit_price.vat_code = vatItem.key
                                                invoice.json.items[row].unit_price.vat_rate = vatItem.rate
                                                setDocumentModified()
                                                calculateInvoice()
                                            }

                                        }

                                        onFocusChanged: {
                                            if (focus) {
                                                let index = invoiceItemsModel.index(row, column)
                                                invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                            }
                                        }

                                        function getDisplayText() {
                                            if (display) {
                                                return display
                                            } else if (row >= 0 && invoice.json && row < invoice.json.items.length) {
                                                // If the code is not set, show the rate
                                                if (invoice.json.items[row].unit_price.vat_rate) {
                                                    return invoice.json.items[row].unit_price.vat_rate
                                                }
                                            }
                                            return "";
                                        }

                                        function updateInvoiceItem() {
                                            if (row >= 0 && row < invoice.json.items.length) {
                                                var vatRate = getCurrentVatCode()
                                                invoice.json.items[row].unit_price.vat_rate = vatRate.rate
                                                if (vatRate.code)
                                                    invoice.json.items[row].unit_price.vat_code = vatRate.code
                                                else
                                                    delete invoice.json.items[row].unit_price.vat_code
                                                setDocumentModified()
                                                calculateInvoice()
                                            }
                                        }

                                        function getCurrentVatCodeIndex() {
                                            if (row >= 0 && row < invoice.json && invoice.json.items.length) {
                                                if (invoice.json.items[row].unit_price.vat_code) {
                                                    var itemVatCode = invoice.json.items[row].unit_price.vat_code
                                                    for (var i = 0; i < model.count; i++) {
                                                        if (model.get(i).code === itemVatCode) {
                                                            return i
                                                        }
                                                    }
                                                }
                                                invoice_item_vat.editText = invoice.json.items[row].unit_price.vat_rate
                                            }
                                            return -1
                                        }

                                        function getCurrentVatCode() {
                                            var vatRate = ""
                                            if (currentIndex > 0) {
                                                var currentVatRate = model.get(currentIndex)
                                                vatRate = {
                                                    rate: currentVatRate.rate,
                                                    code: currentVatRate.code,
                                                }

                                            } else if (currentIndex === 0) {
                                                vatRate = {
                                                    rate: ""
                                                }

                                            } else if (currentIndex < 0) {
                                                var vatCode = VatCodes.vatCodeGet(editText)
                                                vatRate = {
                                                    rate: editText,
                                                }

                                            } else {
                                                vatRate = {
                                                    rate: ""
                                                }
                                            }

                                            if (Banana.SDecimal.isZero(vatRate.rate))
                                                vatRate.rate = ""

                                            return vatRate
                                        }
                                    }
                                }

                                DelegateChoice {
                                    // Column default (not used)
                                    StyledTextField {
                                        required property bool selected
                                        required property bool current
                                        /* Declared rather than taken from the context: the
                                           colour of the row is read at binding time, and a
                                           context property that is not there yet reads as
                                           undefined - every row would come out the same. */
                                        required property int row
                                        // A cell of the table: the colour of its row, no
                                        // frame of its own - see StyledTextField.cellMode.
                                        cellMode: true
                                        cellBackground: invoiceItemsTable.rowColor(row)

                                        horizontalAlignment: invoiceItemsTable.columnAlign(model.column)
                                        text: model.display
                                        readOnly: invoice.isReadOnly

                                        onFocusChanged: {
                                            if (focus) {
                                                let index = invoiceItemsModel.index(model.row, model.column)
                                                invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                            }
                                        }
                                    }
                                }
                            }

                            onWidthChanged: {
                                invoiceItemsTable.updateColDescrWidth()
                            }


                            function appendNewRow() {
                                // Add new item in invoice, will be set next
                                let newItem = emptyInvoiceItem()
                                invoice.json.items.push(newItem)
                                // Set row nr in model
                                let index = invoiceItemsModel.index(invoiceItemsModel.rowCount - 1, 0)
                                setItemsModelDisplay(index, invoiceItemsModel.rowCount)
                                // Add new row in model
                                let newRowItem = invoiceItemToModelItem(newItem, '*');
                                invoiceItemsModel.appendRow(newRowItem)
                                signalUpdateTableHeight++
                            }

                            /* Called by a cell before it writes into its row: the trailing
                               "*" row is not a row of the document yet, so one is added
                               first and the table grows a new "*" at the end. */
                            function ensureItemForRow(row, hasValue) {
                                if (!isNewRow(row))
                                    return true
                                if (!hasValue)
                                    return false
                                appendNewRow()
                                return true
                            }

                            FontMetrics {
                                id: fontMetrics
                            }

                            function estimateWordWrapLines(text) {
                                let texts = text.split("\n");
                                // in case columnWidth = -1 assign number of lines
                                let numberOfLines = texts.length;
                                let columnWidth = invoiceItemsTable.columnWidth(4);
                                if (columnWidth <= 0) {
                                    // Through the provider, not columnWidth(): that one returns -1 while the
                                    // table is being built and whenever the column is scrolled out of sight,
                                    // and a fixed width in its place made the rows many times too tall.
                                    columnWidth = invoiceItemsTable.columnWidthProvider(4)
                                }
                                if (columnWidth > 0 ){
                                    numberOfLines = 0;
                                    for (var i = 0; i < texts.length; i++) {
                                        if (texts[i].length > 1 ) {
                                            let elementWidth = fontMetrics.advanceWidth(texts[i]);
                                            let elementLines = elementWidth / columnWidth
                                            numberOfLines += Math.ceil(elementLines)
                                        } else {
                                            numberOfLines ++;
                                        }
                                    }
                                }

                                return numberOfLines;
                            }

                            function getTableHeigth() {
                                if (!invoice.json || !invoice.json.items){
                                    return 400 * Stylesheet.pixelScaleRatio
                                }

                                // Just for binding
                                if (!signalUpdateRowHeights || !signalUpdateTableHeight || !appSettings.signalItemsVisibilityChanged) {
                                    return 400 * Stylesheet.pixelScaleRatio
                                }

                                // Currently we disable the mechanism wich activate the table scroll based on
                                //the height of visible content in rows 24.01.2024
                                /* let maxVisibleItems = getMaxVisibleItems() if
                                   (maxVisibleItems > 0) { return (30 + 30 * maxVisibleItems) *
                                   Stylesheet.pixelScaleRatio } */
                                else {
                                    // The trailing "*" row is measured here rather than given a fixed
                                    // height, which cut off text typed into it. Only the fixed numbers are
                                    // scaled: the measured heights are scaled pixels already.
                                    let newRowHeight = rowHeight(invoice.json.items.length)
                                    let height = Math.max(34 * Stylesheet.pixelScaleRatio, newRowHeight);
                                    for (let rowNr = 0; rowNr < invoice.json.items.length; ++rowNr) {
                                        // This function does not correctly calculate the heigth when there is a word wrap.
                                        // We should try to use directly the line hiegth.
                                        //let linesCount = invoice.json.items[rowNr].description.split('\n').length
                                        let linesCount = estimateWordWrapLines(invoice.json.items[rowNr].description)
                                        let lineHeight = (30 + 16 * (linesCount - 1)) * Stylesheet.pixelScaleRatio
                                        if (rowHeight(rowNr) > 0){
                                            lineHeight = rowHeight(rowNr) + rowSpacing
                                        }
                                        height += lineHeight
                                    }
                                    return height
                                }
                            }
                            function getMaxVisibleItems() {
                                let maxVisibleItems = 0
                                if (currentView === appSettings.view_id_full) {
                                    return 0
                                }
                                if (appSettings.data.interface.invoice.views[currentView] &&
                                        ('invoce_max_visible_items_without_scrolling' in appSettings.data.interface.invoice.views[currentView].appearance)) {
                                    maxVisibleItems = appSettings.data.interface.invoice.views[currentView].appearance['invoce_max_visible_items_without_scrolling'];
                                        }
                                return maxVisibleItems
                            }

                            /* The four commands the items table offers. Here rather than
                               inside the buttons, because the row menu offers the same four on
                               a narrow screen. Each body is what its button did, moved
                               unchanged. */

                            function addItemRow(rowIndex) {
                                // "rowIndex.count" is undefined on a number, so this reads as "append
                                // when no row is current, otherwise insert below it". Left as found:
                                // tidying it would change what the button has always done.
                                if (rowIndex < 0 || (rowIndex + 1 < rowIndex.count)) {
                                    invoice.json.items.push(emptyInvoiceItem())
                                } else {
                                    invoice.json.items.splice(rowIndex + 1, 0, emptyInvoiceItem())
                                }
                                invoice.setIsModified(true)
                                updateViewItems()
                                invoiceItemsTable.signalUpdateTableHeight++
                            }

                            /* The row again, just under it: what was typed into it, and not
                               what was worked out from it.

                               A deep copy, because the row keeps its price and its discount
                               in objects of their own: copied by reference, typing a price
                               into the copy would change the original too.

                               The totals go, and so do the prices the engine works out for
                               the other VAT mode: carried over as they stand they would be
                               right until the first change to the copy and wrong from then
                               on. calculateInvoice puts them back a moment later. */
                            function duplicateItemRow(rowIndex) {
                                if (rowIndex < 0 || rowIndex >= invoice.json.items.length)
                                    return

                                let copy = JSON.parse(JSON.stringify(invoice.json.items[rowIndex]))

                                delete copy.total_amount_vat_exclusive
                                delete copy.total_amount_vat_inclusive
                                if (copy.unit_price) {
                                    delete copy.unit_price.calculated_amount_vat_exclusive
                                    delete copy.unit_price.calculated_amount_vat_inclusive
                                }

                                invoice.json.items.splice(rowIndex + 1, 0, copy)
                                invoice.setIsModified(true)
                                calculateInvoice()
                                updateViewItems()
                                invoiceItemsTable.signalUpdateTableHeight++

                                // On the description of the copy, which is what is usually
                                // changed about it. Column 4 is the description - see
                                // estimateWordWrapLines, which measures the same one.
                                invoiceItemsTable.focus = true
                                let index = invoiceItemsModel.index(rowIndex + 1, 4)
                                invoiceItemsTable.selectionModel.setCurrentIndex(
                                            index, ItemSelectionModel.SelectCurrent)
                            }

                            function removeItemRow(rowIndex) {
                                if (rowIndex >= 0 && rowIndex < invoiceItemsModel.rowCount) {
                                    invoice.json.items.splice(rowIndex, 1)
                                }
                                invoice.setIsModified(true)
                                calculateInvoice()
                                updateView()
                                //signalUpdateTableHeight++ not necessary cz updateView
                            }

                            function moveItemRowUp(itemRow, itemCol) {
                                if (itemRow > 0 && itemRow < invoiceItemsModel.rowCount) {
                                    var itemCopy = invoice.json.items[itemRow]
                                    if (!itemCopy)
                                        itemCopy = emptyInvoiceItem()
                                    invoice.json.items[itemRow] = invoice.json.items[itemRow-1]
                                    invoice.json.items[itemRow - 1] = itemCopy
                                    calculateInvoice()
                                    updateViewItems()
                                    invoiceItemsTable.focus = true

                                    let index = invoiceItemsModel.index(itemRow - 1, itemCol)
                                    invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                }
                            }

                            function moveItemRowDown(itemRow, itemCol) {
                                if (itemRow >= 0 && itemRow < invoiceItemsModel.rowCount - 1) {
                                    var itemCopy = invoice.json.items[itemRow]
                                    invoice.json.items[itemRow] = invoice.json.items[itemRow+1]
                                    invoice.json.items[itemRow + 1] = itemCopy
                                    calculateInvoice()
                                    updateViewItems()
                                    invoiceItemsTable.focus = true

                                    let index = invoiceItemsModel.index(itemRow + 1, itemCol)
                                    invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                }
                            }

                            /* The colour of one row: every other one carries a tint, and the
                               trailing "*" row carries none - it is not a row of the document yet. */
                            function rowColor(row) {
                                /* One colour for every row. Alternating was right while a cell
                                   had no frame of its own; with every cell drawn as a box the
                                   tint lands inside them, and a tinted row reads as a row of
                                   fields switched off. */

                                /* hoveredRow is read here and nowhere else: a cell asks this
                                   function for its colour, and reading the property inside is
                                   what has the cell asked again when the pointer moves to
                                   another row. */

                                /* The trailing row is the exception, and it is the one row
                                   that has to be found rather than read: it is the only way of
                                   adding a line to the document, and it looked exactly like a
                                   row of the document that happened to be empty. */
                                if (isNewRow(row))
                                    return Stylesheet.newRowColorOpaque
                                /* The whole row under the pointer, and the trailing row above
                                   left out of it: that one carries the tint of the accent,
                                   which says it adds a line, and a grey laid over that would
                                   only muddy it. */
                                if (row === hoveredRow)
                                    return Stylesheet.rowHoverColorOpaque
                                return Stylesheet.rowColorOpaque
                            }

                            function isNewRow(row) {
                                /* Asked before there is a document to ask about: the cells
                                   are built, and their bindings worked out, while the window
                                   is being put together and setInvoice has not been called
                                   yet. Without this the log filled with "cannot read property
                                   items of null" every time the dialog opened. */
                                if (!invoice.json || !invoice.json.items)
                                    return false
                                if (row >= invoice.json.items.length) {
                                    return true
                                }
                                return false
                            }

                            /** The name of a column, for the cells that write it in
                                themselves while the row is empty.

                                Read through a function and not from the array: the cells of
                                a column are built before the column is in the array of
                                headers, and reading .title of nothing was a warning in the
                                log for every cell of every empty row. */
                            function columnTitle(column) {
                                let header = invoiceItemsModel.headers[column]
                                return header ? header.title : ""
                            }

                            /** The alignment of a column - see columnTitle. */
                            function columnAlign(column) {
                                let header = invoiceItemsModel.headers[column]
                                return header ? header.align : Qt.AlignLeft
                            }

                            function isTotalRow(row) {
                                if (row >= 0 && invoice && invoice.json && invoice.json.items && row < invoice.json.items.length) {
                                    let item_type = invoice.json.items[row].item_type
                                    if (item_type === "total" || item_type === "total1" || item_type === "total2") {
                                        return true
                                    }
                                }
                                return false
                            }

                            /* Header rows are printed bold (description only), like isTotalRow
                               above. */
                            function isHeaderRow(row) {
                                if (row >= 0 && invoice && invoice.json && invoice.json.items && row < invoice.json.items.length) {
                                    return invoice.json.items[row].item_type === "header"
                                }
                                return false
                            }

                            function selectNextItem() {
                                let nextItem = null
                                let nextRow = invoiceItemsTable.currentRow
                                let nextColumn = 0
                                // Find next item on the same row
                                for (nextColumn = invoiceItemsTable.currentColumn + 1; nextColumn <  invoiceItemsTable.columns; ++nextColumn) {
                                    if (invoiceItemsTable.columnWidth(nextColumn) > 0) {
                                        nextItem  = invoiceItemsTable.itemAtCell(nextColumn, nextRow)
                                        if (nextItem) {
                                            break;
                                        }
                                    }
                                }
                                // Find next item on the next row
                                if (!nextItem) {
                                    nextRow++
                                    for (nextColumn = 0; nextColumn <  invoiceItemsTable.columns; ++nextColumn) {
                                        if (invoiceItemsTable.columnWidth(nextColumn) > 0) {
                                            nextItem  = invoiceItemsTable.itemAtCell(nextColumn, nextRow)
                                            if (nextItem) {
                                                break;
                                            }
                                        }
                                    }
                                }
                                if (nextItem) {
                                    let index = invoiceItemsModel.index(nextRow, nextColumn)
                                    invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                    // The keyboard belongs to the table, not to the cell: the table is
                                    // what sends a typed character to the current cell, and what the
                                    // cells read to mark themselves - see "selected" in the delegates.
                                    invoiceItemsTable.forceActiveFocus()
                                    return nextItem
                                }
                                return null
                            }

                            function selectPreviousItem() {
                                let prevItem = null
                                let prevRow = invoiceItemsTable.currentRow
                                let prevColumn = 0
                                // Find previous item on the same row
                                for (prevColumn = invoiceItemsTable.currentColumn - 1; prevColumn >= 0; --prevColumn) {
                                    if (invoiceItemsTable.columnWidth(prevColumn) > 0) {
                                        prevItem  = invoiceItemsTable.itemAtCell(prevColumn, prevRow)
                                        if (prevItem) {
                                            break;
                                        }
                                    }
                                }
                                // Find previous item on the previous row
                                if (!prevItem) {
                                    prevRow--
                                    for (prevColumn = invoiceItemsTable.columns - 1; prevColumn >= 0; --prevColumn) {
                                        if (invoiceItemsTable.columnWidth(prevColumn) > 0) {
                                            prevItem  = invoiceItemsTable.itemAtCell(prevColumn, prevRow)
                                            if (prevItem) {
                                                break;
                                            }
                                        }
                                    }
                                }
                                if (prevItem) {
                                    let index = invoiceItemsModel.index(prevRow, prevColumn)
                                    invoiceItemsTable.selectionModel.setCurrentIndex(index, ItemSelectionModel.SelectCurrent)
                                    invoiceItemsTable.forceActiveFocus()
                                    return prevItem
                                }
                                return null
                            }

                            Timer {
                                // updateColDescrWidth() runs from onWidthChanged, and forceLayout() from
                                // inside a layout pass is re-entrant, undefined per Qt docs. A 0-interval
                                // timer runs it after, and coalesces the width changes of a resize.
                                id: updateColDescrWidthTimer
                                interval: 0
                                repeat: false
                                onTriggered: invoiceItemsTable.applyColDescrWidth()
                            }

                            function updateColDescrWidth() {
                                updateColDescrWidthTimer.restart()
                            }

                            function applyColDescrWidth() {
                                let colDescriptionIndex = 4
                                let headerColDescription = invoiceItemsModel.headers[colDescriptionIndex]
                                if (!headerColDescription || width <= 0)
                                    return
                                if (columnWidthProvider(colDescriptionIndex) <= 0)
                                    return // Description hidden in this view: nothing to size

                                /* Through baseColumnWidth(), NOT contentWidth and not the
                                   provider: contentWidth is the layout on screen and the two
                                   disagree after a view switch - mixing them blew Description
                                   up, and it was saved. */
                                let otherColumnsWidth = 0
                                let visibleColumns = 0
                                for (let col = 0; col < invoiceItemsModel.headers.length; ++col) {
                                    let colWidth = baseColumnWidth(col)
                                    if (colWidth > 0) {
                                        ++visibleColumns
                                        if (col !== colDescriptionIndex)
                                            otherColumnsWidth += colWidth
                                    }
                                }

                                /* Description takes what the other columns leave, up to a
                                   ceiling. */
                                let spacing = columnSpacing * Math.max(0, visibleColumns - 1)
                                let roomForDescription = width - otherColumnsWidth - spacing
                                let ceiling = 420 * Stylesheet.pixelScaleRatio

                                if (roomForDescription > ceiling && otherColumnsWidth > 0)
                                    columnStretch = (width - spacing - ceiling) / otherColumnsWidth
                                else
                                    columnStretch = 1

                                let newColDescriptionWidth = Math.max(200 * Stylesheet.pixelScaleRatio,
                                                                      Math.min(ceiling, roomForDescription))
                                let columnWidthId = 'width_' + headerColDescription.id
                                saveInvoiceItemColumnWidth(columnWidthId, newColDescriptionWidth)
                                // Relayout AFTER storing the new width: otherwise the view keeps the
                                // previous layout while columnWidthProvider() already reports the new one.
                                invoiceItemsTable.forceLayout()

                                // If the fresh layout still overflows, take the overflow off
                                // Description. Runs at most once: the new width is strictly smaller.
                                // Past the tolerance only - see overflowTolerance.
                                if (contentWidth > width + overflowTolerance) {
                                    let corrected = Math.max(200 * Stylesheet.pixelScaleRatio,
                                                             newColDescriptionWidth - (contentWidth - width))
                                    if (corrected < newColDescriptionWidth) {
                                        saveInvoiceItemColumnWidth(columnWidthId, corrected)
                                        invoiceItemsTable.forceLayout()
                                    }
                                }
                            }

                            Timer {
                                // Deferred like updateColDescrWidthTimer above: the request comes from a
                                // cell still handling a key press, which forceLayout() would resize in the
                                // middle of its own update. Zero interval also merges the requests.
                                id: updateRowHeightsTimer
                                interval: 0
                                repeat: false
                                onTriggered: {
                                    invoiceItemsTable.forceLayout()
                                    invoiceItemsTable.signalUpdateRowHeights++
                                }
                            }

                            function updateRowHeights() {
                                updateRowHeightsTimer.restart()
                            }
                            }

                        StyledMenu {
                            /* The commands for one row, from the ⋮ in the row number cell.
                               Each entry calls the function its button calls. The trailing "*"
                               row does not exist yet, so there is nothing there to remove or
                               move. */
                            id: itemRowMenu

                            property int targetRow: -1

                            /* Whether the row the menu was opened on is the trailing "*" one.

                               signalInvoiceChanged is read although nothing is done with it:
                               what tells the "*" row from the others is the number of items,
                               and an array that grows notifies nothing. Without it this was
                               worked out again only when targetRow took a new value - so
                               adding a row from the "*" row and opening the menu there again,
                               on what is now a row of its own, still answered that there was
                               nothing to remove. */
                            readonly property bool onNewRow: {
                                invoice.signalInvoiceChanged
                                return targetRow < 0 || invoiceItemsTable.isNewRow(targetRow)
                            }

                            StyledMenuItem {
                                iconName: "plus"
                                text: qsTr("Add")
                                onTriggered: invoiceItemsTable.addItemRow(itemRowMenu.targetRow)
                            }

                            StyledMenuItem {
                                /* Hidden on the trailing "*" row rather than drawn greyed
                                   out, which is how the three below it behave: one disabled
                                   entry among hidden ones reads as a command that has
                                   broken. */
                                iconName: "copy"
                                text: qsTr("Duplicate row")
                                visible: !itemRowMenu.onNewRow
                                onTriggered: invoiceItemsTable.duplicateItemRow(itemRowMenu.targetRow)
                            }

                            StyledMenuItem {
                                iconName: "arrow-up"
                                text: qsTr("Move up")
                                visible: !itemRowMenu.onNewRow && itemRowMenu.targetRow > 0
                                onTriggered: invoiceItemsTable.moveItemRowUp(itemRowMenu.targetRow, 0)
                            }

                            StyledMenuItem {
                                iconName: "arrow-down"
                                text: qsTr("Move Down")
                                visible: !itemRowMenu.onNewRow
                                         && itemRowMenu.targetRow + 2 < invoiceItemsTable.rows
                                onTriggered: invoiceItemsTable.moveItemRowDown(itemRowMenu.targetRow, 0)
                            }

                            StyledMenuSeparator {
                                visible: !itemRowMenu.onNewRow
                            }

                            StyledMenuItem {
                                iconName: "delete"
                                text: qsTr("Remove")
                                destructive: true
                                visible: !itemRowMenu.onNewRow
                                onTriggered: invoiceItemsTable.removeItemRow(itemRowMenu.targetRow)
                            }
                        }
                    }

                    Rectangle {
                        /* Where the two halves meet: a seam and not a border, since the
                           figures are what the rows come to. Laid down flat when the panel
                           stacks and the line has to separate two rows instead. */
                        color: Stylesheet.panelDividerColor
                        Layout.fillHeight: !window.compactLayout
                        Layout.fillWidth: window.compactLayout
                        Layout.preferredWidth: window.compactLayout ? 0 : 1
                        Layout.preferredHeight: window.compactLayout ? 1 : 0
                        /* Held off both ends rather than run the full height of the panel. */
                        Layout.topMargin: window.compactLayout ? 0 : Stylesheet.spacingBase
                        Layout.bottomMargin: window.compactLayout ? 0 : Stylesheet.spacingBase
                    }

                    Item {
                        /* The place the figures keep in the row, which never moves. The panel
                           itself sits inside it and slides down as the page is scrolled - see
                           updateFollow. Two items and not one because of the row: an item laid
                           out by a layout is put back where the layout wants it at the next
                           pass, whatever y it was given, so the one that moves must be a child
                           of the one the layout holds. */
                        id: totalsSlot

                        Layout.alignment: Qt.AlignTop
                        Layout.fillWidth: window.compactLayout
                        Layout.minimumWidth: 0
                        /* As narrow as its widest line allows, so the rest of the width goes
                           to the table - which is where the eleven columns are. */
                        Layout.preferredWidth: 250 * Stylesheet.pixelScaleRatio
                        // As tall as what it holds: the panel is out of the layout's hands.
                        Layout.preferredHeight: totalsPanel.implicitHeight
                        implicitHeight: totalsPanel.implicitHeight
                        ColumnLayout {
                            /* What the lines come to, beside the table rather than under it:
                               hanging under its trailing end they left the whole left half empty. */
                            id: totalsPanel

                            /* On a long document the figures used to be left behind at the top of
                               the panel while the rows went on past the foot of the window. They
                               follow the page down instead, as far as the last row of the table
                               and no further: what the lines come to is read against the lines,
                               and a figure out of sight is read against nothing.

                               It keeps no place of its own in the row - totalsSlot does that, and
                               never moves - so the y set here is nothing the layout will argue
                               with, and moving the panel cannot change what the row thinks of
                               it. */

                            // How far down the figures have been pushed to stay in sight.
                            property real followOffset: 0

                            function updateFollow() {
                                // Stacked under the table rather than beside it: it is already
                                // under the last row, and has nothing to follow.
                                followOffset = window.compactLayout ? 0
                                             : window.followOffsetOf(totalsSlot, height,
                                                                     Stylesheet.spacingBase)
                            }

                            onHeightChanged: updateFollow()
                            onYChanged: updateFollow()
                            Component.onCompleted: updateFollow()

                            Connections { // The page being scrolled
                                target: scrollView.contentItem
                                function onContentYChanged() { totalsPanel.updateFollow() }
                            }

                            Connections { // The table growing a row, or losing one
                                target: invoiceItemsTable
                                function onContentHeightChanged() { totalsPanel.updateFollow() }
                                function onHeightChanged() { totalsPanel.updateFollow() }
                            }

                            Connections { // The window being resized, the form relaid out
                                target: columnLayout
                                function onHeightChanged() { totalsPanel.updateFollow() }
                                function onWidthChanged() { totalsPanel.updateFollow() }
                            }

                            /* Inside the slot and not in the row, so this y is the panel's own
                               and stays where it is put. */
                            width: totalsSlot.width
                            y: followOffset
                            spacing: Stylesheet.spacingBase

                            StyledCard {
                                // The figures themselves, with no frame of their own: the panel
                                // around them is the frame.
                                id: totalsCard

                                plain: true
                                Layout.fillWidth: true
                                contentSpacing: Stylesheet.spacingTight

                                GridLayout {
                                    id: columnLayoutTotal

                                    /* Half the lines here are labels and half are fields - the
                                       discount and the deposit carry the name they are printed
                                       under. */
                                    readonly property real labelPadding: discount_description.leftPadding
                                    readonly property real valuePadding: total_amount.rightPadding

                                    columns: 2
                                    columnSpacing: Stylesheet.spacingBase
                                    rowSpacing: Stylesheet.spacingTight
                                    Layout.fillWidth: true

                                    StyledLabel {
                                        Layout.fillWidth: true
                                        leftPadding: columnLayoutTotal.labelPadding
                                        text: isVatModeVatNone ? qsTr("Subtotal") : isVatModeVatInclusive ? qsTr("Subtotal") : qsTr("Total Net")
                                    }

                                    StyledTextField {
                                        id: subtotal_amount
                                        readOnly: true
                                        borderless: true
                                        horizontalAlignment: Text.AlignRight
                                        Layout.preferredWidth: 90 * Stylesheet.pixelScaleRatio
                                        text: invoice.json ?
                                                  toLocaleNumberFormat(
                                                      (isVatModeVatNone || isVatModeVatInclusive) ?
                                                          invoice.json.billing_info.total_amount_vat_inclusive_before_discount :
                                                          invoice.json.billing_info.total_amount_vat_exclusive_before_discount,
                                                      true
                                                      ) : ""
                                    }

                                    RowLayout {
                                        // The discount as it is agreed - a percentage or an amount -
                                        // beside the name it is printed under.
                                        Layout.fillWidth: true
                                        spacing: Stylesheet.spacingTight

                                        StyledTextField {
                                            /* The reference every other line of this block is
                                               lined up against - see totalsLabelPadding. */
                                            id: discount_description
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 60 * Stylesheet.pixelScaleRatio
                                            text: getDiscountDescription()
                                            readOnly: invoice.isReadOnly
                                            /* Framed at rest like every other field, and not only
                                               once it is reached for: this is the name the
                                               discount is printed under and it can say anything. */
                                            filled: true

                                            onEditingFinished: {
                                                if (modified) {
                                                    setDiscountDescription(text)
                                                    if (!text) {
                                                        text = qsTr("Discount")
                                                    }
                                                }
                                            }

                                            function getDiscountDescription() {
                                                if (invoice.json && invoice.json.billing_info && invoice.json.billing_info.discount) {
                                                    if (invoice.json.billing_info.discount.description)
                                                        return invoice.json.billing_info.discount.description
                                                }
                                                return qsTr("Discount");
                                            }

                                            function setDiscountDescription(description) {
                                                if (!invoice.json)
                                                    return
                                                if (!invoice.json.billing_info)
                                                    invoice.json.billing_info = {}
                                                if (!invoice.json.billing_info.discount)
                                                    invoice.json.billing_info.discount = {}
                                                invoice.json.billing_info.discount.description = description
                                                    }
                                        }

                                        StyledTextField {
                                            id: discount_amount
                                            filled: true
                                            Layout.preferredWidth: 70 * Stylesheet.pixelScaleRatio
                                            readOnly: invoice.isReadOnly
                                            text: invoice.json ? getDiscount() : ""
                                            placeholderText: hovered && !text ? qsTr("30% or 30.00") : ""
                                            horizontalAlignment: Text.AlignRight

                                            onEditingFinished: {
                                                if (modified) {
                                                    let discount = parseDiscountFormat(text)
                                                    if (discount.isZero) {
                                                        delete invoice.json.billing_info.discount
                                                    } else if (discount.isPercentage) {
                                                        if (!invoice.json.billing_info.discount)
                                                            invoice.json.billing_info.discount = {}
                                                        delete invoice.json.billing_info.discount.percent
                                                        delete invoice.json.billing_info.discount.percent_vat_inclusive
                                                        delete invoice.json.billing_info.discount.percent_vat_exclusive
                                                        delete invoice.json.billing_info.discount.amount
                                                        delete invoice.json.billing_info.discount.amount_vat_inclusive
                                                        delete invoice.json.billing_info.discount.amount_vat_exclusive
                                                        if (!isVatModeVatInclusive) {
                                                           invoice.json.billing_info.discount.percent_vat_exclusive = discount.value
                                                        } else {
                                                           invoice.json.billing_info.discount.percent_vat_inclusive = discount.value
                                                        }
                                                    } else {
                                                        if (!invoice.json.billing_info.discount)
                                                            invoice.json.billing_info.discount = {}
                                                        delete invoice.json.billing_info.discount.percent
                                                        delete invoice.json.billing_info.discount.percent_vat_inclusive
                                                        delete invoice.json.billing_info.discount.percent_vat_exclusive
                                                        delete invoice.json.billing_info.discount.amount
                                                        delete invoice.json.billing_info.discount.amount_vat_inclusive
                                                        delete invoice.json.billing_info.discount.amount_vat_exclusive
                                                        if (!isVatModeVatInclusive) {
                                                            invoice.json.billing_info.discount.amount_vat_exclusive = discount.value
                                                        } else {
                                                            invoice.json.billing_info.discount.amount_vat_inclusive = discount.value
                                                        }
                                                            }
                                                    calculateInvoice()
                                                }
                                            }

                                            function getDiscount() {
                                                if (invoice.json && invoice.json.billing_info && invoice.json.billing_info.discount) {
                                                    if (invoice.json.billing_info.discount.percent) {
                                                        let value = invoice.json.billing_info.discount.percent
                                                        let dec = getDecimalsCount(value);
                                                        return Banana.Converter.toLocaleNumberFormat(value, dec, true) + "%"
                                                    } else if (invoice.json.billing_info.discount.percent_vat_inclusive) {
                                                        let value = invoice.json.billing_info.discount.percent_vat_inclusive
                                                        let dec = getDecimalsCount(value);
                                                        return Banana.Converter.toLocaleNumberFormat(value, dec, true) + "%"
                                                    } else if (invoice.json.billing_info.discount.percent_vat_exclusive) {
                                                        let value = invoice.json.billing_info.discount.percent_vat_exclusive
                                                        let dec = getDecimalsCount(value);
                                                        return Banana.Converter.toLocaleNumberFormat(value, dec, true) + "%"
                                                    } else if (invoice.json.billing_info.discount.amount_vat_inclusive) {
                                                        let value = invoice.json.billing_info.discount.amount_vat_inclusive
                                                        return toLocaleNumberFormat(value, false)
                                                    } else if (invoice.json.billing_info.discount.amount_vat_exclusive) {
                                                        let value = invoice.json.billing_info.discount.amount_vat_exclusive
                                                        return toLocaleNumberFormat(value, false)
                                                    } else if (invoice.json.billing_info.discount.amount) {
                                                        let value = invoice.json.billing_info.discount.amount
                                                        return toLocaleNumberFormat(value, false)
                                                    }
                                                }
                                                return ""
                                            }
                                        }
                                    }

                                    StyledTextField {
                                        id: invoice_totals_discount
                                        readOnly: true
                                        borderless: true
                                        horizontalAlignment: Text.AlignRight
                                        Layout.preferredWidth: 90 * Stylesheet.pixelScaleRatio
                                        text: toLocaleNumberFormat(invoice.json ? getDiscountAmount() : "", true)

                                        function getDiscountAmount() {
                                            let amount = ""
                                            if (invoice.json && invoice.json.billing_info) {
                                                if (isVatModeVatNone || isVatModeVatInclusive) {
                                                    if (invoice.json.billing_info.total_discount_vat_inclusive) {
                                                        amount = invoice.json.billing_info.total_discount_vat_inclusive
                                                    } else if (invoice.json.billing_info.discount && invoice.json.billing_info.discount.amount) {
                                                        amount = invoice.json.billing_info.discount.amount
                                                    }
                                                } else {
                                                    if (invoice.json.billing_info.total_discount_vat_exclusive) {
                                                        amount = invoice.json.billing_info.total_discount_vat_exclusive
                                                    } else if (invoice.json.billing_info.discount && invoice.json.billing_info.discount.amount) {
                                                        amount = invoice.json.billing_info.discount.amount
                                                    }
                                                }
                                            }
                                            if (amount)
                                                amount = Banana.SDecimal.invert(amount)
                                            return amount
                                        }
                                    }

                                    StyledLabel {
                                        Layout.fillWidth: true
                                        leftPadding: columnLayoutTotal.labelPadding
                                        visible: vattotal_amount.visible
                                        text: qsTr("VAT")
                                    }

                                    StyledTextField {
                                        id: vattotal_amount
                                        // Only where the prices are net: with VAT included in them
                                        // there is nothing to add on top.
                                        visible: !isVatModeVatNone && !isVatModeVatInclusive
                                        readOnly: true
                                        borderless: true
                                        horizontalAlignment: Text.AlignRight
                                        Layout.preferredWidth: 90 * Stylesheet.pixelScaleRatio
                                        text: toLocaleNumberFormat(
                                                  invoice.json ? invoice.json.billing_info.total_vat_amount : "",
                                                  true)
                                    }

                                    StyledLabel {
                                        Layout.fillWidth: true
                                        leftPadding: columnLayoutTotal.labelPadding
                                        text: qsTr("Rounding")
                                        visible: rounding_total_amounts.visible
                                    }

                                    StyledTextField {
                                        id: rounding_total_amounts
                                        // Only when it actually rounds something: a line of zeroes
                                        // says nothing and the totals are easier to read without it.
                                        visible: !isLocaleZero(text)
                                        readOnly: true
                                        borderless: true
                                        horizontalAlignment: Text.AlignRight
                                        Layout.preferredWidth: 90 * Stylesheet.pixelScaleRatio
                                        text: toLocaleNumberFormat(
                                                  invoice.json ? invoice.json.billing_info.total_rounding_difference : "",
                                                  true)
                                    }

                                    RowLayout {
                                        // What has already been paid, beside the name it is printed
                                        // under - written like the discount above it.
                                        Layout.fillWidth: true
                                        spacing: Stylesheet.spacingTight

                                        StyledTextField {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 60 * Stylesheet.pixelScaleRatio
                                            text: getDepositDescription()
                                            readOnly: invoice.isReadOnly
                                            // Framed at rest - see the discount above.
                                            filled: true

                                            onEditingFinished: {
                                                if (modified) {
                                                    setDepositDescription(text)
                                                    if (!text)
                                                        text = qsTr("Deposit")
                                                }
                                            }

                                            function getDepositDescription() {
                                                if (invoice.json && invoice.json.billing_info && invoice.json.billing_info.total_advance_payment_description) {
                                                    return invoice.json.billing_info.total_advance_payment_description
                                                }
                                                return qsTr("Deposit");
                                            }

                                            function setDepositDescription(description) {
                                                if (!invoice.json || !invoice.json.billing_info)
                                                    return
                                                invoice.json.billing_info.total_advance_payment_description = description
                                                setDocumentModified()
                                            }
                                        }

                                        StyledTextField {
                                            id: deposit_amount
                                            filled: true
                                            horizontalAlignment: Text.AlignRight
                                            Layout.preferredWidth: 70 * Stylesheet.pixelScaleRatio
                                            readOnly: invoice.isReadOnly
                                            text: toLocaleNumberFormat(invoice.json ? getDepositAmount() : "")

                                            onEditingFinished: {
                                                if (modified) {
                                                    let amount = ""
                                                    if (!isLocaleZero(text)) {
                                                        amount = toInternalNumberFormat(text)
                                                        amount = Banana.SDecimal.invert(amount)
                                                        amount = Banana.SDecimal.round(amount, {'decimals': getRoundingDecimals()})
                                                        }
                                                    invoice.json.billing_info.total_advance_payment = amount
                                                    calculateInvoice()
                                                }
                                            }

                                            function getDepositAmount() {
                                                if (invoice.json && invoice.json.billing_info && invoice.json.billing_info.total_advance_payment) {
                                                    return Banana.SDecimal.invert(invoice.json.billing_info.total_advance_payment)
                                                }
                                                return "";
                                            }
                                        }
                                    }

                                    StyledTextField {
                                        id: invoice_totals_deposit
                                        readOnly: true
                                        borderless: true
                                        horizontalAlignment: Text.AlignRight
                                        Layout.preferredWidth: 90 * Stylesheet.pixelScaleRatio
                                        text: invoice.json ? getDepositAmount() : ""

                                        function getDepositAmount() {
                                            if (invoice.json && invoice.json.billing_info && invoice.json.billing_info.total_advance_payment) {
                                                return toLocaleNumberFormat(invoice.json.billing_info.total_advance_payment)
                                            }
                                            return toLocaleNumberFormat("", true);
                                        }
                                    }

                                    Rectangle {
                                        /* Separates the grand total from the figures above. */
                                        Layout.columnSpan: 2
                                        Layout.fillWidth: true
                                        Layout.topMargin: 4 * Stylesheet.pixelScaleRatio
                                        Layout.preferredHeight: 1
                                        color: Stylesheet.separatorColor
                                    }

                                    StyledLabel {
                                        Layout.fillWidth: true
                                        leftPadding: columnLayoutTotal.labelPadding
                                        /* The name of the line, not the line itself. */
                                        font: Stylesheet.totalLabelFont
                                        // Plain: the blue of this dialog means "this can be
                                        // clicked", and a total is read.
                                        color: Stylesheet.textColor
                                        text: qsTr("Total") +
                                              (invoice.signalInvoiceChanged && invoice.json && invoice.json.document_info.currency ?
                                                   " " + invoice.json.document_info.currency.toLocaleUpperCase() : "")
                                    }

                                    StyledTextField {
                                        id: total_amount
                                        readOnly: true
                                        borderless: true
                                        horizontalAlignment: Text.AlignRight
                                        Layout.preferredWidth: 90 * Stylesheet.pixelScaleRatio
                                        text: toLocaleNumberFormat(invoice.json ? invoice.json.billing_info.total_to_pay : "", true)
                                        // The figure the whole document is about: same emphasis as the
                                        // total shown in the bar at the top of the window.
                                        font: Stylesheet.totalFont
                                        color: Stylesheet.textColor
                                    }
                                }
                            }
                            ColumnLayout { // How the total breaks down, in words
                                // Under the totals and aligned with them, because that is what they
                                // explain. Full sentences, so they take the width of the page and wrap.
                                Layout.fillWidth: true
                                spacing: Stylesheet.spacingTight

                                StyledLabel {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    horizontalAlignment: Text.AlignRight
                                    // Flush with the figures above, not with the edge of the
                                    // panel - see columnLayoutTotal.valuePadding.
                                    rightPadding: columnLayoutTotal.valuePadding
                                    wrapMode: Text.WordWrap
                                    visible: !isVatModeVatNone && text.length > 0

                                    // Figures, not the name of a field: read at full strength, like
                                    // the accounting details below it.
                                    color: Stylesheet.textColor
                                    text: invoice.json && invoice.json.billing_info.total_vat_rates ? getVatDetails() : ""

                                    function getVatDetails() {
                                        var vatDetails = "";
                                        var totalVatRatesLength = invoice.json.billing_info.total_vat_rates.length;
                                        for (var i = 0; i < totalVatRatesLength; i++) {
                                            var vatRatesObj = invoice.json.billing_info.total_vat_rates[i];
                                            var vatText = getVatRateDetails(vatRatesObj);
                                            if (vatDetails.length > 0)
                                                vatDetails += "\n";
                                            vatDetails += vatText;
                                        }
                                        if (invoice.json.billing_info.total_vat_rate_zero &&
                                                invoice.json.billing_info.total_vat_rate_zero.total_amount_vat_exclusive) {
                                            if (vatDetails.length > 0)
                                                vatDetails += "\n";
                                            vatDetails += getVatRateDetails(invoice.json.billing_info.total_vat_rate_zero);
                                                }
                                        return vatDetails;
                                    }

                                    function getVatRateDetails(vatRateObj) {
                                        var vatText = qsTr("VAT %1% %4 %2 (%4 %3)");
                                        vatText = vatText.replace("%1", vatRateObj["vat_rate"] ? vatRateObj["vat_rate"] : "0");
                                        vatText = vatText.replace("%2", Banana.Converter.toLocaleNumberFormat(vatRateObj["total_vat_amount"], invoice.json.document_info.decimals_amounts, true));
                                        vatText = vatText.replace("%3", Banana.Converter.toLocaleNumberFormat(vatRateObj["total_amount_vat_exclusive"], invoice.json.document_info.decimals_amounts, true));
                                        vatText = vatText.replace(/%4/g, (invoice.signalInvoiceChanged && invoice.json.document_info.currency ?
                                                                              invoice.json.document_info.currency.toUpperCase() : ""));
                                        return vatText;
                                    }
                                }

                                Text { // Accounting details
                                    id: accounting_details

                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    horizontalAlignment: Text.AlignRight
                                    // Flush with the figures above - see the VAT detail line.
                                    rightPadding: columnLayoutTotal.valuePadding
                                    wrapMode: Text.WordWrap

                                    color: Stylesheet.textColor
                                    text: invoice.json ? getAccountingDetails() : ""
                                    visible: text.length > 0

                                    function getAccountingDetails() {
                                        var accDetails = ""
                                        if (invoice.json && invoice.json.accounting_info) {
                                            if (invoice.signalInvoiceChanged && invoice.json.document_info.currency !== appAccountingSettings.value("base_currency", "CHF")) {
                                                // Accounting amount 1'200 EUR (1 EUR / 1.2 CHF)
                                                var amount_acc_currency = Banana.Converter.toLocaleNumberFormat(invoice.json.accounting_info.amount)
                                                var multiplier = invoice.json.accounting_info.multiplier ? invoice.json.accounting_info.multiplier : "1.00"
                                                var exchangeRate = Banana.Converter.toLocaleNumberFormat(invoice.json.accounting_info.exchange_rate, 4)
                                                accDetails = "Base currency total %1 %2 (%3 %4 / %5 %6)".arg(amount_acc_currency).arg(invoice.json.accounting_info.currency)
                                                if (Banana.SDecimal.sign(multiplier) >= 0) {
                                                    if (Banana.SDecimal.compare(multiplier, "1") === 0)
                                                        multiplier = "1"
                                                    accDetails = accDetails.arg(multiplier).arg(invoice.json.document_info.currency)
                                                    accDetails = accDetails.arg(exchangeRate).arg(invoice.json.accounting_info.currency)
                                                } else {
                                                    multiplier = Banana.SDecimal.invert(multiplier)
                                                    if (Banana.SDecimal.compare(multiplier, "1") === 0)
                                                        multiplier = "1"
                                                    accDetails = accDetails.arg(exchangeRate).arg(invoice.json.document_info.currency)
                                                    accDetails = accDetails.arg(multiplier).arg(invoice.json.accounting_info.currency)
                                                }
                                            }
                                        }
                                        return accDetails
                                    }

                                    function update() {
                                        text = getAccountingDetails()
                                    }
                                }
                            }
                        }
                    } // the place the figures keep
                    } // the two halves of the panel
                }

                /* No panel for the closing text here. It is written with the other two, in
                   the Texts panel above the table - see there. */

                StyledCard {
                    /* The only field of this dialog that never reaches the document: notes to
                       self, kept in the file. */
                    title: qsTr("Internal notes")
                    subtitle: qsTr("not printed")
                    Layout.fillWidth: true
                    collapsible: true
                    // Opens by itself on a document that has notes, like the other folded
                    // groups of the form.
                    expanded: invoice.signalInvoiceChanged && invoice.json ?
                                  Boolean(invoice.json.internalNote) : false

                    StyledTextArea {
                        id: invoice_internal_notes
                        filled: true
                        Layout.minimumHeight: 60 * Stylesheet.pixelScaleRatio
                        Layout.fillWidth: true
                        text: invoice.json && invoice.json.internalNote ? invoice.json.internalNote : ""
                        readOnly: invoice.isReadOnly
                        onEditingFinished: {
                            if (modified) {
                                invoice.json.internalNote = text
                                setDocumentModified()
                            }
                        }
                    }
                }

            }
        }
    }

    // Dialogs

    NotificationPopUp {
        /* Bottom right, over the foot of the form - which ends where the bar with Save and
           Close begins, so it never covers it. In the middle of that edge on a narrow window,
           where a corner says nothing. */
        id: notificationPopUp
        centered: window.compactLayout
        /* Clear of the scroll bar, which is always drawn and is part of the width of this
           widget: measured against the edge of the window, the toast sat with its corner under
           the bar. */
        rightInset: scrollView.scrollBarWidth
    }

    SimpleMessageDialog { // Error message dialog
        id: errorMessageDialog
        visible: false
    }

    SimpleMessageDialog {
        /* A predefined text chosen for a field that is not empty. Three answers and not
           two: the text that is there may be worth keeping, with the new one after it. */
        id: dlgPredefinedTextConflict

        visible: false
        kind: "warning"
        title: qsTr("The field already contains a text")
        text: qsTr("Do you want to replace what is written, or add the predefined text after it?")
        confirmText: qsTr("Replace")
        discardText: qsTr("Add after")
        cancelText: qsTr("Cancel")

        onAccepted: window.writePredefinedText(window.pendingTextTarget,
                                               window.pendingTextContent, false)
        onDiscarded: window.writePredefinedText(window.pendingTextTarget,
                                                window.pendingTextContent, true)
    }

    DlgLincense {
        id: dlgLicense
        visible: false
    }

    DlgNewContact {
        id: dlgNewContact
        visible: false
        centered: window.compactLayout

        onContactConfirmed: function(contactId) {
            if (!invoice.json || !invoice.json.customer_info)
                return

            let customerInfo = invoice.json.customer_info
            let documentInfo = invoice.json.document_info

            /* The discount comes from the totals of this document, where it is a percentage of
               the whole invoice - the same figure the contact would have handed back when it
               was picked. */
            let fields = Contacts.contactRowFieldsGet(
                    contactId, customerInfo,
                    documentInfo ? documentInfo.locale : "",
                    documentInfo ? documentInfo.currency : "",
                    window.documentDiscountPercentage)

            if (!invoice.addContact(fields))
                return

            // Kept here as well, in case the row could not be written yet - see createdContacts.
            createdContacts[contactId] = JSON.parse(JSON.stringify(customerInfo))

            invoice.json.customer_info.number = contactId

            // Added to the selector by hand: its list is read once from the Contacts table
            // and is not read again when a row is written to it.
            customerAddressesModel.append({
                'key': contactId,
                'descr': Contacts.contactBriefDescriptionFromCustomerInfo(contactId, customerInfo),
                'search': ''
            })
            address_customer_selector.setCurrentKey(contactId)

            setDocumentModified()
            notify(qsTr("Contact created"))
        }
    }

    // Document methods
    function isWithoutVat() {
        if (invoice.json && invoice.json.document_info.vat_mode === "vat_none") {
            return true
        }
        return false
    }

    function arePricesVatExclusive() {
        if (invoice.json && invoice.json.document_info.vat_mode === "vat_excl") {
            return true
        }
        return false
    }

    function getRoundingDecimals() {
        if (invoice.json && invoice.json.document_info.decimals_amounts !== null) {
            if (invoice.json.document_info.decimals_amounts >= 0) {
                return invoice.json.document_info.decimals_amounts
            }
        }
        return Banana.document.rounding.decimals
    }

    function setDocumentLocale(lang) {
        if (lang) {
            let curLang = invoice.json.document_info.locale;
            if (curLang !== lang) {
                // Update document title if not modified
                let docNr = invoice.json.document_info.number;
                let defaultTitle = Invoice.invoiceGetTitle(invoice.isEstimate(), docNr, curLang);
                if (defaultTitle === invoice.json.document_info.description) {
                    // Update document title
                    let newDescription = Invoice.invoiceGetTitle(invoice.isEstimate(), docNr, lang);
                    invoice_description.text = newDescription;
                    invoice.json.document_info.description = newDescription;
                }
            }
            invoice.json.document_info.locale = lang;
            invoiceUpdateCustomFields();
            setDocumentModified()
        }
    }

    function setDocumentCurrency(currency) {
        let defaultCurrency = appSettings.data.new_documents.currency
        if (currency) {
            let curCurrency = invoice.json.document_info.currency
            if (curCurrency !== currency) {
                // Update currency
                invoice.json.document_info.currency = currency
            }
            setDocumentModified()
        } else {
            invoice.json.document_info.currency = defaultCurrency
            setDocumentModified()
        }
    }

    /* The discount agreed with the customer, taken from the contact when the customer is
       chosen, like the currency and the payment term above. */
    /* Scrolls the page until the given item is in sight, and no further. */
    function scrollIntoView(item) {
        if (!item || !scrollView.contentItem)
            return

        let topInContent = item.mapToItem(columnLayout, 0, 0).y
        let bottomInContent = topInContent + item.height
        let viewTop = scrollView.contentItem.contentY
        let viewHeight = scrollView.availableHeight
        let margin = Stylesheet.defaultMargin

        if (topInContent < viewTop + margin)
            scrollView.contentItem.contentY = Math.max(0, topInContent - margin)
        else if (bottomInContent > viewTop + viewHeight - margin)
            scrollView.contentItem.contentY =
                    Math.min(Math.max(0, columnLayout.height - viewHeight),
                             bottomInContent - viewHeight + margin)
    }

    /** Takes the percentage discount off the document, whichever VAT mode wrote it, and
        leaves everything else of the discount - an amount, the description - as it is. */
    function clearDocumentDiscountPercentage() {
        if (!invoice.json || !invoice.json.billing_info || !invoice.json.billing_info.discount)
            return

        let discount = invoice.json.billing_info.discount
        if (discount.percent === undefined && discount.percent_vat_inclusive === undefined
                && discount.percent_vat_exclusive === undefined)
            return

        delete discount.percent
        delete discount.percent_vat_inclusive
        delete discount.percent_vat_exclusive

        // Nothing left of it: the key itself goes, as the Discount field does when emptied.
        if (Object.keys(discount).length === 0)
            delete invoice.json.billing_info.discount

        setDocumentModified()
        calculateInvoice()
    }

    function setDocumentDiscountPercentage(percentage) {

        // Used as it comes: a column of Contacts is read in the internal format, whatever was
        // typed into it and however the locale shows it, which is the format the discount is
        // stored in - see InvoiceDiscountPercentage in main.js, read the same way.
        /* A contact with no discount agreed clears the one the contact before it put on the
           document: the percentage is the contact's term, and leaving it behind would charge
           the new contact a discount that is not theirs - announced, on top of that, by the
           "Customer discount" link. A discount typed in as an amount is not one of these
           terms and is left alone. */
        if (!percentage || Banana.SDecimal.isZero(percentage)) {
            clearDocumentDiscountPercentage()
            return
        }

        if (!invoice.json.billing_info)
            invoice.json.billing_info = {}
        if (!invoice.json.billing_info.discount)
            invoice.json.billing_info.discount = {}

        // One of these keys at a time, as the Discount field does: which one is decided by
        // the VAT mode, and a leftover from another mode would be counted as well.
        delete invoice.json.billing_info.discount.percent
        delete invoice.json.billing_info.discount.percent_vat_inclusive
        delete invoice.json.billing_info.discount.percent_vat_exclusive
        delete invoice.json.billing_info.discount.amount
        delete invoice.json.billing_info.discount.amount_vat_inclusive
        delete invoice.json.billing_info.discount.amount_vat_exclusive

        if (!isVatModeVatInclusive)
            invoice.json.billing_info.discount.percent_vat_exclusive = percentage
        else
            invoice.json.billing_info.discount.percent_vat_inclusive = percentage

        setDocumentModified()
        calculateInvoice()
            }

    function setDocumentDueDate(paymentTermInDays) {
        let defaultPaymentTerm = appSettings.data.new_documents.payment_term_days;
        if (paymentTermInDays) {
            let curPaymentTermInDays = dateDiff(invoice.json.document_info.date, invoice.json.payment_info.due_date)
            if (curPaymentTermInDays !== Number(paymentTermInDays)) {
                // Update due date
                invoice.json.payment_info.due_date = dateAdd(invoice.json.document_info.date, paymentTermInDays)
                setDocumentModified()
            }
        } else {
            invoice.json.payment_info.due_date = dateAdd(invoice.json.document_info.date, defaultPaymentTerm)
            setDocumentModified()
        }
    }

    function setDocumentModified() {
        invoice.setIsModified(true)
    }

    function setAddressModified() {
        updateViewAddress()
        setDocumentModified()
    }

    function emptyInvoiceItem() {
        var invoiceItem = {
            "description": "",
            "item_type": "",
            "mesure_unit": "",
            "number": "",
            "quantity": "",
            "unit_price": {}
        };

        if (isVatModeVatInclusive) {
            invoiceItem.unit_price.amount_vat_inclusive = ""
            invoiceItem.unit_price.amount_vat_exclusive = null
        } else {
            invoiceItem.unit_price.amount_vat_inclusive = null
            invoiceItem.unit_price.amount_vat_exclusive = ""
        }
        return invoiceItem;
    }

    function invoiceItemToModelItem(invoiceItem, row) {
        var modelItem = {
            'row': row,
            'item_type' : "",
            'number': "",
            'date': "",
            'description' : "",
            'quantity' : "",
            'price' : "",
            'mesure_unit' : "",
            'discount' : "",
            'vat_rate' : "",
            'vat_code' : "",
            'total' : ""
        }

        if (invoiceItem) {
            // Don't let assign 'null' if not the table will not show any text afterwards
            modelItem.item_type = invoiceItem.item_type ? invoiceItem.item_type : ""
            modelItem.number = invoiceItem.number ? invoiceItem.number : ""
            modelItem.date = invoiceItem.date ? invoiceItem.date : ""
            modelItem.description = invoiceItem.description ? invoiceItem.description : ""
            modelItem.quantity = invoiceItem.quantity ? invoiceItem.quantity : ""
            modelItem.mesure_unit = invoiceItem.mesure_unit ? invoiceItem.mesure_unit : ""
            if (invoiceItem.unit_price) {
                if (isVatModeVatNone) {
                    modelItem.price = invoiceItem.unit_price.amount_vat_inclusive ? invoiceItem.unit_price.amount_vat_inclusive : ""
                    modelItem.total = invoiceItem.total_amount_vat_inclusive ? invoiceItem.total_amount_vat_inclusive : ""

                } else {
                    modelItem.vat_rate = invoiceItem.unit_price.vat_rate ? invoiceItem.unit_price.vat_rate : ""
                    modelItem.vat_code = invoiceItem.unit_price.vat_code ? invoiceItem.unit_price.vat_code : ""
                    if (isVatModeVatInclusive) {
                        if (invoiceItem.unit_price.amount_vat_inclusive)
                            modelItem.price = invoiceItem.unit_price.amount_vat_inclusive ? invoiceItem.unit_price.amount_vat_inclusive : ""
                        else
                            modelItem.price = invoiceItem.unit_price.calculated_amount_vat_inclusive ? invoiceItem.unit_price.calculated_amount_vat_inclusive : ""
                        modelItem.total = invoiceItem.total_amount_vat_inclusive ? invoiceItem.total_amount_vat_inclusive : ""
                    } else {
                        if (invoiceItem.unit_price.amount_vat_exclusive)
                            modelItem.price = invoiceItem.unit_price.amount_vat_exclusive ? invoiceItem.unit_price.amount_vat_exclusive : ""
                        else
                            modelItem.price = invoiceItem.unit_price.calculated_amount_vat_exclusive ? invoiceItem.unit_price.calculated_amount_vat_exclusive : ""
                        modelItem.total = invoiceItem.total_amount_vat_exclusive ? invoiceItem.total_amount_vat_exclusive : ""
                    }
                }

            } else {
                modelItem.vat_rate = ""
                modelItem.vat_code = ""
                modelItem.price = ""
                modelItem.total = ""
                modelItem.quantity = ""

            }

            if (invoiceItem.discount) {
                if (invoiceItem.discount.percent) {
                    modelItem.discount = invoiceItem.discount.percent + "%"
                } else if (invoiceItem.discount.amount) {
                    modelItem.discount = invoiceItem.discount.amount
                } else {
                    modelItem.discount = ""
                }
            } else {
                modelItem.discount = ""
            }

        }

        return modelItem
    }

    function addItemToInvoice(invoiceItem) {
        if (invoiceItem) {
            if (invoiceItemsTable.currentRow < 0) {
                invoice.json.items.push(invoiceItem)
            } else {
                invoice.json.items.splice(invoiceItemsTable.currentRow, 0, invoiceItem)
            }
            calculateInvoice()
            invoiceItemsTable.selection.clear()
            invoiceItemsTable.currentRow = insertPos
            invoiceItemsTable.selection.select(insertPos)
        }
    }

    // Address methods
    function addressToModelAddress(addressRow) {
        var invoiceAddress = {
            'number': addressRow.ContactId,
            'courtesy' : addressRow.ContactSalutation,
            'business_name' : addressRow.ContactOrganisation,
            'first_name' : addressRow.ContactFirstName,
            'last_name' : addressRow.ContactLastName,
            'address1' : addressRow.ContactAddress1,
            'building_number' : addressRow.ContactBuildingNumber,
            'address2' : addressRow.ContactAddress2,
            'address3' : addressRow.ContactAddress3,
            'postal_code' : addressRow.ContactPostalCode,
            'city' : addressRow.ContactCity,
            'country' : addressRow.ContactCountry,
            'vat_number' : addressRow.ContactVatNumber,
            'fiscal_number' : addressRow.ContactFiscalNumber,
            'phone' : addressRow.ContactPhone,
            'mobile' : addressRow.ContactMobile,
            'email' : addressRow.ContactEmail,
        }
        return invoiceAddress
    }


    // View methods

    function loadCustomerAddresses() {
        customerAddressesModel.clear()
        customerAddressesModel.append({'key': '','descr': ''})
        var contacts = Contacts.contactsAddressesGet()
        for (var i = 0; i < contacts.length; ++i) {
            customerAddressesModel.append(contacts[i])
        }
        }

    function loadItems() {
        itemsModel.clear();
        itemsModel.append({'key': '','descr': ''})
        var items = Items.itemsGet()
        for (var i = 0; i < items.length; ++i) {
            itemsModel.append(items[i]);
        }
        }

    function loadLanguages() {
        // Get default languages
        var languages = {
            'de' : {"englishName":  'German', "nativeName": 'Deutsch'},
            'en' : {"englishName":  'English', "nativeName": 'English'},
            'es' : {"englishName":  'Spanish', "nativeName": 'Español'},
            'fr' : {"englishName":  'French', "nativeName": 'Français'},
            'it' : {"englishName":  'Italian', "nativeName": 'Italiano'},
            'nl' : {"englishName":  'Dutch', "nativeName": 'Nederlands'},
            'pt' : {"englishName":  'Portuguese', "nativeName": 'Portuguese'},
            'ru' : {"englishName":  'Russian', "nativeName": 'Русский'},
            'zh' : {"englishName":  'Chinese', "nativeName": '简体中文'}
            }

        // Fill default languages with the customer languages
        let contactsLocales = contactsLocalesGet()
        let contactsLanguagesCodes = Object.keys(contactsLocales);
        for (let i = 0; i < contactsLanguagesCodes.length; ++i) {
            let langCode = contactsLanguagesCodes[i]
            if (!languages[langCode]) {
                languages[langCode] = contactsLocales[langCode]
            }
        }

        // Sort languages by code and fill the model
        let languagesCodes = Object.keys(languages).sort();
        for (let i = 0; i < languagesCodes.length; ++i) {
            let langCode = languagesCodes[i]
            let language = languages[langCode];
            languagesModel.append({key: langCode, descr: language.nativeName})
            }
    }

    function loadCurrencies() {
        // Get default currencies
        var currencies = {
            'CHF' : {"descr":  qsTr('Swiss Franc')},
            'EUR' : {"descr":  qsTr('Euro')},
            'USD' : {"descr":  qsTr('US Dollar')},
            }

        // Fill default currencies with the customer currencies
        /** let contactsCurrencies = contactsCurrenciesGet() let contactsLanguagesCodes =
            Object.keys(contactsCurrencies); for (let i = 0; i < contactsLanguagesCodes.length;
            ++i) { let currencyCode = contactsLanguagesCodes[i] if (!currencies[currencyCode]) {
            currencies[currencyCode] = contactsCurrencies[currencyCode] } } */

        // Fill default currencies with the invoices currencies
        /** let invoicesCurrencies = invoicesCurrenciesGet() let invoicesLanguagesCodes =
            Object.keys(invoicesCurrencies); for (let i = 0; i < invoicesLanguagesCodes.length;
            ++i) { let currencyCode = contactsLanguagesCodes[i] if (!currencies[currencyCode]) {
            currencies[currencyCode] = invoicesCurrencies[currencyCode] } } */

        // Sort languages by code and fill the model
        currenciesModel.clear()
        let currenciesAbbreviations = Object.keys(currencies).sort();
        for (let i = 0; i < currenciesAbbreviations.length; ++i) {
            let currencyCode = currenciesAbbreviations[i]
            currenciesModel.append({key: currencyCode, descr: currencies[currencyCode].descr})
            }
    }

    function loadTaxRates() {
        taxRatesModel.clear();
        taxRatesModel.append(
                    {
                        'key': "",
                        'descr' : "",
                        'rate': ""
                    })
        var vatCodes = VatCodes.vatCodesGet()
        for (var i = 0; i < vatCodes.length; ++i) {
            taxRatesModel.append(vatCodes[i]);
        }
    }

    /** How far down something that belongs with the rows has to be pushed to stay in sight as
        the page is scrolled: the names of the columns, the figures the rows come to.

        slot is the place it keeps, which never moves - see totalsSlot and headerSlot - and
        itemHeight is the height of what is being moved inside it. topMargin is the gap left
        above it: a hand's breadth for the figures, which stand on their own, and none for the
        names of the columns - anything left over the heading is a strip of the rows going by
        above it, which reads as a second table. Nought where nothing needs moving yet.

        Worked out when asked and not held in a binding: where an item sits on screen is the
        answer to a question put to the layout at that moment, and nothing notifies when that
        answer changes. The callers ask again on every scroll and on every change of the
        layout. */
    function followOffsetOf(slot, itemHeight, topMargin) {
        /* The table reports no height of its own - it draws its rows past its own foot - so
           the row holding it is no taller than the panel beside it, and anything worked out
           from that row would be nought. Its own height where it has one, what it draws
           where it has not. */
        let tableHeight = Math.max(invoiceItemsTable.height, invoiceItemsTable.contentHeight)

        // Both in the coordinates of the window, which have the scroll in them already.
        let slotTop = slot.mapToItem(scrollView.contentItem, 0, 0).y
        let rowsBottom = invoiceItemsTable.mapToItem(scrollView.contentItem, 0, tableHeight).y

        // Down to the top of the window, and never past the last row: neither the names of
        // the columns nor the totals mean anything away from the rows they belong to.
        let wanted = topMargin - slotTop
        let limit = rowsBottom - itemHeight - slotTop
        return Math.max(0, Math.min(wanted, limit))
    }

    function updateView() {
        /* The flag that keeps a paragraph open while it is still empty belongs to the document
           it was asked for: left standing, the next document walked to opened an empty box
           nobody had asked for. */
        beginTextRequested = false
        endTextRequested = false

        /* Decided once, as the document arrives, and not asked again while it is being typed
           into: a document that comes without an address opens its fields and keeps them
           open. Left to the summary alone, the panel shut the moment the first line written
           made one - the second field was gone before it could be typed in. */
        customerAddressEditing = customerAddressSummary.length === 0

        updateViewAddress()
        updateViewDocumentInfo()
        updateViewVatMode()
        updateViewItems()
        invoiceItemsTable.updateColDescrWidth();
    }

    function updateViewAddress() {
        if (!invoice.json)
            return

        address_business_name.text = invoice.json ? invoice.json.customer_info.business_name : ""
        address_business_unit.text = invoice.json && invoice.json.customer_info.business_unit ? invoice.json.customer_info.business_unit : ""
        address_business_unit_2.text = invoice.json && invoice.json.customer_info.business_unit2 ? invoice.json.customer_info.business_unit2 : ""
        address_business_unit_3.text = invoice.json && invoice.json.customer_info.business_unit3 ? invoice.json.customer_info.business_unit3 : ""
        address_business_unit_4.text = invoice.json && invoice.json.customer_info.business_unit4 ? invoice.json.customer_info.business_unit4 : ""
        address_courtesy.text = invoice.json.customer_info.courtesy ? invoice.json.customer_info.courtesy : ""
        address_first_name.text = invoice.json.customer_info.first_name
        address_last_name.text = invoice.json.customer_info.last_name
        address_address1.text = invoice.json.customer_info.address1 ? invoice.json.customer_info.address1 : ""
        address_building_number.text = invoice.json.customer_info.building_number ? invoice.json.customer_info.building_number : ""
        address_address2.text = invoice.json.customer_info.address2 ? invoice.json.customer_info.address2 : ""
        address_address3.text = invoice.json.customer_info.address3 ? invoice.json.customer_info.address3 : ""
        address_postal_code.text = invoice.json.customer_info.postal_code
        address_city.text = invoice.json.customer_info.city
        address_country_code.text = invoice.json.customer_info.country_code
        address_phone.text = invoice.json.customer_info.phone ? invoice.json.customer_info.phone : ""
        address_email.text = invoice.json.customer_info.email ? invoice.json.customer_info.email : ""
        address_vat_number.text = invoice.json.customer_info.vat_number ? invoice.json.customer_info.vat_number : ""
        address_fiscal_number.text = invoice.json.customer_info.fiscal_number ? invoice.json.customer_info.fiscal_number : ""
    }

    /* The number, the subject and the two dates of the document. Written here rather than
       bound to the json, as the address is: what the document says about itself changes while
       the json
       stays the same object - a document duplicated keeps its object and is given a new
       number and new dates - and a binding would not be worked out again. */
    /* ===== Which columns of the items table are shown =====

       One definition, read by the heading, the cells, the trailing row, the Columns menu and
       the keyboard: a column is told from the others by its id and never by where it sits,
       so hiding one cannot move another into its place. */

    /** The columns a document cannot be read without. They are in the menu as well, ticked
        and greyed, so that the list is the whole table and not a part of it. */
    readonly property var itemColumnsAlwaysShown: ['invoice_item_column_row_number',
                                                   'invoice_item_column_description',
                                                   'invoice_item_column_quantity',
                                                   'invoice_item_column_price',
                                                   'invoice_item_column_total']

    function isItemColumnFixed(columnId) {
        return itemColumnsAlwaysShown.indexOf(columnId) >= 0
    }

    /** What the user asked for, which is not always what is on screen: the VAT column is
        asked for here and refused by the document's VAT mode. Kept apart on purpose - a
        document without VAT must not erase the preference of the ones that have it. */
    function isItemColumnWanted(columnId) {
        if (isItemColumnFixed(columnId))
            return true

        let key = 'show_' + columnId
        let viewAppearance = appSettings.data.interface.invoice.views[currentView].appearance
        if (key in viewAppearance)
            return viewAppearance[key] === true

        let defaultViewAppearance = Settings.getDefaultSettings().interface.invoice.views[currentView].appearance
        if (key in defaultViewAppearance)
            return defaultViewAppearance[key] === true

        // A column nobody has ever had an opinion about is shown.
        return true
    }

    /** What is on screen. */
    function isItemColumnShown(columnId) {
        /* The VAT column follows the VAT mode first. On a document without VAT it could hold
           nothing that counts, and was a column of empty cells taking width from the
           description. */
        if (columnId === 'invoice_item_column_vat' && isVatModeVatNone)
            return false
        return isItemColumnWanted(columnId)
    }

    /** True for a column that can be put away: everything the menu offers. */
    function canHideItemColumn(columnId) {
        if (isItemColumnFixed(columnId))
            return false
        // Not offered on a document that has no VAT: there is nothing to show or hide.
        if (columnId === 'invoice_item_column_vat' && isVatModeVatNone)
            return false
        return true
    }

    function setItemColumnWanted(columnId, wanted) {
        if (!canHideItemColumn(columnId))
            return

        let viewAppearance = appSettings.data.interface.invoice.views[currentView].appearance
        viewAppearance['show_' + columnId] = (wanted === true)
        /* The settings are the document's appearance and not the document: a column put away
           must never make an invoice look as though it had been edited. appSettings.modified
           is what has them written out when the dialog closes. */
        appSettings.modified = true
        appSettings.signalItemsVisibilityChanged++
        relayoutItemsTable()
    }

    /** What a column is set to when nothing has been said about it: the value the extension
        ships with. */
    function itemColumnDefault(columnId) {
        let key = 'show_' + columnId
        let defaultViewAppearance = Settings.getDefaultSettings().interface.invoice.views[currentView].appearance
        if (key in defaultViewAppearance)
            return defaultViewAppearance[key] === true
        // A column the defaults say nothing about is shown.
        return true
    }

    /** Whether anything is left to restore: the command is there but out of reach while the
        table is already as it was shipped, so that pressing it can never do nothing. */
    function itemColumnsAtDefaults() {
        // Read so that the answer is worked out again after every change.
        let dummy = appSettings.signalItemsVisibilityChanged
        for (let i = 0; i < invoiceItemsModel.headers.length; ++i) {
            let header = invoiceItemsModel.headers[i]
            if (!canHideItemColumn(header.id))
                continue
            if (isItemColumnWanted(header.id) !== itemColumnDefault(header.id))
                return false
        }
        return true
    }

    /** The columns as the extension ships them. Only the table: nothing else in the settings
        is touched, and a column the VAT mode is keeping off screen is set all the same -
        what is restored is the preference, which that mode goes on overriding. */
    function restoreItemColumns() {
        let viewAppearance = appSettings.data.interface.invoice.views[currentView].appearance
        for (let i = 0; i < invoiceItemsModel.headers.length; ++i) {
            let header = invoiceItemsModel.headers[i]
            if (isItemColumnFixed(header.id))
                continue
            viewAppearance['show_' + header.id] = itemColumnDefault(header.id)
        }
        appSettings.modified = true
        appSettings.signalItemsVisibilityChanged++
        relayoutItemsTable()
    }

    function relayoutItemsTable() {
        /* The widths are read from the settings by a provider, and a provider is asked again
           only when the view is told to lay out again: nothing about a plain object in the
           settings notifies anybody. */
        invoiceItemsTable.forceLayout()
        invoiceItemsTable.updateColDescrWidth()
        /* A line of description may now wrap where it did not, or the other way round, so the
           height of the table is worked out again - see getTableHeigth. */
        invoiceItemsTable.signalUpdateTableHeight++
    }

    /** The columns the menu lists, in the order of the table. The row number is left out: it
        is the handle of the row rather than a column of the invoice, and it has no name to
        put in a list. */
    function itemColumnEntries() {
        // Read so that the list is built again when the mode or a preference changes.
        let dummy = appSettings.signalItemsVisibilityChanged + (isVatModeVatNone ? 1 : 0)
        let entries = []
        for (let i = 0; i < invoiceItemsModel.headers.length; ++i) {
            let header = invoiceItemsModel.headers[i]
            if (header.id === 'invoice_item_column_row_number')
                continue
            if (header.id === 'invoice_item_column_vat' && isVatModeVatNone)
                continue
            entries.push({
                'id': header.id,
                'title': header.title,
                'canHide': canHideItemColumn(header.id),
                'shown': isItemColumnShown(header.id)
            })
        }
        return entries
    }

    /** The names of the columns that are put away and are not empty. What the mark beside
        the Columns command is about: a discount nobody can see is still taken off the total. */
    function hiddenItemColumnsWithData() {
        let names = []
        /* Both counters are read before anything else, and read every time: which columns are
           hidden lives in a plain object in the settings, which notifies nobody, so without
           signalItemsVisibilityChanged the answer was worked out once and the mark stayed on
           after the column had been shown again. */
        if (!appSettings.signalItemsVisibilityChanged)
            return names
        if (!invoice.signalInvoiceChanged || !invoice.json || !invoice.json.items)
            return names

        /* Read from the rows of the table and not from the document: a row of the table is
           the document flattened into exactly the fields the columns stand for, while in the
           document a discount is an object and a price is three of them. */
        let rows = invoiceItemsModel.rows
        for (let i = 0; i < invoiceItemsModel.headers.length; ++i) {
            let header = invoiceItemsModel.headers[i]
            if (isItemColumnShown(header.id))
                continue

            for (let r = 0; r < rows.length; ++r) {
                let value = rows[r][header.role]
                /* Zero is nothing to report: a discount of 0 and no discount at all are the
                   same document. */
                if (value === undefined || value === null || value === "")
                    continue
                if (typeof value === 'number' && value === 0)
                    continue
                if (typeof value === 'string' && Number(value) === 0 && value.trim() !== "")
                    continue
                names.push(header.title)
                break
            }
        }
        return names
    }

    function updateViewDocumentInfo() {
        if (!invoice.json || !invoice.json.document_info)
            return

        invoice_number.text = invoice.json.document_info.number ?
                    invoice.json.document_info.number : "{invoice_no}"
        invoice_description.text = invoice.json.document_info.description ?
                    invoice.json.document_info.description : ""
        invoice_date.update()
        invoice_due_date.update()
    }

    function updateViewVatMode() {
        isVatModeVatNone = isWithoutVat();
        isVatModeVatInclusive = !arePricesVatExclusive()
    }

    /* Writes one cell of the items table model. TableModel.setData() takes (index, role,
       value) on Qt 6.8 and (index, value, role) from Qt 6.10, and the wrong order fails
       without a warning: edited cells went back to their previous value. New order first,
       then the old. */
    function setItemsModelDisplay(index, value) {
        if (!invoiceItemsModel.setData(index, value, "display"))
            invoiceItemsModel.setData(index, "display", value)
    }

    function updateViewItems() {
        var modelItem = null
        var modelIndex = 0;
        var jsonItemIndex = 0;

        // Aggiorna items esistenti
        for (modelIndex = 0, jsonItemIndex = 0; modelIndex < invoiceItemsModel.rowCount && jsonItemIndex < invoice.json.items.length; modelIndex++, jsonItemIndex++) {
            modelItem = invoiceItemToModelItem(invoice.json.items[jsonItemIndex], jsonItemIndex + 1)
            invoiceItemsModel.setRow(modelIndex, modelItem)
        }

        if (jsonItemIndex < invoice.json.items.length) {
            // Aggiungi nuovi items
            for (;jsonItemIndex < invoice.json.items.length; modelIndex++, jsonItemIndex++) {
                modelItem = invoiceItemToModelItem(invoice.json.items[jsonItemIndex], jsonItemIndex + 1)
                invoiceItemsModel.appendRow(modelItem)
            }
        } else if (invoiceItemsModel.rowCount > invoice.json.items.length) {
            // Rimuovi items cancellati
            invoiceItemsModel.removeRow(modelIndex, invoiceItemsModel.rowCount - invoice.json.items.length)
        }

        // Add new row
        let newRowItem = invoiceItemToModelItem(null, '*');
        invoiceItemsModel.appendRow(newRowItem)
    }

    function calculateInvoice() {
        if (invoice.calculate()) {
            updateView()
        } else {
            errorMessageDialog.text = invoice.errorString
            errorMessageDialog.visible = true
        }
    }

    function exportInvoice() {
        // ...
    }

    function setInvoiceCustomerAddress(invoice, address) {
        if (invoice && address) {
            if (!invoice.customer_info)
                invoice.customer_info = {}

            invoice.customer_info.number = address.number
            invoice.customer_info.courtesy = address.courtesy
            invoice.customer_info.business_name = address.business_name
            invoice.customer_info.first_name = address.first_name
            invoice.customer_info.last_name = address.last_name
            invoice.customer_info.address1 = address.address1
            invoice.customer_info.building_number = address.building_number
            invoice.customer_info.address2 = address.address2
            invoice.customer_info.address3 = address.address3
            invoice.customer_info.postal_code = address.postal_code
            invoice.customer_info.city = address.city
            invoice.customer_info.country_code = address.country_code
            invoice.customer_info.vat_number = address.vat_number
            invoice.customer_info.fiscal_number = address.fiscal_number
            invoice.customer_info.phone = address.phone
            invoice.customer_info.mobile = address.mobile
            invoice.customer_info.email = address.email
                }
    }

    function setInvoiceShippingAddress(invoice, address) {
        if (invoice && address) {
            if (!invoice.shipping_info)
                invoice.shipping_info = {}

            invoice.shipping_info.courtesy = address.courtesy
            invoice.shipping_info.business_name = address.business_name
            invoice.shipping_info.first_name = address.first_name
            invoice.shipping_info.last_name = address.last_name
            invoice.shipping_info.address1 = address.address1
            invoice.shipping_info.building_number = address.building_number
            invoice.shipping_info.address2 = address.address2
            invoice.shipping_info.address3 = address.address3
            invoice.shipping_info.postal_code = address.postal_code
            invoice.shipping_info.city = address.city
            invoice.shipping_info.country_code = address.country_code
            invoice.shipping_info.phone = address.phone
            invoice.shipping_info.mobile = address.mobile
            invoice.shipping_info.email = address.email
                }
    }

    function invoiceCompleteMissingFields(invoice) {
        if (!invoice)
            invoice = {}

        invoice.version = "1.0"

        if (!invoice.document_info)
            invoice.document_info = {}
        if (!invoice.document_info.decimals_amounts)
            invoice.document_info.decimals_amounts = 2
        if (!invoice.document_info.rounding_total)
            invoice.document_info.rounding_total = "0.05"

        if (!invoice.customer_info)
            invoice.customer_info = {}
        if (!invoice.customer_info.address)
            invoice.customer_info.address = {}

        if (!invoice.shipping_info)
            invoice.shipping_info = {}
        if (!invoice.shipping_info.address) {
            invoice.shipping_info.different_shipping_address = false
            invoice.shipping_info.address = {}
            }

        if (!invoice.items)
            invoice.items = []
            }

    function invoiceUpdateCustomFields() {

        // Read form custom fields
        let language = invoice && invoice.json && invoice.json.document_info && invoice.json.document_info.locale ?
                invoice.json.document_info.locale.substring(0,2) : Banana.document.locale.substring(0,2);
        let custom_fields = []
        if (invoice_custom_field_1.text) {
            custom_fields.push({
                                   'id': invoice_custom_field_1.customFieldId,
                                   "title": Settings.getTranslatedText(appSettings.data, "invoice_" + invoice_custom_field_1.customFieldId, language),
                                   "value": invoice_custom_field_1.text
                               });
        }
        if (invoice_custom_field_2.text) {
            custom_fields.push({
                                   'id': invoice_custom_field_2.customFieldId,
                                   "title": Settings.getTranslatedText(appSettings.data, "invoice_" + invoice_custom_field_2.customFieldId, language),
                                   "value": invoice_custom_field_2.text
                               });
        }
        if (invoice_custom_field_3.text) {
            custom_fields.push({
                                   'id': invoice_custom_field_3.customFieldId,
                                   "title": Settings.getTranslatedText(appSettings.data, "invoice_" + invoice_custom_field_3.customFieldId, language),
                                   "value": invoice_custom_field_3.text
                               });
        }
        if (invoice_custom_field_4.text) {
            custom_fields.push({
                                   'id': invoice_custom_field_4.customFieldId,
                                   "title": Settings.getTranslatedText(appSettings.data, "invoice_" + invoice_custom_field_4.customFieldId, language),
                                   "value": invoice_custom_field_4.text
                               });
        }
        if (invoice_custom_field_5.text) {
            custom_fields.push({
                                   'id': invoice_custom_field_5.customFieldId,
                                   "title": Settings.getTranslatedText(appSettings.data, "invoice_" + invoice_custom_field_5.customFieldId, language),
                                   "value": invoice_custom_field_5.text
                               });
        }
        if (invoice_custom_field_6.text) {
            custom_fields.push({
                                   'id': invoice_custom_field_6.customFieldId,
                                   "title": Settings.getTranslatedText(appSettings.data, "invoice_" + invoice_custom_field_6.customFieldId, language),
                                   "value": invoice_custom_field_6.text
                               });
        }
        if (invoice_custom_field_7.text) {
            custom_fields.push({
                                   'id': invoice_custom_field_7.customFieldId,
                                   "title": Settings.getTranslatedText(appSettings.data, "invoice_" + invoice_custom_field_7.customFieldId, language),
                                   "value": invoice_custom_field_7.text
                               });
        }
        if (invoice_custom_field_8.text) {
            custom_fields.push({
                                   'id': invoice_custom_field_8.customFieldId,
                                   "title": Settings.getTranslatedText(appSettings.data, "invoice_" + invoice_custom_field_8.customFieldId, language),
                                   "value": invoice_custom_field_8.text
                               });
        }

        // Keeps custom fields not present in the form
        if (invoice.json.document_info.custom_fields) {
            let implFields = [
                    'invoice_custom_field_1',
                    'invoice_custom_field_2',
                    'invoice_custom_field_3',
                    'invoice_custom_field_4',
                    'custom_field_1',
                    'custom_field_2',
                    'custom_field_3',
                    'custom_field_4',
                    'custom_field_5',
                    'custom_field_6',
                    'custom_field_7',
                    'custom_field_8',
                ]
            for (let i = 0; i < invoice.json.document_info.custom_fields; ++i) {
                if (implFields.indexOf(invoice.json.document_info.custom_fields[i].id) === -1) {
                    custom_fields.push(invoice.json.document_info.custom_fields[i]);
                }
            }
        }

        invoice.json.document_info.custom_fields = custom_fields;
    }

    // Convertion functions

    /** Return the number of decimals. */
    function getDecimalsCount(value) {
        if (value) {
            var separatorPos = value.indexOf('.')
            if (separatorPos > -1) {
                return value.length - separatorPos - 1
            }
        }
        return 0
    }

    function isLocaleZero(value) {
        if (!value)
            return true
        return Banana.SDecimal.isZero(Banana.Converter.toInternalNumberFormat(value))
    }

    function parseDiscountFormat(value) {
        let result = {
            'isZero': true,
            'isPercentage': false,
            'value': null
        }

        if (value.indexOf('%') >= 0) {
            result.isPercentage = true
            let perc = Banana.Converter.toInternalNumberFormat(value.substring(0, value.indexOf('%')))
            if (!Banana.SDecimal.isZero(perc)) {
                result.isZero = false
                result.value = perc
            }
        } else {
            result.isPercentage = false
            let amount = Banana.Converter.toInternalNumberFormat(value)
            if (!Banana.SDecimal.isZero(amount)) {
                result.isZero = false
                result.value = amount
            }
        }

        return result
    }

    function toLocaleNumberFormat(value, convZeroValues) {
        return Banana.Converter.toLocaleNumberFormat(value, getRoundingDecimals(), convZeroValues)
    }

    function toLocaleItemNumberFormat(value) {
        let dec = getDecimalsCount(value);
        return Banana.Converter.toLocaleNumberFormat(value, dec, false)
    }

    function toLocaleItemDiscountFormat(value) {
        if (value.indexOf('%') >= 0) {
            let perc = value.substring(0, value.indexOf('%'))
            if (!perc || perc.trim().length === 0)
                return ""
            let dec = getDecimalsCount(perc);
            return Banana.Converter.toLocaleNumberFormat(perc, dec, true) + "%"

        } else {
            if (!value || value.trim().length === 0)
                return ""
            let dec = getDecimalsCount(value);
            return Banana.Converter.toLocaleNumberFormat(value, dec, false)
        }
    }

    function toLocaleItemTotalFormat(value, row) {
        let convIfZero = false
        if (invoiceItemsModel && invoiceItemsModel.rowCount > row && row >= 0) {
            convIfZero = invoiceItemsModel.getRow(row).price && invoiceItemsModel.getRow(row).price.length > 0
        }
        return Banana.Converter.toLocaleNumberFormat(value, getRoundingDecimals(), convIfZero);
    }

    /* This method convert an iso date/time string to the local date/time format */
    function toLocaleDateTimeFormat(value) {
        if (!value || !value.length)
            return value

        var datetimeParts = value.split('T');
        if (datetimeParts.length === 2) {
            return Banana.Converter.toLocaleDateFormat(datetimeParts[0]) + " " +
                    Banana.Converter.toLocaleTimeFormat(datetimeParts[1])
        }
        return Banana.Converter.toLocaleDateFormat(datetimeParts[0])
    }

    /* This method convert a local amount to the interal amount format */
    function toInternalNumberFormat(value) {
        if (!value)
            return ""
        let retValue = Banana.Converter.toInternalNumberFormat(value)
        if (Banana.SDecimal.isZero(retValue))
            return ""
        var dec = getRoundingDecimals()
        retValue = Banana.SDecimal.round(retValue, {'decimals': dec})
        return retValue
        }

    /* This method convert a local amount to the interal amount format */
    function toInternalItemNumberFormat(value) {
        if (!value)
            return ""
        var amount = Banana.Converter.toInternalNumberFormat(value)
        if (Banana.SDecimal.isZero(amount))
            return ""
        if (getDecimalsCount(amount) < getRoundingDecimals()) {
            amount = Banana.SDecimal.round(amount, {'decimals': getRoundingDecimals()})
            }
        return amount
    }

    /* This method convert a local date/time string to the iso format */
    function toInternalDateTimeFormat(value) {
        if (!value || !value.length)
            return value;

        var datetimeParts = value.trim().split(' ');
        if (datetimeParts.length === 2) {
            return Banana.Converter.toInternalDateFormat(datetimeParts[0]) + "T" +
                    Banana.Converter.toInternalTimeFormat(datetimeParts[1])
        }
        return Banana.Converter.toInternalDateFormat(datetimeParts[0]);
    }

    function showHelp() {
        Banana.Ui.showHelp("dlginvoiceedit");
    }

    // Appearance methods

    /* There is no longer a field that the form hides: every one of them is shown, folded into
       its group at worst, so there is nothing left to ask about. */

    function saveInvoiceItemColumnWidth(columnId, width) {
        let viewAppearance = appSettings.data.interface.invoice.views[currentView].appearance
        viewAppearance[columnId] = width
    }

    }
