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

/** A titled panel that groups the fields belonging together: the customer, the document, the
    totals. The children are declared directly inside it and are laid out in one column, so a
    card is written the same way wherever it is used. */
Rectangle {
    id: card

    property string title: ""
    property bool collapsible: false
    property bool expanded: true

    /** An icon in front of the title - see StyledIcon - so a panel is found by its shape
        before its name is read. Empty on a nested group or a deliberately quiet panel. */
    property string iconName: ""

    /** A word about the panel that is not part of its name - "not printed", say. Beside the
        title and quieter than it: inside the title, in brackets, it competed with the name
        for the one glance the title gets. */
    property string subtitle: ""

    /** Something to do to the whole panel, at the far end of its title line: "Edit",
        "Done". There because it acts on the panel and costs it no height. */
    property string actionText: ""

    /** A small drawing in front of that word - a pencil, a tick - see StyledIcon. The word
        carries the meaning; this is what the eye finds first in a line of text. */
    property string actionIconName: ""

    /** A dot after that word: something is set in a way the panel does not show by itself -
        a column holding figures is hidden, say. Discreet on purpose: it says "look here",
        not "something is wrong". What it is about belongs in actionToolTipText. */
    property bool actionMarked: false

    /** The window's tooltip layer and what the command says when the pointer rests on it -
        see StyledToolTip. Both are needed, or no tooltip is asked for. */
    property var toolTip: null
    property string actionToolTipText: ""

    signal actionTriggered()

    /** No frame, no padding, quiet title: a group nested inside another card. */
    property bool plain: false

    /** The command at the end of the title line, so that whatever it opens can hand the
        keyboard back to it. */
    property alias actionItem: actionRow

    /** Children go here, so a card is written like any other layout. */
    default property alias cardContent: contentColumn.data

    /** Between the children of the card. Tight by default: they are fields of one group. */
    property alias contentSpacing: contentColumn.spacing

    /** Between the title and what is under it. Twelve suits a column of fields; a table
        wants less, so its column names read as one block with the title. */
    property alias titleSpacing: layoutColumn.spacing

    readonly property int cardPadding: plain ? 0 : 1.4 * Stylesheet.defaultMargin
    readonly property int indicatorSize: Stylesheet.iconSizeSmall

    /* The card is the clear surface and the page carries the shade - see
       Stylesheet.pageColor - with a faint edge, since the step from the page is small. */
    color: plain ? "transparent" : Stylesheet.baseColor
    radius: plain ? 0 : 1.5 * Stylesheet.cornerRadius
    border.width: plain ? 0 : 1
    border.color: Stylesheet.surfaceBorderColor

    /* A fixed request rather than the width of the widest child: a label holding a whole
       sentence would otherwise decide how wide the card asks to be, and two cards side by
       side would stop sharing the row evenly. The children shrink with the card instead. */
    implicitWidth: plain ? 0 : 320 * Stylesheet.pixelScaleRatio
    implicitHeight: layoutColumn.implicitHeight + 2 * cardPadding

    ColumnLayout {
        id: layoutColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: card.cardPadding

        spacing: Stylesheet.spacingBase + Stylesheet.spacingTight

        Item { // Title, and the disclosure indicator when the card can be closed
            id: titleRow

            visible: card.title.length > 0
            Layout.fillWidth: true
            implicitHeight: Math.max(titleLayout.implicitHeight, card.indicatorSize)

            RowLayout {
                id: titleLayout
                anchors.fill: parent
                spacing: Stylesheet.spacingBase

                Item {
                    /* The disclosure mark, on the leading edge whatever kind of card it is:
                       read before the name of the thing it opens. */
                    visible: card.collapsible
                    implicitWidth: visible ? card.indicatorSize : 0
                    implicitHeight: card.indicatorSize

                    StyledIcon {
                        anchors.centerIn: parent
                        name: "chevron-right"
                        size: Stylesheet.iconSizeSmall
                        color: Stylesheet.labelColor
                        rotation: card.expanded ? 90 : 0

                        Behavior on rotation {
                            NumberAnimation { duration: 120 }
                        }
                    }
                }

                StyledIcon {
                    // What the panel is about, in front of its name.
                    visible: card.iconName.length > 0
                    name: card.iconName
                    color: Stylesheet.textColor
                    size: Stylesheet.iconSize
                    Layout.alignment: Qt.AlignVCenter
                }

                StyledLabel {
                    id: titleLabel
                    // Takes the room it needs when something follows it, all of it when
                    // nothing does, so a long title still elides rather than pushing.
                    Layout.fillWidth: card.subtitle.length === 0
                                      && card.actionText.length === 0
                    Layout.minimumWidth: 0
                    text: card.title
                    // A card's own title is a heading: full strength and bold. A nested
                    // group is a quiet line instead, like the label of a field.
                    /* Written like the name of a group and not like a link: the chevron in
                       front already says it can be clicked, and the accent is left to mean
                       "this leads somewhere". */
                    color: card.plain ? (card.collapsible ? Stylesheet.textColor
                                                          : Stylesheet.labelColor)
                                      : Stylesheet.textColor
                    font: card.plain ? Stylesheet.labelFont : Stylesheet.cardTitleFont
                    elide: Text.ElideRight
                }

                StyledLabel {
                    visible: card.subtitle.length > 0
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                    text: card.subtitle
                }

                Item {
                    // Holds the title and what follows it to the leading edge.
                    visible: card.subtitle.length > 0 || card.actionText.length > 0
                    Layout.fillWidth: visible
                }

                Item {
                    /* An Item holding a layout and a mouse area, rather than the layout
                       itself: a mouse area declared inside a layout is laid out by it, and
                       would take a column of the row instead of lying over it. */
                    id: actionRow

                    readonly property color contentColor: actionArea.containsMouse ?
                                                              Stylesheet.accentColorHover
                                                            : Stylesheet.accentColor

                    /** What StyledToolTip.request asks of whatever it is handed: a Control
                        carries one of these, a plain Item does not. */
                    readonly property bool hovered: actionArea.containsMouse

                    onHoveredChanged: if (card.toolTip && card.actionToolTipText)
                                          card.toolTip.request(actionRow, card.actionToolTipText)

                    visible: card.actionText.length > 0
                    implicitWidth: actionContent.implicitWidth
                    implicitHeight: actionContent.implicitHeight
                    Layout.alignment: Qt.AlignVCenter

                    /* Reachable by keyboard: it is a command, and one that opens a list the
                       keyboard then has to be able to come back out of. */
                    activeFocusOnTab: card.actionText.length > 0
                    Keys.onReturnPressed: card.actionTriggered()
                    Keys.onEnterPressed: card.actionTriggered()
                    Keys.onSpacePressed: card.actionTriggered()

                    Rectangle {
                        // The ring that says where the keyboard is. Only then: under the
                        // pointer the word changes colour, which is enough.
                        anchors.fill: parent
                        anchors.margins: -Stylesheet.spacingTight / 2
                        visible: actionRow.activeFocus
                        color: "transparent"
                        radius: Stylesheet.cornerRadiusSmall
                        border.width: 1
                        border.color: Stylesheet.accentColor
                    }

                    RowLayout {
                        id: actionContent

                        anchors.fill: parent
                        spacing: Stylesheet.spacingTight

                        StyledIcon {
                            visible: card.actionIconName.length > 0
                            name: card.actionIconName
                            size: Stylesheet.iconSizeSmall
                            color: actionRow.contentColor
                            Layout.alignment: Qt.AlignVCenter
                        }

                        StyledLabel {
                            id: actionLabel

                            text: card.actionText
                            color: actionRow.contentColor
                            font: Stylesheet.scaledFont(1.0, Font.DemiBold)
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Rectangle {
                            // The mark after the word: a dot, which is as little as a thing
                            // can be drawn and still be seen beside the text it belongs to.
                            visible: card.actionMarked
                            implicitWidth: 6 * Stylesheet.pixelScaleRatio
                            implicitHeight: implicitWidth
                            radius: implicitWidth / 2
                            color: actionRow.contentColor
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }

                    MouseArea {
                        // Over the word and the drawing both: the two are one command.
                        id: actionArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            // The command has been given: its name is of no further use.
                            if (card.toolTip)
                                card.toolTip.dismiss()
                            card.actionTriggered()
                        }
                    }
                }

            }

            MouseArea {
                // The whole line opens and closes the card. The chevron is a drawing with no
                // mouse area of its own, so there is nothing here to sit above and nothing
                // that can toggle itself out of step with the card.
                anchors.fill: parent
                enabled: card.collapsible
                hoverEnabled: card.collapsible
                cursorShape: Qt.PointingHandCursor
                onClicked: card.expanded = !card.expanded
            }
        }

        ColumnLayout {
            id: contentColumn
            Layout.fillWidth: true
            // An invisible child is left out of the layout entirely, so a closed card is
            // exactly as tall as its title.
            visible: card.expanded
            spacing: Stylesheet.spacingTight
        }
    }
}
