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
 * Every menu of this dialog: the row menu behind the ⋮, the overflow of the toolbar, the
 * Cut / Copy / Paste of a field.
 *
 * The palette is still handed to the style for the parts it draws itself, such as a scroll
 * indicator: the iOS style picks menu images from the colour scheme and came out dark grey
 * with black text in the light theme.
 */
Menu {
    id: menu

    palette.window: Stylesheet.menuWindowColor
    palette.windowText: Stylesheet.systemPalette.windowText
    palette.base: Stylesheet.menuBaseColor
    palette.text: Stylesheet.textColor
    palette.highlight: Stylesheet.popupHoverColor
    palette.highlightedText: Stylesheet.textColor

    // So the first and last entry are not pressed against the rounded corners.
    padding: Stylesheet.popupPadding

    background: StyledPopupBackground { }
}
