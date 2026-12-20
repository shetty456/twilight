# Dinachari (ದಿನಚರಿ)

## Product vision

Perfect the visual experience of reading a Kannada calendar and moving between a month and a day. Draw on the familiar layout of a Sri Mahalakshmi printed calendar and the spacious hierarchy of Google Calendar's day view. Use original designs.

## MVP scope

The app has two screens.

1. The monthly home screen uses Kannada weekday labels down the left, Sunday first, with weeks advancing to the right. Swipe horizontally to change months and tap a date to open its day view.
2. The daily screen opens on the selected Gregorian date and shows its Kannada weekday, relevant observances, and Panchanga details. Support swipes, previous and next day controls, and returning to the month grid.

The MVP includes Gregorian date calculations, static local demonstration data, responsive mobile layouts, and bundled Kannada typography. Target Android first, keep iOS compatibility, and use the web preview for development.

## Out of scope

Personal event management, an event creation screen, reminders and notifications, a Panchanga calculation engine or API integration, databases including SQLite, authentication, backend services, and Google Calendar integration.

## Implementation plan

1. Keep date selection and paging in Flutter widget state. Pass the selected civil date directly from the month screen to the day screen. Use the stable SDK pinned by the workspace `.fvmrc`.
2. Share a single read-only source of local sample data across both views. Identify illustrative lunar information in the month grid's accessibility labels and in the daily Panchanga notice. Keep real fixed-date observances distinct and show unavailable fields as `ಲಭ್ಯವಿಲ್ಲ`. Keep the calendar usable outside the sample date range.
3. Fit the month grid in one viewport at standard phone sizes and text settings. Keep dates prominent, show up to two compact captions for notable dates, and keep full details in the day view. Permit vertical overflow for short windows and larger accessibility text. Use the shared Material 3 controls and neutral surfaces from `packages/ui`.
4. Keep Kannada copy in the ARB resources and render it with bundled Noto Sans Kannada. Use shared Google Sans Flex for Latin date numerals and English weekday abbreviations.

## Testing requirements

- Run `fvm flutter analyze` and `fvm flutter test` from `apps/srusti` after calendar changes.
- Cover Gregorian month lengths, leap years, paging across month and year boundaries, the current date highlight, and navigation between the month and selected day.
- Check the date, weekday, and previous and next day navigation. Verify that both screens agree on the sample data, that the sample notice is visible where appropriate, and that missing values remain unavailable.
- Check narrow mobile widths and enlarged Kannada text. Use the Chrome preview to verify type rendering, control visibility, and the transition between the two screens.
