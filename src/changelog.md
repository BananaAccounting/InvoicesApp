# Changelog

## 2026-11-24

* [Enhancement] Redesigned the Estimate/Invoice dialog.
  * One single form: every field of the document is always available, the secondary ones
    folded into the group they belong to, and a group that already holds something opens by
    itself. The four views (Base, Custom 1, Custom 2, Complete) are gone from the dialog.
  * The customer and the document's own data sit side by side in two panels, stacked on a
    narrow screen.
  * A bar at the top says which document is open, how far along the table it is and what it
    totals; a bar at the bottom holds Save and Close. Print, Copy, Create invoice, Settings
    and Help moved into the menu of the top bar, which replaces the tab bar.
  * The commands of the items table (Add, Remove, Move up, Move Down) moved onto its heading.
* [Enhancement] Added navigation between the documents of the table: the arrows at the top
  left, or Alt+Left / Alt+Right, open the previous or the next estimate or invoice without
  leaving the dialog. Unsaved changes are never written without being asked about first.
* [Enhancement] Added to the menu of the top bar the commands to create a new estimate or
  invoice and to delete the open one, so the table does not have to be gone back to.
* [Enhancement] The list that goes to a document shows how each invoice stands - overdue by
  so many days, or due in so many - and can be narrowed to the unpaid ones. An invoice
  counts as paid when the InvoiceDatePayment column of its row holds a date; where the table
  has no such column, neither the state nor the filter is offered.
* [Enhancement] Added a way to go straight to one document of the table: the magnifier
  beside the arrows, or Ctrl+F, opens a list of the documents - number, date, customer,
  amount - that narrows as you type. The list is read from the columns of the table, so a
  table of several hundred rows is listed without opening a single document.
* [Enhancement] The customer panel and the document panel end at the same line, and the
  object and the begin text share one panel, as they follow one another on the printed page.
* [Enhancement] The texts of the document are each where they are printed: the begin text
  above the items table it introduces, the end text after the totals. They used to sit
  together at the bottom, which matched neither. The internal notes, the one field that is
  never printed, are on their own and say so in their title.
* [Enhancement] Save no longer closes the dialog: now that the arrows walk through the
  documents of the table, saving one and going on to the next is the ordinary thing to do.
  A short message confirms the save, and Close is what closes.
* [Enhancement] Added a button beside the customer selector that keeps the address of the
  document as a new contact in the Contacts table.
* [Enhancement] The commands of the items table (Add, Remove, Move up, Move Down) are now
  reached from the ⋮ menu of each row at every window width; the bar of buttons is gone.
* [Enhancement] Removed from the Settings the sections that configured the four views - the
  titles, which views were visible, and the per view field switches - since the dialog now
  has one single form that shows every field.
* [Enhancement] Reworked the look of the dialog:
  * Introduced a type scale, so the name of a field, its value, a heading and the total are
    no longer all the same size.
  * The cards of the form sit on a surface of their own, and the bars above and below the
    page frame it; the frames around the fields are quieter.
  * Fields are slightly taller and the rows of the form better spaced.
  * Two shades of grey instead of four: one means "a group of fields" and is used by the
    cards and by the heading row of the items table, and the bars above and below the page
    are the page itself with a rule. What opens and closes - the disclosure lines, the
    triangles - carries the accent colour, since it can be clicked. Field labels are a
    little less faded.
  * The items table draws its grid as alternating rows instead of a frame around every
    cell: the frame is now shown on the cell under the pointer and on the one being edited.
  * The state of the document - not saved, read only - is a coloured badge beside the
    title instead of another line of grey text.
  * The fields inside a card carry no frame either: they take the colour of the page and
    are read as cut into the card, which is a shade away from it. The frame says which
    field is being edited and nothing else. Fields outside a card keep theirs, since there
    the page and the field are the same colour.
* [Enhancement] Added a toolbar to the top of the dialog, where the window is wide enough to
  hold one: New, Copy, Delete, Print, Create invoice, Settings and Help, each with an icon
  and its name. The names give way to the icons alone on a narrower window, and on a narrow
  screen the commands stay in the ⋮ menu as before.
* [Enhancement] The corners of the fields are rounder: at three points the corner read as a
  mistake in a square rather than as a curve.
* [Enhancement] The page of the dialog carries the shade and the panels on it are the clear
  surface, instead of the other way round: a filled area is seen before what is written
  inside it, so grey panels were read before the document was. The three main panels carry
  an icon in front of their name, so a panel is found by its shape before its name is read.
* [Enhancement] The main button of a dialog is the colour of the text with the page's
  colour written on it - black on white, white on black in a dark theme - instead of the
  accent. The accent is now only what can be clicked.
* [Enhancement] The commands of the document sit on the same line as the title of the
  dialog, as icons, on the trailing edge: go to document, New, Copy, Delete and Print.
  Create invoice, Settings and Help are in the ⋮ menu, where they have a name. The arrows
  that walk through the documents keep the leading edge, drawn as quietly as they are
  always there. The bar takes the colour of the page and has no rule under it: a bar is a
  bar because of what is in it, not because it is painted as a strip.
* [Enhancement] Beside the name of an invoice the dialog says where it stands with the
  customer: paid, overdue by so many days, or due in so many. Three tones and no red, since
  an invoice past its date is a situation to follow and not a fault: amber once the due date
  has gone by, green for one that has been paid, quiet grey for one that is simply not due
  yet, which is where most open invoices are. The due date is read from the document, so it follows the field while it is
  changed, and the payment date from the InvoiceDatePayment column of the row; estimates
  and tables without that column say nothing. What is waiting to be saved is said on a mark
  of its own beside it, since the two can be true at once.
* [Enhancement] The total of the document is in the bar at the bottom, beside Save, and is
  no longer accent coloured: the blue of this dialog means that something can be clicked,
  and a total is read.
* [Enhancement] The totals hang under the trailing end of the items table instead of
  sitting in a panel of their own, as they do on the printed page.
* [Enhancement] The end text and the internal notes are two lines of one panel instead of
  two panels, each folded when it is empty and opening by itself when it holds something.
* [Enhancement] The figures of the dialog are set in tabular numerals, so a column of
  amounts lines up on its decimal point and a figure does not change width while it is
  typed.
* [Enhancement] The heading of the items table is as quiet as the label that names a field,
  and the line that closed every heading cell is gone: the table is read down its columns.
* [Enhancement] The prefix of the address ("Dear Sir") moved into More customer fields,
  which opens by itself on a document that has one. It was a box the width of the panel,
  standing empty above the name on nearly every document.
* [Fix] Saving two different documents without closing the dialog no longer discards the
  operation of the first one.

## 2026-07-27
* [RELEASE BETA] Fixed an error when using the console.log() function

## 2026-02-18
* [RELEASE STABLE] promoted the beta version of 2026-02-09 to stable release

## 2026-02-09
* [RELEASE BETA] Fixed the display of the dialog and the paymenttermindays

## 2025-06-30

* [RELEASE BETA]

* [Enhancement] Add Building Number field.

## 2024-05-06

* [RELEASE BETA]

* [Fix] Fix problem quantity decimals.
  * Now its possible to define quantity without decimals.
  * Solve problem when inserting a quantity with only one digit (when using description and/or date column)
* [Fix] Fix warning with table row model.
* [Fix] Fix problem with item selection from combobox.

## 2024-02-15

* [RELEASE BETA & RELEASE STABLE]

* [Fix] Fix error with Qt 6.7.0 version.

## 2024-02-13

* [RELEASE BETA]

* [Fix] Fix problem with import in invoices table with document change.
* [Fix] Fix problem with column payment term in days not working in the contacts table.

## 2024-02-01

* [RELEASE STABLE] Released as Stable

- Problems since version Qt 6.5.4, solved for Qt version from 6.5.0 or newer:
  * [Fix] Fix the problem with Table width
  * [Fix] Fix problem with long texts
  * [Fix] Fix problem with HD Screens
  * [Fix] Fix problem with scroll
- Changes Qt version from 6.5.0 or newer
  * [Fix] Hides the "Items" settings into the Settings section.
  * [Fix] Fix delete selected rows create new empty invoices
  * [Fix] Fix button move up and button move down
  * [Enhancement] Add subtotal items
  * [Enhancement] Add total and header item types
  * [Enhancement] Add column payment term in days to the contacts
  * [Enhancement] Add currency field to invoices and contacts
- Changes for Qt version lower than 6.5.0
  * [Fix] Change the update message
  
[RELEASE BETA]
- Changes Qt version from 6.5.0 or newer
  * [Fix] Hides the "Items" settings into the Settings section.
- Changes for Qt version lower than 6.5.0
  * [Fix] Change the update message

## 2024-01-29

* [RELEASE BETA]
* [ReleaseNote] This release allows MacOs users to work also with BETA version, but basically they work with the same material as the RELEASE STABLE.

* [Fix] Fix the problem with non-existent components in the Banana version 6.4.3 for MacOs

## 2024-01-25

* [RELEASE BETA]
* [ReleaseNote] This release uses QML components available from Qt version 6.5.0, users with MacOs should use the stable version for now.

* [Fix] Fix the problem with Table width
* [Fix] Fix problem with long texts scrolls without using the max height of visible content 

## 2024-01-16

* [RELEASE BETA]

* [Fix] Fix problem with HD Screens
* [Fix] Fix problem with long texts scrolls
* [Fix] Fix problem in column Type
* 
## 2024-01-15

* [RELEASE BETA]

* [Fix] Fix problem with scroll with BananaPlus compiled with Qt6.6.0 or newer
* [Fix] Fix delete selected rows create new empty invoices
* [Enhancement] Add total and header item types
* [Enhancement] Add column payment term in days to the contacts
* [Enhancement] Add currency field to invoices and contacts
* 
## 2023-08-04

* [RELEASE DEV]

* [Enhancement] Add subtotal items
* [Fix] Fix button move up and button move down

## 2023-07-25

* [RELEASE STABLE] Released as Stable
* [RELEASE DEV] Released as Dev

Changes availables only with BananaPlus version 10.1.9 or newer.

* [Enhancement] Let print two or more invoices together
* [Enhancement] Add new items with Ctrl + Enter

## 2023-07-21

* [RELEASE STABLE] Released as Stable
* [RELEASE DEV] Released as Dev

Changes availables only with BananaPlus version 10.1.7 or newer.

* [Fix] Fix discount percentage is not showed in the printed invoice

## 2023-07-18

* [RELEASE STABLE] Released as Stable
* [RELEASE DEV] Released as Dev

Changes availables only with BananaPlus version 10.1.7 or newer.

* [Fix] Fix vat is calculated even when vat mode set to no vat
* [Fix] Fix after setting decimals to 4 digits totals remain with 2 digits
* [Fix] Fix in settings tab the option's switchs are not visibles when the dialog is resized
* [Fix] Fix in invoice dialog the move item down button is not active
* [Fix] Fix moving up / down an item create an invalid item object
* [Fix] Fix creating an invoice from an estimate doesn't update the due date (payment term)
* [Fix] Fix the due date can't be left empty
* [Fix] Fix in settings tab the vertical scrollbar has to be always visible
* [Fix] Fix wrong dialog title for estimates
* [Fix] Fix wrong translation for Dutch language in invoice dialog

## 2023-04-17

* [RELEASE STABLE] Released as Stable
* [RELEASE DEV] Released as Dev

* [Fix] Fix with BananaPlus RC (Qt 6.5) it is not possible to enter in edit in text fields over the table header.

## 2023-04-05

* [RELEASE STABLE] Released as Stable
* [RELEASE DEV] Released as Dev

* [Fix] Fix the invoice discount entered as percentage is set vat inclusive even if the invoice is vat exclusive.

## 2023-04-03

* [RELEASE STABLE] Released as Stable
* [RELEASE DEV] Released as Dev

Changes availables only with the latest BananaPlus Insider version (10.0.13.340 or newer).

* [Fix] Fix error opening dialog with Qt6.6
* [Fix] Fix vat total not showed in the invoice dialog

## 2022-12-14

* [RELEASE STABLE] Released as Stable
* [RELEASE DEV] Released as Dev

* Fix crash when closing invoice dialog (this error occured only with the latest BananaPlus Insider version 10.0.13.340 or newer).

## 2022-12-06

* [RELEASE STABLE] Released as Stable
* [RELEASE DEV] Released as Dev

Common changes:

* [Fix] Fix changing from incl vat to excl vat or vice versa should not change the unit price.
 This could be correct from a develop point of view to update the unit price, 
 but from a user point of view this is not logical and a cause of errors.
* [Fix] Fix entering the customer does't visualize the corresponding customer entry
* [Fix] Apply changes to new documents settings to the current document
 User expect that changes in the settins tab also update the settings of the currente invoice.
* [Fix] Other small fixes and enhancements.
* [Enhancement] New setting default, the default vat code is set to per default to all new invoice items.
* [Enhancement] Adapt to Qt6

Changes availables only with the latest BananaPlus Insider version (10.0.13.340 or newer).

* [Fix] Fix progressive estimates and invoices number with alpha-numeric formats like "INV034" or "2022-034"
* [Enhancement] Simplify and reorganize views for new files
  * Only the views Base and Full are visible per default
  * The available views are called Base, Custom 1, Custom 2 and Full
  * The field Begin text is visible per default
  * The address fields Prefix, Extra and PO and visible per default
  * The items columns Quantitiy and Unit price are visible per default
  * The field deposit is visible per default
  * For existing files those settings remain unchanged
* [Enhancement] Remove field Customer reference (custom fields are used instead)
* [Enhancement] Separate fields Phone/Email and Vat-/Fiscal-Number
* [Enhancement] Let open protected invoices and estimates in read only mode
 
## 2022-09-21

* [Fix] Fix invoice number is not udpated when changed in the invoice / estimates table

## 2022-09-19

* [Fix] Fix error opening invoice editor when new invoice title is empty

## 2022-06-30

* [RELEASE DEV] Released as Dev
* [Fix] Fix number input in locale format does not validate

## 2022-05-11

* [RELEASE DEV] Released as Dev
* [Fix] Fix percentages without decimals include a dot '.' in the print (ex.: 30.%)

## 2022-03-31

* [RELEASE STABLE] Released as Stable
* [Fix] Fix the language of the invoice title is not that of the document
* [Fix] Fix the language of the invoice title is not updated when changing the language
* [Fix] Fix the language of the invoice title is not updated when changing the customer
* [Enhancement] Show extension's version in the notification bar message
* [Enhancement] Add fields for business units names (advanced plan)

## 2022-03-08

* [Fix] Update chinese translations

## 2022-02-10

* [RELEASE STABLE] Released as Stable
* [FIX] Fix article search is case sensitive
* [FIX] Fix highlight in the combo box, the item that match completely of partially the entered text is not highlighted
* [FIX] Fix can not clear the item quantity, the user can not enter an item as description (quantity and price empty)
* [FIX] Fix quantity for articles without price is set to 1, the user can not use predefined articles as description (quantity and price empty)

## 2022-02-08

* [RELEASE STABLE] Released as Stable
* [FIX] Fix button create invoice does not create any invoice
* [FIX] Fix button duplicate invoice does not create any invoice

## 2022-02-07

* [RELEASE STABLE] Released as Stable
* [FIX] Fix save button not working due to a property missing in the invoice document
* [FIX] Fix text fields doesn't automatically scroll horizontally, edited text beyond the field's with is not visible
* [TODO] Fix overwrapping article's descriptions that span over more lines

## 2022-02-01

* [RELEASE STABLE] Released as Stable
* [FIX] Add payment date to invoice json to determine if an invoice is paid

## 2022-01-31

* [RELEASE BETA] Released as Beta
* [FIX] Fix language, currency and contacts combobox were empty and did not show the current values
* [FIX] Fix text in contacts combobox was deleted while entering text
* [FIX] Changes in custom fields text was not immediately take over


## 2022-01-27

* [FIX] Fix some italian translations

## 2022-01-27

* [RELEASE BETA] Released as Beta
* [ENHANCEMENT] Show a notification to the user when an updated extension is installed

## 2022-01-25

* [BUG] Fix vat code V0 in invoice's items table is not pre-selected in the combo box
* [ENHANCEMENT] Show in invoice dialog the total for the vat rate 0%
* [ENHANCEMENT] Show in translations dialog at least the mains languages german, italian, french and english

## 2022-01-17

* [BUG] Fix some translations

## 2022-01-12

* [BUG] Fix changes to application's setting vat mode are not saved
* [BUG] Fix first item of news invoices has the item number set as the invoice number
* [BUG] Fix changes to invoice items vat rates are not saved
* [BUG] Fix vat number and fiscal number are not resumed from the contact table
* [BUG] Fix invoice (or estimate) progessive number doesn't consider archived documents

## 2021-12-23

* [BUG] Fix article's unit price is resumed resumed in the invoice dialog with 4 decimals instead of 2 decimals

## 2021-12-22

* [BUG] Fix invoice number in the description of new invoices
* [BUG] Fix invoice language was not correctly resumed from the contact table
* [BUG] Fix invoice without a valid language is not printed

## 2021-12-09

* [BUG] Fix F6 (Cmd-6) on Invoice Id column skip a number
* [Enhancement] For new item rows the inserted default quantity is "1" instead of "1.00"
* [BUG] Fix invoice language is not updated when a contact is selected from the combo box
* [Enhancement] Add a dialog to show the display properties and the applied pixel ratio (Ctrl+Alt+9, Cmd+ALt+9 on macOS)
* [BUG] Fix custom fields descriptions are not updated while printing
* [BUG] Fix empties custom fields remain in the printing
* [BUG] Fix key F9 create new invoices on empty rows
* [BUG] Fix supplier info are not updated in the invoice and in the print out

## 2021-11-23

* [Enhancement] Let search items by description
* [Enhancement] Let search customers by name, address, email or fiscal number
* [Enhancement] Add customer fields to the invoice
* [Enhancement] Check entered dates and notify the user if the date is not valid
* [Bug] Fix the entered item date is not saved
* [Bug] Fix tab key on field item quantity does not save the edited text
* [Bug] Fix textes and translations

## 2021-10-13

* First beta release

### Main changes

* [Enhancement] Add in the items the discount column (require advanced plan)
* [Enhancement] Add in the items the date column (require advanced plan)
* [Enhancement] Let insert items quantity and unit price with 4 or more decimals
* [Enhancement] Let insert multi line text in the item's description
* [Enhancement] Let insert multi line text in the invoice's begin text
* [Enhancement] Let choose which invoice's fields are visibles
* [Enhancement] Let choose which item's columns are visibles
* [Enhancement] Let insert bold text in item's description, invoice's begin text and invoice's end text
* [Enhancement] Let set the title for new invoices and estimates
* [Enhancement] Add views to the dialog
* [Bug] Resolves an issue where text changes sometimes were not applied if the enter key was not pressed
* [Bug] Resolves an issue related to clipped text fields on hdpi monitors under window

### Other changes

* [Enhancement] Add address fields Postbox and Extra
* [Enhancement] Add address fields Postbox and Extra
* [Enhancement] Add smart fill to the customer language column
* [Enhancement] Add in the edit invoice dialog the languages spanish, portuguese, russia, dutch and chinese
* [Enhancement] Add in the edit invoice dialog all the languages present in the customer table (user defined languages)
* [Enhancement] Add help button to dialogs;
* [Enhancement] In the edit invoice dialog the width of invoice details fields grows with the widht of the dialog;
* [Enhancement] In the edit invoice dialog the height of invoice articles a grows with the height of the dialog;
* [Enhancement] The dimension of the invoice dialog is saved and restored at the next opening (require the last version of Banana Accounting);
* [Enhancement] Support dynamic switch to dark mode
* [Enhancement] Add the invoice / estimate total to the dialog's top right corner
* [Bug] Fix textes and translations

### To do

* [Enhancement] Simplify the search of customers and articles
* [Enhancement] Allow to add customer fields to the invoice
* [Enhancement] Allow to print remainders
* [Enhancement] Allow to print delivery note
* [Enhancement] Add status to the invoice (draft, sent, remainder1, canceled, ...)
* [Enhancement] Allow to to insert totals and subtotals of items


## 2021-08-24

* [Bug] Fix under macOs dark mode item's texts are not visible;

## 2021-03-16

* [Bug] Prints amounts for items without price (0.00) but with quantity

## 2021-02-03

* [Enhancement] Doesn't prints amounts for items used as notes (items without price)

## 2021-01-18

* [Bug] Fix error invoiceObj is not defined in command duplicate;

## 2021-01-13

* [Bug] Fix translations errors;

## 2020-12-01

* [Enhancement] Add fields for deposit's amount and deposit's description;

## 2020-11-26

* [Bug] Fix changing invoice's notes in the dialog will not update the Note's field in the invoice's table;
* [Bug] Fix creating a new invoice doesn't set the expiring date;

## 2020-11-18

* [Bug] Fix when adding an item to the invoice, the item's price is set to amount_vat_exclusive or amount_vat_inclusive depending on invoice's settings;

## 2020-10-27

* [Enhancement] Add copy and paste of invoice's rows;

