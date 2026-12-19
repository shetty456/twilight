# Dinachari (ದಿನಚರಿ)

## Product vision

Build a simple Kannada-first calendar for people who know the traditional Sri Mahalakshmi printed calendar and want the clarity of a modern daily schedule. Use those products as references for familiar date reading and easy scheduling. Create an original interface and use independently sourced calendar data.

## MVP scope

- The monthly screen is the home screen. Place Kannada weekday labels down the left, starting with Sunday, with weeks advancing to the right. Keep month navigation and the Today action visible while the date grid scrolls.
- The daily screen shows one date with a spacious schedule and a visible action for creating an event.
- The event editor supports creating and editing a simple local event.
- Target Android first and preserve iOS compatibility. Use the web runner for development.
- The monthly and daily screens use the same Panchanga repository for sample values and fixed-date observances. The daily screen also reads the local schedule. The event form is later work.

## Architecture

- Keep Flutter on the stable version pinned by the root `.fvmrc` and use the Dart pub workspace and root lockfile.
- Organize app composition and theme under `lib/app`, localization under `lib/l10n`, and monthly calendar, daily calendar, and events under `lib/features`. Keep infrastructure inside the feature that owns it.
- Use Riverpod for application state and repository injection. Keep widgets independent of storage APIs and pass the selected local date between screens.
- Persist personal events on the device through `EventRepository`. The foundation uses SharedPreferences for a small local collection and stores timed event instants in UTC. Render event times in local time.
- Bundle reviewed, read-only calendar data for January 2026 through December 2027 in a later phase. Research and verify dated facts from sources that permit redistribution. Record source, region or calendar convention, and coverage with the dataset. Bundle the resulting data as app assets and keep it separate from personal events. Treat unavailable traditional information as missing outside the dataset's coverage.

## Design

- Write user-facing text in Kannada ARB resources and use locale-aware date formatting. Bundle Noto Sans Kannada so Kannada text works offline.
- Use Material 3 through `packages/ui` and the shared neutral surfaces. Use a warm red brand color, a clear reading order for dates, and enough room for Kannada text and font scaling.
- Keep the monthly view easy to scan, the daily view spacious, and the editor focused on the minimum fields. Use text and semantics alongside color to indicate significant dates and interactions.

## Non-goals

The MVP excludes backend services, authentication, AI, ads, Google Calendar integration, and cross-device sync. Calendar facts and user events must be available locally during normal use.
