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
       measured from a plain TextField, 24 high on macOS where the sizes were chosen, so the
       ratio is exactly 1 there. */
    readonly property double referenceTextHeight: 15.3
    readonly property double styleDependentRatio: scaleReference.height / 24
    readonly property double fontBasedRatio: Math.max(referenceMetrics.height, 1) / referenceTextHeight
    property double pixelScaleRatio: Qt.platform.os === "ios" || Qt.platform.os === "android" ?
                                         fontBasedRatio : styleDependentRatio

    property int defaultMargin: 10 * pixelScaleRatio

    /* Spacing scale: four inside a group of fields, eight between the parts of one line,
       sixteen between sections. */
    readonly property int spacingTight: 4 * pixelScaleRatio
    readonly property int spacingBase: 8 * pixelScaleRatio
    readonly property int spacingSection: 16 * pixelScaleRatio

    /* The colour of a label that names a field: read once to find the field, while the value
       beside it is read every time. Both at full strength made a wall of equal text. */
    /* One step behind the value it names, not two: at half opacity a form full of labels
       came out washed on anything but a perfect screen. */
    readonly property color labelColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.72)

    /* The type scale: a caption, the body, a heading, and the one figure the document is
       about, all from the system font. */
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

    /* The name of a field, a caption, a unit. Eight hundredths under the body and not two:
       at 0.92 only the grey told a label from its value. Smaller is what makes it
       secondary, which is why the grey could then be lifted - see labelColor. */
    readonly property font labelFont: scaledFont(0.88, Font.Normal)

    // A sentence meant to be read: a notice, a message. The size of the values of the form.
    readonly property font bodyFont: scaledFont(1.0, Font.Normal)

    /* The name of a column of a table. Not a label: a label stands beside the one value it
       names, while a heading stands over a column of figures and has to be found again from
       any row of it - so it carries the weight a label gives up, and the size of the figures
       under it. */
    readonly property font tableHeaderFont: scaledFont(1.0, Font.DemiBold)

    // Headings of the sections of a page.
    readonly property font sectionTitleFont: scaledFont(1.18, Font.DemiBold)

    /* The title of a card: a step below a section heading, a step above the body. A
       hundredth over the body was no step at all - weight at the same size is the weakest
       signal there is. */
    readonly property font cardTitleFont: scaledFont(1.1, Font.DemiBold)

    /* The name of a command, in the bubble that opens under its icon. The size of a label:
       a tooltip is a caption, read once and then not again. */
    readonly property font toolTipFont: scaledFont(0.88, Font.Normal)

    /* The word on a state mark - see StatePill in DlgInvoice. Small because a pill is a
       mark and not a sentence, bold to make up for it. */
    readonly property font pillFont: scaledFont(0.88, Font.DemiBold)

    /* The name of the open document. A clear step over a section heading, or the bar reads
       as one more section of the form. */
    readonly property font documentTitleFont: scaledFont(1.3, Font.DemiBold)

    // The total: the one figure the whole document is about.
    readonly property font totalFont: scaledFont(1.3, Font.DemiBold)

    /* The word in front of that figure: bold like it, so the last line of the block is the
       heaviest, but at the size of the body - the figure is what counts. */
    readonly property font totalLabelFont: scaledFont(1.0, Font.DemiBold)

    /* The same figure in the bar at the foot of the window: a step larger again, so the
       amount carries the bar and the word beside it stays a label. */
    readonly property font grandTotalFont: scaledFont(1.55, Font.DemiBold)

    /* Corner radius, shared so controls read as one style. At three points a corner reads
       as a mistake in a square rather than as a curve; five is where a small control starts
       to look drawn on purpose. */
    property double cornerRadius: 7 * pixelScaleRatio
    property double cornerRadiusSmall: 5 * pixelScaleRatio

    /* The height of a field and of a button. At 28 the text was pressed against the frame
       and the form looked cramped beside buttons six points taller. */
    property int fieldHeight: 30 * pixelScaleRatio
    property int controlHeight: 34 * pixelScaleRatio

    /* Two sizes, and one weight for all of them. */
    property real iconSize: 16 * pixelScaleRatio
    property real iconSizeSmall: 14 * pixelScaleRatio
    /* Thin: at two whole pixels the drawings read as heavy beside the text they stand next
       to, which is drawn with strokes of about one. Not rounded to a whole pixel any more -
       one pixel is faint, two is the weight being left behind, and the half pixel between
       them is the one that looks right. */
    property real iconStroke: Math.max(1, 1.5 * pixelScaleRatio)

    // Colors
    property double minimumContrast: 4.5
    property color baseColor: systemPalette.base
    property color buttonColor: systemPalette.button
    // Unused since the version notification bar was removed from DlgInvoice. Status
    // banners now use accentSurfaceColor below. Kept commented in case it is needed again.
    // property color notificationBarColor: isDarkModus() ? "#0C0C0C" : "#DEEEF7" // HEX: #DEEEF7 RGB: 222, 238, 247
    property color textColor: systemPalette.text
    property color linkColor: "blue"
    property color selectionColor: systemPalette.highlight
    property color selectedTextColor: Qt.platform.os === "osx" ? systemPalette.text : systemPalette.highlightedText

    // Banana brand blue, used for primary actions and selected/active states.
    // Automatically brightened in dark mode if the plain brand color wouldn't
    // have enough contrast against the window background.
    property color bananaBlue: "#354894"
    property color accentColor: getContrastRatio(bananaBlue, systemPalette.base) > minimumContrast ?
                                     bananaBlue : Qt.lighter(bananaBlue, 1.6)
    property color accentColorHover: Qt.lighter(accentColor, 1.12)
    property color accentColorPressed: Qt.darker(accentColor, 1.12)
    property color accentTextColor: "white"

    // Neutral tokens derived from the theme's own text color, so borders/hover
    // states/muted text stay correct in both light and dark mode automatically.
    /* The hairline of the chrome: a button, a rule, the edge of a cell under the pointer.
       Lightened to 0.2 once, and the frames then stopped being found when looked for. */
    property color borderColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.3)
    property color borderColorStrong: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.45)
    /* The frame of a field at rest, and under the pointer. */
    property color fieldBorderColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.11)
    property color fieldBorderHoverColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.24)

    property color hoverColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.1)
    property color pressedColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.12)
    property color mutedTextColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.55)

    /* A control that cannot be used: the arrow at the end of the table. Lighter than muted
       text, which it used to share - a command that was off then looked the same as a word
       that is merely secondary. */
    property color disabledColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.28)
    // Fainter than borderColor on purpose: it divides sections, which is structure, and must
    // not be mistaken for the rule above a total. Here the space around the line separates.
    property color separatorColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.18)

    /* The seam inside a panel: the line between the items and their totals. Fainter than
       the rule between two sections, because the two halves are one thing read twice. */
    property color panelDividerColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.1)

    // Tinted surface for status banners. Derived from the accent rather than from the
    // text colour, so it stays clearly distinct from the page instead of blending into
    // it, and follows the theme on its own.
    property color accentSurfaceColor: Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.12)

    /* The surfaces of the window, mixed from the text colour rather than taken from the system
       palette: a translucent tint lands the same way in both themes, while
       systemPalette.button came out almost the colour of the page on one platform and far from
       it on another. */
    property color surfaceColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.03)
    property color barColor: baseColor

    /* The ground the form is laid on: the page carries the shade and the panels are the
       clear surface. The other way round, the panels were read before the document. */
    property color pageColor: Qt.tint(baseColor, Qt.rgba(textColor.r, textColor.g, textColor.b, 0.045))

    /* The main action of a dialog: the text colour filled with the page colour. It asks
       for no accent, so the accent is free to mean "this can be clicked". */
    property color primaryFillColor: textColor
    property color primaryTextColor: baseColor

    /* The edge of a panel. A panel is barely a shade off the page, which is too little to
       end it, so the edge is drawn - as faintly as it can be and still be there. */
    property color surfaceBorderColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.09)

    /* The same grey, mixed down onto the page so that it covers. The heading row of the
       items table needs it: its cells are laid out again whenever the width of the
       Description column changes, and the ones the view leaves behind stay painted. */
    property color surfaceColorOpaque: Qt.tint(baseColor, surfaceColor)

    /* Every other row of the items table, felt rather than seen or it competes with the
       figures it carries. */
    property color rowAlternateColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.06)

    /* The two colours of a row, mixed down onto the clear surface: translucent over a grey
       page, a row would be read as the page and an alternate one come out twice as dark. */
    property color rowColorOpaque: baseColor
    property color rowAlternateColorOpaque: Qt.tint(baseColor, rowAlternateColor)

    /* The line between one row of the items table and the next. Horizontal only: a column is
       told from the next by the space around its figures, and a grid of boxes reads as a
       spreadsheet rather than as the lines of a document. Fainter than the rule under the
       column names, which ends the heading. */
    property color rowSeparatorColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.07)

    /* The row under the pointer. Lighter than hoverColor, which marks a control about to be
       pressed: a row is not a button, and the tint only says which line the pointer is on. */
    property color rowHoverColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.04)
    property color rowHoverColorOpaque: Qt.tint(baseColor, rowHoverColor)

    /* The trailing row of the items table, the one that adds a line. A tint of the accent
       and not of the text: it is a control and not a row of the invoice. */
    property color newRowColor: Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.07)
    property color newRowColorOpaque: Qt.tint(baseColor, newRowColor)

    /* Something that wants attention without being wrong: a document with changes that are
       not saved yet. Brightened in dark mode like the accent above, for the same reason. */
    /* Darker than it was: at #B5730C a word on its own tinted ground came out at about
       four to one against the page, under what a small bold word needs. */
    property color amberColor: "#8F5A00"
    property color warningColor: getContrastRatio(amberColor, systemPalette.base) > minimumContrast ?
                                     amberColor : Qt.lighter(amberColor, 1.7)
    property color warningSurfaceColor: Qt.rgba(warningColor.r, warningColor.g, warningColor.b, 0.18)

    /* Something settled: an invoice that has been paid. Desaturated, since there is
       nothing to do about it. Green means a balance in your favour in an accounting
       program, so the word beside it always says which state it is. */
    /* An invoice that should have been paid and has not been: the one state here about the
       world outside the window, and the only one red is spent on. Amber means "this window is
       waiting on you", and the two used to share it. */
    property color redColor: "#A3302A"
    property color negativeColor: getContrastRatio(redColor, systemPalette.base) > minimumContrast ?
                                      redColor : Qt.lighter(redColor, 1.7)
    property color negativeSurfaceColor: Qt.rgba(negativeColor.r, negativeColor.g, negativeColor.b, 0.14)

    property color greenColor: "#2E7D4F"
    property color positiveColor: getContrastRatio(greenColor, systemPalette.base) > minimumContrast ?
                                      greenColor : Qt.lighter(greenColor, 1.7)
    property color positiveSurfaceColor: Qt.rgba(positiveColor.r, positiveColor.g, positiveColor.b, 0.16)

    // Surface of the menus. In dark mode the dialog's own colours made a menu the same colour
    // as the dialog under it, border included, so a little text colour is mixed in to lift it.
    // Opaque, unlike the tokens above. The light theme keeps the system colours.
    property color menuWindowColor: isDarkModus() ?
                                        Qt.tint(systemPalette.window, Qt.rgba(textColor.r, textColor.g, textColor.b, 0.12)) :
                                        systemPalette.window
    property color menuBaseColor: isDarkModus() ? menuWindowColor : baseColor

    /* What a menu and the list of a combo box are made of - one set of values for both, since
       they are the same object to the eye. */
    /** A dialog is a larger card than a menu and is rounded more, or the corner reads as
        the same corner on something four times the size. */
    property double dialogRadius: 12 * pixelScaleRatio

    property double popupRadius: 8 * pixelScaleRatio
    property int popupPadding: 4 * pixelScaleRatio
    property int popupItemHeight: 33 * pixelScaleRatio
    property int popupItemPadding: 10 * pixelScaleRatio

    property color popupBorderColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.13)

    /** The row under the pointer, or the one the keyboard is on. */
    property color popupHoverColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.055)

    /** The row that is already the value of the field - not the same thing as the row being
        pointed at, which is why it is not the same colour. */
    property color popupSelectedColor: Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.09)

    /** A command that destroys something: Delete, Remove. Set apart from the ordinary
        commands by a rule as well, so the colour is never the only thing saying it. */
    property color destructiveColor: negativeColor
    property color destructiveHoverColor: Qt.rgba(negativeColor.r, negativeColor.g,
                                                  negativeColor.b, 0.08)

    /** Under a menu or a list. Black at a tenth, laid down in a few passes - see
        StyledMenu, where it is drawn. */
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


