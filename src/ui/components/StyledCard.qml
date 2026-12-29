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

/** A titled panel grouping fields that belong together. Children are declared
    inside it and laid out in one column. */
Rectangle {
    id: card

    property string title: ""
    property bool collapsible: false
    property bool expanded: true

    /** An icon in front of the title - see StyledIcon. Empty on a quiet panel. */
    property string iconName: ""

    /** A word beside the title that is not part of it - "not printed", say. */
    property string subtitle: ""

    /** Something to do to the whole panel, at the end of its title line. */
    property string actionText: ""

    /** A small drawing in front of that word - see StyledIcon. */
    property string actionIconName: ""

    /** A dot after that word: something is set in a way the panel does not show by
        itself. What it is about belongs in actionToolTipText. */
    property bool actionMarked: false

    /** The window's tooltip layer and the command's tooltip text - see StyledToolTip.
        Both are needed, or no tooltip is asked for. */
    property var toolTip: null
    property string actionToolTipText: ""

    signal actionTriggered()

    /** No frame, no padding, quiet title: a group nested inside another card. */
    property bool plain: false

    /** The command at the end of the title line, so what it opens can hand the
        keyboard back to it. */
    property alias actionItem: actionRow

    /** Children go here, so a card is written like any other layout. */
    default property alias cardContent: contentColumn.data

    /** Between the children of the card. Tight by default: they are fields of one group. */
    property alias contentSpacing: contentColumn.spacing

    /** Between the title and what is under it. A table wants less than a column of
        fields, so its column names read as one block with the title. */
    property alias titleSpacing: layoutColumn.spacing

    readonly property int cardPadding: plain ? 0 : 1.4 * Stylesheet.defaultMargin
    readonly property int indicatorSize: Stylesheet.iconSizeSmall

    color: plain ? "transparent" : Stylesheet.baseColor
    radius: plain ? 0 : 1.5 * Stylesheet.cornerRadius
    border.width: plain ? 0 : 1
    border.color: Stylesheet.surfaceBorderColor

    /* A fixed request and not the width of the widest child: a label holding a whole
       sentence would decide how wide the card asks to be, and two cards side by side
       would stop sharing the row evenly. */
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
                    visible: card.iconName.length > 0
                    name: card.iconName
                    color: Stylesheet.textColor
                    size: Stylesheet.iconSize
                    Layout.alignment: Qt.AlignVCenter
                }

                StyledLabel {
                    id: titleLabel
                    // All the room when nothing follows it, so a long title elides rather than pushes.
                    Layout.fillWidth: card.subtitle.length === 0
                                      && card.actionText.length === 0
                    Layout.minimumWidth: 0
                    text: card.title
                    // A card's title is a heading; a nested group is a quiet line, like a field label.
                    // Not accent coloured: the chevron already says it can be clicked.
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
                    visible: card.subtitle.length > 0 || card.actionText.length > 0
                    Layout.fillWidth: visible
                }

                Item {
                    /* An Item holding a layout and a mouse area, not the layout itself: a mouse area
                       declared inside a layout is laid out by it, and would take a column of the row
                       instead of lying over it. */
                    id: actionRow

                    readonly property color contentColor: actionArea.containsMouse ?
                                                              Stylesheet.accentColorHover
                                                            : Stylesheet.accentColor

                    /** What StyledToolTip.request asks of what it is handed: a Control has one, a
                        plain Item does not. */
                    readonly property bool hovered: actionArea.containsMouse

                    onHoveredChanged: if (card.toolTip && card.actionToolTipText)
                                          card.toolTip.request(actionRow, card.actionToolTipText)

                    visible: card.actionText.length > 0
                    implicitWidth: actionContent.implicitWidth
                    implicitHeight: actionContent.implicitHeight
                    Layout.alignment: Qt.AlignVCenter

                    activeFocusOnTab: card.actionText.length > 0
                    Keys.onReturnPressed: card.actionTriggered()
                    Keys.onEnterPressed: card.actionTriggered()
                    Keys.onSpacePressed: card.actionTriggered()

                    Rectangle {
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
                            visible: card.actionMarked
                            implicitWidth: 6 * Stylesheet.pixelScaleRatio
                            implicitHeight: implicitWidth
                            radius: implicitWidth / 2
                            color: actionRow.contentColor
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }

                    MouseArea {
                        id: actionArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (card.toolTip)
                                card.toolTip.dismiss()
                            card.actionTriggered()
                        }
                    }
                }

            }

            MouseArea {
                // The whole line opens and closes the card: the chevron has no mouse area of its
                // own, so nothing here can toggle itself out of step with the card.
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
            // An invisible child is left out of the layout, so a closed card is as tall as its title.
            visible: card.expanded
            spacing: Stylesheet.spacingTight
        }
    }
}
