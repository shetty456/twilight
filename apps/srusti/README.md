# Dinachari (ದಿನಚರಿ)

Dinachari is an offline-first Kannada calendar. The Flutter package and app directory are named `srusti`.

## Setup

Install [FVM](https://fvm.app/) and run these commands from the Twilight repository root. The pinned Flutter version is in `.fvmrc`.

```sh
make setup
make srusti-web
```

The web preview opens in Chrome at `http://localhost:3000`. Use `make srusti-web WEB_PORT=3001` if that port is occupied. The preview runs without an API or a font CDN.

For Android, start an emulator or connect an Android device. On macOS, an iOS simulator can also be selected. Run `fvm flutter devices` for device IDs.

```sh
cd apps/srusti
fvm flutter run -d <device-id>
```

## Checks

Run these commands from `apps/srusti` after workspace setup.

```sh
fvm flutter analyze
fvm flutter test
```

Flutter generates localization code from `lib/l10n/app_kn.arb`. Noto Serif Kannada gives the month heading and masthead a printed look. Noto Sans Kannada handles controls and the compact calendar entries. Both fonts are bundled for offline use. [Noto Kannada fonts](https://github.com/notofonts/kannada) · [SIL Open Font License](assets/fonts/OFL.txt).

## Calendar data

The month grid works offline and uses Gregorian dates. For 2026 and 2027, the Kannada sample notice marks the illustrative tithi, nakshatra, and lunar phase labels. They do not describe actual lunar dates. Sources for the selected fixed-date observances include [India Post](https://www.indiapost.gov.in/holidays-list), the [Indian Institute of Remote Sensing](https://www.iirs.gov.in/holidaycalender/), and [Karnataka central offices](https://gstkarnataka.gov.in/media/pdf/notifications/public-notices/2025-12-31_Holiday_List_for_the_year_2026_20251231_120602.pdf#page=2).

The month and day views share the same offline Panchanga repository. The daily view labels sample values and displays unavailable fields explicitly. It reads the local schedule and opens the existing event editor placeholder for the selected day. Verified Panchanga for January 2026 through December 2027 and the event form are planned for later phases.
