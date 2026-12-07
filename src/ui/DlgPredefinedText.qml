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

import "../base/languages.js" as Languages

/** Writes one predefined text: what it is called, where it belongs, and the text itself.
    Opened from the Predefined texts panel of the settings. */
Dialog {
    id: dialog

    /** The text being written, as predefinedTextNew builds it. Replaced by openFor, never
        changed in place: the panel behind keeps the one it handed over, and an edit the
        user cancels must leave it as it was. */
    property var textData: null

    signal textSaved(var text)

    x: Math.max(Stylesheet.defaultMargin, (parent.width - width) / 2)
    y: Math.max(Stylesheet.defaultMargin, (parent.height - height) / 2)

    width: Math.min(480 * Stylesheet.pixelScaleRatio,
                    parent.width - 2 * Stylesheet.defaultMargin)
    height: Math.min(460 * Stylesheet.pixelScaleRatio,
                     parent.height - 2 * Stylesheet.defaultMargin)

    modal: true
    visible: false

    Overlay.modal: Rectangle {
        color: Qt.rgba(0, 0, 0, 0.2)
    }

    background: StyledPopupBackground {
        radius: Stylesheet.dialogRadius
        shadowOffset: 8 * Stylesheet.pixelScaleRatio
        shadowSize: 24 * Stylesheet.pixelScaleRatio
        shadowStrength: 0.12
    }

    /** Opens the dialog on a text, which may be a new one. */
    function openFor(text) {
        textData = text
        nameField.text = text.name
        contentField.text = text.content
        defaultSwitch.checked = Boolean(text.is_default)
        targetCombo.currentIndex = text.target === "end" ? 1 : 0
        languageCombo.currentIndex = languageCombo.indexOfKey(text.lang)
        visible = true
        nameField.forceActiveFocus()
        nameField.selectAll()
    }

    ListModel {
        /* The languages this file already uses, and above them the entry for a text that
           belongs to no particular one. */
        id: languagesModel
    }

    Component.onCompleted: {
        languagesModel.append({ key: "", descr: qsTr("All languages") })
        let codes = Languages.getUsedLanguagesCodes()
        for (let i = 0; i < codes.length; ++i)
            languagesModel.append({ key: codes[i], descr: Languages.getLanguageName(codes[i]) })
    }

    header: Item {
        implicitHeight: headerLabel.implicitHeight + 2 * Stylesheet.spacingSection

        StyledLabel {
            id: headerLabel

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Stylesheet.spacingSection
            wrapMode: Text.Wrap
            font: Stylesheet.scaledFont(1.25, Font.DemiBold)
            text: dialog.textData && dialog.textData.name ? qsTr("Edit predefined text")
                                                          : qsTr("New predefined text")
        }
    }

    contentItem: ColumnLayout {
        spacing: Stylesheet.spacingBase

        GridLayout {
            columns: 2
            columnSpacing: Stylesheet.spacingSection
            rowSpacing: Stylesheet.spacingBase
            Layout.fillWidth: true

            StyledLabel {
                text: qsTr("Name")
            }

            StyledTextField {
                id: nameField
                filled: true
                Layout.fillWidth: true
                Layout.minimumWidth: 0
            }

            StyledLabel {
                text: qsTr("Language")
            }

            StyledComboBox {
                id: languageCombo

                model: languagesModel
                textRole: "descr"
                Layout.fillWidth: true
                Layout.minimumWidth: 0

                /** Where a language code sits in the list; the first entry, which is every
                    language, for one this document has never used. */
                function indexOfKey(key) {
                    for (let i = 0; i < languagesModel.count; ++i) {
                        if (languagesModel.get(i).key === (key ? key : ""))
                            return i
                    }
                    return 0
                }

                function currentKey() {
                    return currentIndex >= 0 ? languagesModel.get(currentIndex).key : ""
                }
            }

            StyledLabel {
                text: qsTr("Position")
            }

            StyledComboBox {
                id: targetCombo

                // The two fields of the Texts card, in the order they are read in.
                model: [qsTr("Begin text"), qsTr("End text")]
                Layout.fillWidth: true
                Layout.minimumWidth: 0
            }

            Item { }

            StyledCheckBox {
                id: defaultSwitch

                text: qsTr("Propose this text first")
                Layout.fillWidth: true
            }
        }

        StyledLabel {
            text: qsTr("Text")
            Layout.topMargin: Stylesheet.spacingTight
        }

        StyledScrollableTextArea {
            id: contentField

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 110 * Stylesheet.pixelScaleRatio
        }
    }

    footer: Item {
        implicitHeight: actionsRow.implicitHeight + 2 * Stylesheet.spacingSection

        RowLayout {
            id: actionsRow

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Stylesheet.spacingSection
            spacing: Stylesheet.spacingBase

            Item { Layout.fillWidth: true }

            StyledButton {
                text: qsTr("Save")
                primary: true
                // A text with no name cannot be told from the others in the list that
                // offers it.
                enabled: nameField.text.trim().length > 0
                onClicked: dialog.accept()
            }

            StyledButton {
                text: qsTr("Cancel")
                onClicked: dialog.reject()
            }
        }
    }

    onAccepted: {
        visible = false

        let saved = {
            'id': textData.id,
            'name': nameField.text.trim(),
            'lang': languageCombo.currentKey(),
            'target': targetCombo.currentIndex === 1 ? 'end' : 'begin',
            'content': contentField.text,
            'is_default': defaultSwitch.checked
        }

        textSaved(saved)
    }

    onRejected: {
        visible = false
    }

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0.0; to: 1.0 }
    }
}
