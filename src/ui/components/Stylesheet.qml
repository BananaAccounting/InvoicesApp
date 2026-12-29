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

pragma Singleton

import QtQuick
import QtQuick.Controls

Item {
    /* Scale factor applied to nearly every pixel length in the dialog. On the desktop it is
       measured from a plain TextField, 24 high on macOS, so the ratio is exactly 1 there. */
    readonly property double referenceTextHeight: 15.3
    readonly property double styleDependentRatio: scaleReference.height / 24
    readonly property double fontBasedRatio: Math.max(referenceMetrics.height, 1) / referenceTextHeight
    property double pixelScaleRatio: Qt.platform.os === "ios" || Qt.platform.os === "android" ?
                                         fontBasedRatio : styleDependentRatio

    property int defaultMargin: 10 * pixelScaleRatio

    /* Four inside a group of fields, eight between the parts of a line, sixteen between sections. */
    readonly property int spacingTight: 4 * pixelScaleRatio
    readonly property int spacingBase: 8 * pixelScaleRatio
    readonly property int spacingSection: 16 * pixelScaleRatio

    /* The name of a field: one step behind the value it names, not two - at half opacity a
       form full of labels came out washed on anything but a perfect screen. */
    readonly property color labelColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.72)

    function scaledFont(factor, weight) {
        if (referenceMetrics.font.pointSize > 0) {
            return Qt.font({ family: referenceMetrics.font.family,
                             weight: weight,
                             pointSize: referenceMetrics.font.pointSize * factor })
        }
        return Qt.font({ family: referenceMetrics.font.family,
                         weight: weight,
                         pixelSize: Math.round(referenceMetrics.font.pixelSize * factor) })
    }

    /* Smaller is what makes a label secondary, which is why the grey could be lifted. */
    readonly property font labelFont: scaledFont(0.88, Font.Normal)

    // A sentence meant to be read: a notice, a message. The size of the values of the form.
    readonly property font bodyFont: scaledFont(1.0, Font.Normal)

    /* The name of a column: found again from any row, so it keeps the weight a label gives up. */
    readonly property font tableHeaderFont: scaledFont(1.0, Font.DemiBold)

    // Headings of the sections of a page.
    readonly property font sectionTitleFont: scaledFont(1.18, Font.DemiBold)

    /* A step below a section heading: weight at the same size is the weakest signal there is. */
    readonly property font cardTitleFont: scaledFont(1.1, Font.DemiBold)

    readonly property font toolTipFont: scaledFont(0.88, Font.Normal)

    readonly property font pillFont: scaledFont(0.88, Font.DemiBold)

    readonly property font documentTitleFont: scaledFont(1.3, Font.DemiBold)

    // The total: the one figure the whole document is about.
    readonly property font totalFont: scaledFont(1.3, Font.DemiBold)

    readonly property font totalLabelFont: scaledFont(1.0, Font.DemiBold)

    readonly property font grandTotalFont: scaledFont(1.55, Font.DemiBold)

    property double cornerRadius: 7 * pixelScaleRatio
    property double cornerRadiusSmall: 5 * pixelScaleRatio

    property int fieldHeight: 30 * pixelScaleRatio
    property int controlHeight: 34 * pixelScaleRatio

    /* Two sizes, and one weight for all of them. */
    property real iconSize: 16 * pixelScaleRatio
    property real iconSizeSmall: 14 * pixelScaleRatio
    /* Thin, and not rounded to a whole pixel: one is faint, two is heavy beside the text. */
    property real iconStroke: Math.max(1, 1.5 * pixelScaleRatio)

    // Colors
    property double minimumContrast: 4.5
    property color baseColor: systemPalette.base
    property color buttonColor: systemPalette.button
    property color textColor: systemPalette.text
    property color linkColor: "blue"
    property color selectionColor: systemPalette.highlight
    property color selectedTextColor: Qt.platform.os === "osx" ? systemPalette.text : systemPalette.highlightedText

    // Banana brand blue. Brightened in dark mode when the plain brand colour has too little contrast.
    property color bananaBlue: "#354894"
    property color accentColor: getContrastRatio(bananaBlue, systemPalette.base) > minimumContrast ?
                                     bananaBlue : Qt.lighter(bananaBlue, 1.6)
    property color accentColorHover: Qt.lighter(accentColor, 1.12)
    property color accentColorPressed: Qt.darker(accentColor, 1.12)
    property color accentTextColor: "white"

    /* The hairline of the chrome. Lightened to 0.2 once, and the frames then stopped being found. */
    property color borderColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.3)
    property color borderColorStrong: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.45)
    /* The frame of a field at rest, and under the pointer. */
    property color fieldBorderColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.11)
    property color fieldBorderHoverColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.24)

    property color hoverColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.1)
    property color pressedColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.12)
    property color mutedTextColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.55)

    /* A control that cannot be used. Lighter than muted text, which it used to share. */
    property color disabledColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.28)
    // Fainter than borderColor: it divides sections and must not be read as the rule above a total.
    property color separatorColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.18)

    /* The seam inside a panel: fainter than the rule between two sections. */
    property color panelDividerColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.1)

    // From the accent and not the text colour, so a banner stays distinct from the page.
    property color accentSurfaceColor: Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.12)

    /* Mixed from the text colour rather than taken from the system palette: a translucent tint
       lands the same way in both themes, while systemPalette.button differed across platforms. */
    property color surfaceColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.03)
    property color barColor: baseColor

    /* The page carries the shade and the panels are the clear surface. */
    property color pageColor: Qt.tint(baseColor, Qt.rgba(textColor.r, textColor.g, textColor.b, 0.045))

    property color primaryFillColor: textColor
    property color primaryTextColor: baseColor

    property color surfaceBorderColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.09)

    /* The same grey, mixed down so that it covers: the heading row of the items table needs
       it, since cells the view leaves behind stay painted. */
    property color surfaceColorOpaque: Qt.tint(baseColor, surfaceColor)

    property color rowAlternateColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.06)

    /* Mixed down onto the clear surface: translucent over a grey page, a row read as the page. */
    property color rowColorOpaque: baseColor
    property color rowAlternateColorOpaque: Qt.tint(baseColor, rowAlternateColor)

    /* Horizontal only: a grid of boxes reads as a spreadsheet rather than as a document. */
    property color rowSeparatorColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.07)

    property color rowHoverColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.04)
    property color rowHoverColorOpaque: Qt.tint(baseColor, rowHoverColor)

    /* The trailing row that adds a line: a tint of the accent, since it is a control. */
    property color newRowColor: Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.07)
    property color newRowColorOpaque: Qt.tint(baseColor, newRowColor)

    /* Not saved yet. Darker than it was: at #B5730C a small bold word came out under four to one. */
    property color amberColor: "#8F5A00"
    property color warningColor: getContrastRatio(amberColor, systemPalette.base) > minimumContrast ?
                                     amberColor : Qt.lighter(amberColor, 1.7)
    property color warningSurfaceColor: Qt.rgba(warningColor.r, warningColor.g, warningColor.b, 0.18)

    /* An invoice that has been paid. Green means a balance in your favour in an accounting
       program, so the word beside it always says which state it is. */
    property color redColor: "#A3302A"
    property color negativeColor: getContrastRatio(redColor, systemPalette.base) > minimumContrast ?
                                      redColor : Qt.lighter(redColor, 1.7)
    property color negativeSurfaceColor: Qt.rgba(negativeColor.r, negativeColor.g, negativeColor.b, 0.14)

    property color greenColor: "#2E7D4F"
    property color positiveColor: getContrastRatio(greenColor, systemPalette.base) > minimumContrast ?
                                      greenColor : Qt.lighter(greenColor, 1.7)
    property color positiveSurfaceColor: Qt.rgba(positiveColor.r, positiveColor.g, positiveColor.b, 0.16)

    // In dark mode the dialog's colours made a menu the same colour as the dialog under it.
    property color menuWindowColor: isDarkModus() ?
                                        Qt.tint(systemPalette.window, Qt.rgba(textColor.r, textColor.g, textColor.b, 0.12)) :
                                        systemPalette.window
    property color menuBaseColor: isDarkModus() ? menuWindowColor : baseColor

    /** A dialog is a larger card than a menu and is rounded more. */
    property double dialogRadius: 12 * pixelScaleRatio

    property double popupRadius: 8 * pixelScaleRatio
    property int popupPadding: 4 * pixelScaleRatio
    property int popupItemHeight: 33 * pixelScaleRatio
    property int popupItemPadding: 10 * pixelScaleRatio

    property color popupBorderColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.13)

    /** The row under the pointer, or the one the keyboard is on. */
    property color popupHoverColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.055)

    /** The row that is already the value of the field, not the row being pointed at. */
    property color popupSelectedColor: Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.09)

    /** A command that destroys something: set apart by a rule as well as by the colour. */
    property color destructiveColor: negativeColor
    property color destructiveHoverColor: Qt.rgba(negativeColor.r, negativeColor.g,
                                                  negativeColor.b, 0.08)

    /** Under a menu or a list - see StyledPopupBackground, where it is drawn. */
    property color shadowColor: Qt.rgba(0, 0, 0, 0.1)

    // Reference palette
    property SystemPalette systemPalette: SystemPalette{
        colorGroup: SystemPalette.Active
    }

    Component.onCompleted: {
        updatePalette()
    }

    onBaseColorChanged: {
        updatePalette()
    }

    function isDarkModus() {
        // To find if we are in dark modus, check the contrast ratio between
        // a black text and the window base color
        return getContrastRatio(Qt.rgba(1, 1, 1, 0), systemPalette.base) > 8
    }

    function updatePalette() {
        // Adapt colors to have a nice contrast under dark mode
        let defaultLinkColor = Qt.rgba(0, 0, 255)
        if (getContrastRatio(defaultLinkColor, systemPalette.base) > minimumContrast) {
            linkColor = defaultLinkColor;
        } else {
            linkColor = "lightblue"
        }
    }

    /**
     * https://www.w3.org/TR/2008/REC-WCAG20-20081211/#relativeluminancedef
     */
    function colorLuminosity(c) {
        let r = linearRGBValue(c.r);
        let g = linearRGBValue(c.g);
        let b = linearRGBValue(c.b);

        let toReturn = (0.2126 * r) + (0.7152 * g) + (0.0722 * b);
        return toReturn;
    }

    function linearRGBValue(componentValue) {
        let toReturn = componentValue;
        if (toReturn <= 0.03928)
            return toReturn / 12.92;

        toReturn = (toReturn + 0.055) / 1.055;
        return Math.pow(toReturn, 2.4);
    }

    /**
     * https://www.w3.org/TR/WCAG20-TECHS/G17.html#G17-tests
     */
    function getContrastRatio(c1, c2)
    {
        let luminosity1 = 0.05 + colorLuminosity(c1);
        let luminosity2 = 0.05 + colorLuminosity(c2);
        let l1 = c1.hslLightness
        let l2 = c2.hslLightness
        if (luminosity1 < luminosity2)
            return luminosity2 / luminosity1;
        else
            return luminosity1 / luminosity2;
    }

    /**
     * Metrics of the system font, the basis of the scale factor on iOS and Android.
     */
    FontMetrics {
        id: referenceMetrics
    }

    /** A plain TextField, the basis of the scale factor on the desktop. Its height reference is
        24. */
    TextField {
        id: scaleReference
    }
}


