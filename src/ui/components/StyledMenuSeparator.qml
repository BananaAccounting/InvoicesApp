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

import "."

/**
 * The rule between two groups of commands - above a destructive one, in particular, so the
 * red is not the only thing saying what it is. Drawn rather than left to the style, which
 * gives a heavy rule on some platforms and nothing at all on others.
 */
MenuSeparator {
    id: separator

    // An invisible separator still reserves its row - see StyledMenuItem.
    height: visible ? implicitHeight : 0

    padding: 0
    topPadding: Stylesheet.spacingTight
    bottomPadding: Stylesheet.spacingTight

    contentItem: Rectangle {
        implicitHeight: 1
        color: Stylesheet.separatorColor
    }

    background: Item { }
}
