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

import "."

/** What this window has to say, and the question it sometimes asks with it. Stands in for
    MessageDialog, which crashes an application compiled for webassembly. A message has a
    sentence and an OK. */
Dialog {
    id: dialog

    property alias text: label.text

    /* The question goes in Dialog's own "title", never redeclared here: it is a FINAL member,
       and a property of that name is not a shadow but an error that stops the file compiling -
       surfacing far away as "Cannot call method 'setInvoice' of undefined". */

    /** "warning" for something that would be lost, "delete" for something destroyed.
        Empty draws no mark. Two kinds, because nothing here asks anything else. */
    property string kind: ""

    /* The words on the buttons; an empty one is not drawn. */
    property string confirmText: qsTr("OK")
    property string discardText: ""
    property string cancelText: ""

    /** Fills the confirm button with the red that means "cannot be taken back". */
    property bool confirmDestructive: false

    readonly property color kindColor: kind === "delete" ? Stylesheet.negativeColor
                                                         : Stylesheet.warningColor
    readonly property color kindSurfaceColor: kind === "delete" ? Stylesheet.destructiveHoverColor
                                                                : Stylesheet.warningSurfaceColor
    readonly property string kindIconName: kind === "delete" ? "delete" : "warning"

    /** Where it sits when it is not centred: used by the one dialog that wants a fixed
        place. */
    property real topY: 0

    /* In the middle, where a question that stops everything belongs. Follows the window
       when it is resized, because the position is worked out from the parent. */
    property bool centered: true

    x: Math.max(Stylesheet.defaultMargin, (parent.width - width) / 2)
    y: centered ? Math.max(Stylesheet.defaultMargin, (parent.height - height) / 2) : topY

    // Never wider than the window: centring something wider than its parent puts its left
    // edge at a negative position, and it hangs off both sides at once.
    width: Math.min(420 * Stylesheet.pixelScaleRatio,
                    parent.width - 2 * Stylesheet.defaultMargin)

    // As tall as what it has to say: a fixed height is right for one language only.
    height: Math.min(implicitHeight, parent.height - 2 * Stylesheet.defaultMargin)

    padding: 1.5 * Stylesheet.spacingSection

    // Nothing behind it can be used while it is open, and it is dimmed to say so.
    modal: true

    Overlay.modal: Rectangle {
        color: Qt.rgba(0, 0, 0, 0.2)
    }

    // The card everything here opens on, with the deeper shadow of a window-sized thing.
    background: StyledPopupBackground {
        radius: Stylesheet.dialogRadius
        shadowOffset: 8 * Stylesheet.pixelScaleRatio
        shadowSize: 24 * Stylesheet.pixelScaleRatio
        shadowStrength: 0.12
    }

    header: Item {
        visible: dialog.title.length > 0
        implicitHeight: visible ? titleRow.implicitHeight + dialog.padding : 0

        RowLayout {
            id: titleRow

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: dialog.padding
            anchors.rightMargin: dialog.padding
            anchors.topMargin: dialog.padding
            spacing: Stylesheet.spacingBase + Stylesheet.spacingTight

            Rectangle {
                // What kind of question this is, said before it is read.
                visible: dialog.kind.length > 0
                implicitWidth: 36 * Stylesheet.pixelScaleRatio
                implicitHeight: 36 * Stylesheet.pixelScaleRatio
                radius: width / 2
                color: dialog.kindSurfaceColor
                Layout.alignment: Qt.AlignTop

                StyledIcon {
                    anchors.centerIn: parent
                    name: dialog.kindIconName
                    size: 18 * Stylesheet.pixelScaleRatio
                    color: dialog.kindColor
                }
            }

            StyledLabel {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                color: Stylesheet.textColor
                font: Stylesheet.scaledFont(1.25, Font.DemiBold)
                wrapMode: Text.Wrap
                text: dialog.title
            }
        }
    }

    /* A child and not the contentItem: dialogs built on this one put children of their own
       inside it - a field used to measure the screen, in the diagnostics - and a layout
       would lay those out as if they were something to read. */
    /* The two measurements the dialog cannot work out for itself: a child is not sized by
       what it is declared in, so the sentence never wrapped, and a popup takes its content
       height from the contentItem, which reports nothing for a child. */
    contentWidth: availableWidth
    contentHeight: label.implicitHeight

    StyledLabel {
        id: label

        width: dialog.availableWidth
        wrapMode: Text.Wrap
        // Quieter than the question above it, and set to be read as prose.
        color: dialog.title.length > 0 ? Stylesheet.labelColor : Stylesheet.textColor
        lineHeight: 1.35
    }

    footer: Item {
        implicitHeight: actionsRow.implicitHeight + dialog.padding

        RowLayout {
            id: actionsRow

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: dialog.padding
            spacing: Stylesheet.spacingBase

            Item { Layout.fillWidth: true }

            /* What the dialog is for first and leaving it last, as in the bar at the foot
               of the window. A DialogButtonBox would reorder them per platform. */

            StyledButton {
                visible: dialog.confirmText.length > 0
                text: dialog.confirmText
                primary: !dialog.confirmDestructive
                destructive: dialog.confirmDestructive
                onClicked: dialog.accept()
            }

            StyledButton {
                visible: dialog.discardText.length > 0
                text: dialog.discardText
                /* Closed first, then told: accept() and reject() close the dialog
                   themselves, but "discarded" is a signal and nothing more. */
                onClicked: {
                    dialog.close()
                    dialog.discarded()
                }
            }

            StyledButton {
                id: cancelButton

                visible: dialog.cancelText.length > 0
                text: dialog.cancelText
                onClicked: dialog.reject()
            }
        }
    }

    // The keyboard starts on the answer that does nothing, so Enter is harmless.
    onOpened: {
        if (dialog.cancelText.length > 0)
            cancelButton.forceActiveFocus()
    }

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0.0; to: 1.0 }
    }
}
