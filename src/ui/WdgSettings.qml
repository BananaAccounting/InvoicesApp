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

import "../base/settings.js" as Settings
import "../base/vatcodes.js" as VatCodes
import "../base/languages.js" as Languages
import "./components"

Item {
    id: root

    required property Invoice invoice
    required property AppSettings appSettings
    required property WdgInvoice wdgInvoice

    /* The widths a row of this page used to be built from - a label of 260, a control of
       220, the gap between them - are gone with the layout that needed them: a field now
       takes the width of its half of the grid. Only the one the buttons ask for is left. */
    property int styleButtonMinWidth: 140 * Stylesheet.pixelScaleRatio

    /* One column of fields instead of two, below the width at which both are still
       readable - about 520 points inside a panel. Measured on the scroll area and not on
       Screen, whose unit differs across devices. */
    readonly property bool compactLayout: scrollView.availableWidth > 0 &&
                                          scrollView.availableWidth < 560 * Stylesheet.pixelScaleRatio

    /* The text waiting to be deleted while the question is on screen. */
    property string pendingDeleteTextId: ""
    property string pendingDeleteTextName: ""

    /** Where a predefined text belongs, in one line: the field it is for, its language, and
        whether it is the one proposed first. */
    function predefinedTextSummary(text) {
        let parts = [text.target === "end" ? qsTr("End text") : qsTr("Begin text")]
        parts.push(text.lang ? Languages.getLanguageName(text.lang) : qsTr("All languages"))
        if (text.is_default)
            parts.push(qsTr("proposed first"))
        return parts.join(" · ")
    }

    property string programLanguage: Banana.application.locale.substring(0, 2)
    property string documentLanguage: invoice.json && invoice.json.document_info.locale && invoice.signalInvoiceChanged?
                                         invoice.json.document_info.locale.substring(0, 2) :
                                         programLanguage

    VatModesModel {
        id: vatModesModel
    }

    ListModel {
        id: taxCodesModel
    }

    Component.onCompleted: {
        loadTaxCodes()
    }

    ScrollView {
        id: scrollView
        clip: true

        // Only where there is something to scroll - see the same bar in WdgInvoice.
        ScrollBar.vertical.policy: ScrollBar.AsNeeded
        anchors.fill: parent
        anchors.margins: Stylesheet.defaultMargin

        readonly property real scrollBarWidth: ScrollBar.vertical.visible ?
                                                   ScrollBar.vertical.width : 0

        // Pinned to the viewport: left unset, a ScrollView takes its content width from the
        // widest child, here a label's full text on one line, and would then hand every
        // fillWidth below 700 points on a 400 point screen. Height is left alone.
        contentWidth: availableWidth - scrollBarWidth

        ColumnLayout {
            /* The page stops growing past a point and the margins grow instead, as the
               invoice form does: a setting in a field eight hundred points wide is no
               easier to read than one in a field three hundred points wide. */
            id: pageColumn

            readonly property real maximumPageWidth: 1200 * Stylesheet.pixelScaleRatio

            width: Math.min(maximumPageWidth, scrollView.contentWidth)
            x: Math.max(0, (scrollView.contentWidth - width) / 2)
            spacing: Stylesheet.defaultMargin

            StyledCard {
                /* One panel per group of settings, with its name and its mark in front of it -
                   the same panels the invoice form is made of. */
                iconName: "document"
                title: qsTr("New documents")
                Layout.fillWidth: true

                StyledLabel {
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                    Layout.minimumWidth: 200
                    text: qsTr("Changes to the following settings are applied to the current document and to future documents. If you only wish to change the current document use the Invoice tab.")
                }

                GridLayout {
                    /* Two fields to a row, each with its name over it. */
                    columns: root.compactLayout ? 1 : 2
                    columnSpacing: Stylesheet.spacingBase + Stylesheet.spacingTight
                    rowSpacing: Stylesheet.spacingBase + Stylesheet.spacingTight
                    Layout.fillWidth: true
                    // Set off from the paragraph above, which explains what the
                    // group does.
                    Layout.topMargin: Stylesheet.spacingBase

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: qsTr("Invoice title")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            property string trId: "new_invoice_title"
                            text: appSettings.signalTranslationsChanged ?
                                      Settings.getTranslatedText(appSettings.data, trId, programLanguage) :
                                      trId
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    dlgTranslations.trId = parent.trId
                                    dlgTranslations.appSettings = appSettings
                                    dlgTranslations.visible = true
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: qsTr("Estimate title")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            property string trId: "new_estimate_title"
                            text: appSettings.signalTranslationsChanged  ?
                                      Settings.getTranslatedText(appSettings.data, trId, programLanguage) :
                                      trId
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    dlgTranslations.trId = parent.trId
                                    dlgTranslations.appSettings = appSettings
                                    dlgTranslations.visible = true
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: qsTr("VAT mode")
                            wrapMode: Text.WordWrap
                        }

                        StyledKeyDescrComboBox {
                            Layout.fillWidth: true
                            id: settings_vat_mode

                            model: vatModesModel
                            editable: false
                            textRole: "descr"
                            listItemTextIncludesKey: false

                            Connections {
                                target: appSettings
                                function onDataChanged() {
                                    if (appSettings.data.new_documents.vat_mode) {
                                        settings_vat_mode.setCurrentKey(appSettings.data.new_documents.vat_mode)
                                    }
                                }
                            }

                            onCurrentKeySet: function(key, isExistingKey) {
                                appSettings.data.new_documents.vat_mode = key
                                appSettings.modified = true
                                invoice.setVatMode(key)
                                 wdgInvoice.calculateInvoice()
                             }
                         }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                         StyledLabel{
                             text: qsTr("Default VAT code")
                             wrapMode: Text.WordWrap
                         }

                         StyledKeyDescrComboBox {
                             Layout.fillWidth: true
                             id: settings_default_vat_code

                             model: taxCodesModel
                             editable: false
                             textRole: "descr"
                             listItemTextIncludesKey: true
                             displayTextIncludesKey: true
                             displayTextIncludesDescr: false;

                             Connections {
                                 target: appSettings
                                 function onDataChanged() {
                                     if (appSettings.data.new_documents.default_vat_code) {
                                         settings_default_vat_code.setCurrentKey(appSettings.data.new_documents.default_vat_code)
                                     }
                                 }
                             }

                             onCurrentKeySet: function(key, isExistingKey) {
                                 appSettings.data.new_documents.default_vat_code = key
                                 appSettings.modified = true
                            }
                        }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: qsTr("Currency")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            text: appSettings.data.new_documents.currency
                            onEditingFinished: {
                                if (modified) {
                                    appSettings.data.new_documents.currency = text
                                    appSettings.modified = true
                                    invoice.json.document_info.currency = text
                                    invoice.setIsModified(true)
                                    focus = false
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: qsTr("Decimals")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            text: appSettings.data.new_documents.decimals_amounts.toString()
                            validator: IntValidator{bottom: 0; top: 24;}
                            onEditingFinished: {
                                if (modified) {
                                    let decimals = Number(text)
                                    if (Number.isNaN(decimals)) {
                                        text: appSettings.data.new_documents.decimals_amounts.toString()
                                    } else {
                                        appSettings.data.new_documents.decimals_amounts = decimals
                                        appSettings.modified = true
                                        invoice.json.document_info.decimals_amounts = decimals
                                        invoice.setIsModified(true)
                                        wdgInvoice.calculateInvoice()
                                    }
                                    focus = false
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: qsTr("Total rounding")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            text: Banana.Converter.toLocaleNumberFormat(appSettings.data.new_documents.rounding_total)
                            validator: DoubleValidator{bottom: 0.00; top: 1.00; decimals: 24;}
                            onEditingFinished: {
                                if (modified) {
                                    let rouding = Banana.Converter.toInternalNumberFormat(text)
                                    appSettings.data.new_documents.rounding_total =rouding
                                    appSettings.modified = true
                                    invoice.json.document_info.rounding_total = rouding
                                    invoice.setIsModified(true)
                                    wdgInvoice.calculateInvoice()
                                    focus = false
                                }
                            }
                        }
                    }
                    Item {
                        /* Nothing beside the rounding, so the two durations under it stay
                           on one row: they are a pair. Only where there are two columns -
                           in one column an empty cell is a hole. */
                        visible: !root.compactLayout
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                    }


                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: qsTr("Invoice payment term (days)")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            text: appSettings.data.new_documents.payment_term_days
                            validator: IntValidator{bottom: 0; top: 3650;}
                            onEditingFinished: {
                                if (modified) {
                                    appSettings.data.new_documents.payment_term_days = text
                                    appSettings.modified = true
                                    focus = false
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: qsTr("Estimate validity (days)")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            text: appSettings.data.new_documents.estimate_validity_days
                            validator: IntValidator{bottom: 0; top: 3650;}
                            onEditingFinished: {
                                if (modified) {
                                    appSettings.data.new_documents.estimate_validity_days = text
                                    appSettings.modified = true
                                    focus = false
                                }
                            }
                        }
                    }

                }

            }

            StyledCard {
                iconName: "tag"
                title: qsTr("Invoice custom fields")
                Layout.fillWidth: true

                GridLayout {
                    /* Two fields to a row, each with its name over it. */
                    columns: root.compactLayout ? 1 : 2
                    columnSpacing: Stylesheet.spacingBase + Stylesheet.spacingTight
                    rowSpacing: Stylesheet.spacingBase + Stylesheet.spacingTight
                    Layout.fillWidth: true

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: addLicenseRequirementText(qsTr("Custom field 1"), "show_invoice_custom_field_1")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            property string trId: "invoice_custom_field_1"
                            Layout.alignment: Qt.AlignRight
                            text: appSettings.signalTranslationsChanged ?
                                      Settings.getTranslatedText(appSettings.data, trId, programLanguage) :
                                      trId
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    dlgTranslations.trId = parent.trId
                                    dlgTranslations.appSettings = appSettings
                                    dlgTranslations.visible = true
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: addLicenseRequirementText(qsTr("Custom field 2"), "show_invoice_custom_field_2")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            property string trId: "invoice_custom_field_2"
                            Layout.alignment: Qt.AlignRight
                            text: appSettings.signalTranslationsChanged ?
                                      Settings.getTranslatedText(appSettings.data, trId, programLanguage) :
                                      trId
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    dlgTranslations.trId = parent.trId
                                    dlgTranslations.appSettings = appSettings
                                    dlgTranslations.visible = true
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: addLicenseRequirementText(qsTr("Custom field 3"), "show_invoice_custom_field_3")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            property string trId: "invoice_custom_field_3"
                            Layout.alignment: Qt.AlignRight
                            text: appSettings.signalTranslationsChanged ?
                                      Settings.getTranslatedText(appSettings.data, trId, programLanguage) :
                                      trId
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    dlgTranslations.trId = parent.trId
                                    dlgTranslations.appSettings = appSettings
                                    dlgTranslations.visible = true
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: addLicenseRequirementText(qsTr("Custom field 4"), "show_invoice_custom_field_4")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            property string trId: "invoice_custom_field_4"
                            Layout.alignment: Qt.AlignRight
                            text: appSettings.signalTranslationsChanged ?
                                      Settings.getTranslatedText(appSettings.data, trId, programLanguage) :
                                      trId
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    dlgTranslations.trId = parent.trId
                                    dlgTranslations.appSettings = appSettings
                                    dlgTranslations.visible = true
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: addLicenseRequirementText(qsTr("Custom field 5"), "show_invoice_custom_field_5")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            property string trId: "invoice_custom_field_5"
                            Layout.alignment: Qt.AlignRight
                            text: appSettings.signalTranslationsChanged ?
                                      Settings.getTranslatedText(appSettings.data, trId, programLanguage) :
                                      trId
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    dlgTranslations.trId = parent.trId
                                    dlgTranslations.appSettings = appSettings
                                    dlgTranslations.visible = true
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: addLicenseRequirementText(qsTr("Custom field 6"), "show_invoice_custom_field_6")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            property string trId: "invoice_custom_field_6"
                            Layout.alignment: Qt.AlignRight
                            text: appSettings.signalTranslationsChanged ?
                                      Settings.getTranslatedText(appSettings.data, trId, programLanguage) :
                                      trId
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    dlgTranslations.trId = parent.trId
                                    dlgTranslations.appSettings = appSettings
                                    dlgTranslations.visible = true
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: addLicenseRequirementText(qsTr("Custom field 7"), "show_invoice_custom_field_7")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            property string trId: "invoice_custom_field_7"
                            Layout.alignment: Qt.AlignRight
                            text: appSettings.signalTranslationsChanged ?
                                      Settings.getTranslatedText(appSettings.data, trId, programLanguage) :
                                      trId
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    dlgTranslations.trId = parent.trId
                                    dlgTranslations.appSettings = appSettings
                                    dlgTranslations.visible = true
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        /* Both halves of a row the same width: without a preferred width
                           the grid shares the room in proportion to what each cell asks
                           for, which is the width of the longest name in it. */
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: Stylesheet.spacingTight

                        StyledLabel{
                            text: addLicenseRequirementText(qsTr("Custom field 8"), "show_invoice_custom_field_8")
                            wrapMode: Text.WordWrap
                        }

                        StyledTextField {
                            Layout.fillWidth: true
                            property string trId: "invoice_custom_field_8"
                            Layout.alignment: Qt.AlignRight
                            text: appSettings.signalTranslationsChanged ?
                                      Settings.getTranslatedText(appSettings.data, trId, programLanguage) :
                                      trId
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    dlgTranslations.trId = parent.trId
                                    dlgTranslations.appSettings = appSettings
                                    dlgTranslations.visible = true
                                }
                            }
                        }
                    }

                }
            }

            StyledCard {
                /* The texts the user keeps to hand, listed whatever their language: the
                   panel is where they are managed, and a list filtered by the language of
                   the document open behind would hide most of them. */
                iconName: "text"
                title: qsTr("Predefined texts")
                Layout.fillWidth: true

                StyledLabel {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    wrapMode: Text.WordWrap
                    color: Stylesheet.labelColor
                    text: qsTr("Texts to put into the begin or end text of a document with one click. They are offered in the language of the document.")
                }

                StyledLabel {
                    // Nothing kept yet: said once, rather than an empty panel with a button.
                    visible: appSettings.allPredefinedTexts().length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: Stylesheet.spacingBase
                    wrapMode: Text.WordWrap
                    text: qsTr("No predefined text yet.")
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: Stylesheet.spacingBase
                    spacing: Stylesheet.spacingTight

                    Repeater {
                        model: appSettings.allPredefinedTexts()

                        delegate: Item {
                            id: textRow

                            required property var modelData

                            Layout.fillWidth: true
                            implicitHeight: textRowLayout.implicitHeight + Stylesheet.spacingBase

                            Rectangle {
                                anchors.fill: parent
                                radius: Stylesheet.cornerRadiusSmall
                                color: textRowArea.containsMouse ? Stylesheet.popupHoverColor
                                                                 : "transparent"
                            }

                            MouseArea {
                                id: textRowArea

                                anchors.fill: parent
                                hoverEnabled: true
                                // Nothing on the row itself: the two commands say what can
                                // be done with it.
                                acceptedButtons: Qt.NoButton
                            }

                            RowLayout {
                                id: textRowLayout

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: Stylesheet.spacingTight
                                anchors.rightMargin: Stylesheet.spacingTight
                                spacing: Stylesheet.spacingBase

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    spacing: 0

                                    StyledLabel {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        elide: Text.ElideRight
                                        text: textRow.modelData.name
                                    }

                                    StyledLabel {
                                        /* Where it belongs, in one quiet line: the same text
                                           may be kept twice, once per language, and the name
                                           alone would not tell them apart. */
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        elide: Text.ElideRight
                                        font: Stylesheet.pillFont
                                        color: Stylesheet.labelColor
                                        text: root.predefinedTextSummary(textRow.modelData)
                                    }
                                }

                                /* The word beside the icon, not a tooltip: this page has no
                                   tooltip of its own, and a row of bare icons in a list of
                                   texts gives no sign of which one destroys something. */

                                StyledToolButton {
                                    iconName: "pencil"
                                    text: qsTr("Edit")
                                    onClicked: dlgPredefinedText.openFor(textRow.modelData)
                                }

                                StyledToolButton {
                                    iconName: "delete"
                                    text: qsTr("Delete")
                                    onClicked: {
                                        root.pendingDeleteTextId = textRow.modelData.id
                                        root.pendingDeleteTextName = textRow.modelData.name
                                        dlgDeletePredefinedText.visible = true
                                    }
                                }
                            }
                        }
                    }
                }

                StyledButton {
                    text: qsTr("New text")
                    Layout.topMargin: Stylesheet.spacingBase
                    Layout.minimumWidth: styleButtonMinWidth
                    onClicked: dlgPredefinedText.openFor(
                                   Settings.predefinedTextNew(root.documentLanguage, "end"))
                }
            }

            StyledCard {
                /* Last, and no longer pushed to the foot of the window: it used to be held
                   down there by a stretch above it, which left a field of nothing between the
                   settings and the two buttons that undo them. */
                iconName: "settings"
                title: qsTr("Tools")
                Layout.fillWidth: true

                /* No label beside either of these: the word on the button is the whole
                   of what they do, and a name repeating it on the left was the longest
                   thing in the panel. */

                StyledButton {
                    visible: appSettings.isInternalVersion()
                    text: qsTr("Edit settings")
                    Layout.minimumWidth: styleButtonMinWidth
                    onClicked: {
                        dlgEditSettings.text = JSON.stringify(appSettings.data, null, "   ")
                        dlgEditSettings.format = "json";
                        dlgEditSettings.isModified = false
                        dlgEditSettings.visible = true
                    }
                }

                StyledButton {
                    /* Written in the red that means "cannot be taken back", like the Delete of
                       a document - the only two commands in this dialog that destroy
                       something. */
                    text: qsTr("Restore settings")
                    textColor: Stylesheet.negativeColor
                    Layout.minimumWidth: styleButtonMinWidth
                    onClicked: restoreSettingsConfirmationDialog.visible = true
                }

                /* No "Clear settings" beside "Restore settings". */
            }

        }
    }

    StyledSwitch {
        id: width_reference
        visible: false
    }

    DlgEditSource {
        id: dlgEditSettings
        height: root.height - 50 * Stylesheet.pixelScaleRatio
        width: root.width - 200 * Stylesheet.pixelScaleRatio
        modality: Qt.WindowModal
        font.family: "Courier"

        onAccepted: {
            try {
                let newSettings = JSON.parse(text)
                appSettings.setSettings(newSettings)
                visible = false
            } catch (err) {
                errorMessageDialog.text = err.message
                errorMessageDialog.visible = true
            }
        }
    }

    DlgTranslations {
        id: dlgTranslations
        height: Math.min(500, root.height - 50 * Stylesheet.pixelScaleRatio)
        width: Math.min(800, root.width - 200 * Stylesheet.pixelScaleRatio)
        modality: Qt.WindowModal
        programLanguage: root.programLanguage
        documentLanguage: root.documentLanguage
        appSettings: root.appSettings
        trId: ""
        onTranslationChanged: {
            invoice.setIsModified(true)
        }
    }

    SimpleMessageDialog {
        id: errorMessageDialog
        visible: false
    }

    DlgPredefinedText {
        id: dlgPredefinedText

        onTextSaved: function (text) {
            appSettings.savePredefinedText(text)
        }
    }

    SimpleMessageDialog {
        id: dlgDeletePredefinedText

        visible: false
        kind: "delete"
        title: qsTr("Delete this predefined text?")
        text: qsTr("\"%1\" is removed from the texts kept in this document. The documents that use it are not touched.").arg(root.pendingDeleteTextName)
        confirmText: qsTr("Delete")
        confirmDestructive: true
        cancelText: qsTr("Cancel")

        onAccepted: {
            appSettings.removePredefinedText(root.pendingDeleteTextId)
            visible = false
        }
    }

    SimpleMessageDialog {
        id: restoreSettingsConfirmationDialog
        visible: false
        kind: "warning"
        title: qsTr("Restore the default settings?")
        text: qsTr("The settings of this extension go back to how they came. What is in the documents is not touched.")
        confirmText: qsTr("Restore")
        cancelText: qsTr("Cancel")
        onAccepted: {
            appSettings.resetSettings()
            visible = false
        }
    }


    function addLicenseRequirementText(text, fieldId) {
        if (!appSettings.meetInvoiceFieldLicenceRequirement(fieldId)) {
            return text + " (" + qsTr("Advanced plan") + ")"
        }
        return text
    }

    function loadTaxCodes() {
        taxCodesModel.clear();
        taxCodesModel.append(
                    {
                        'key': "",
                        'descr' : "",
                        'rate': ""
                    })
        var vatCodes = VatCodes.vatCodesGet()
        for (var i = 0; i < vatCodes.length; ++i) {
            taxCodesModel.append(vatCodes[i]);
        }
    }

    function meetLicenceRequirement(fieldId) {
        return appSettings.meetInvoiceFieldLicenceRequirement(fieldId)
    }

}
