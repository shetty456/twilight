# Dinachari (ದಿನಚರಿ)

Dinachari is a two-screen, offline Kannada calendar. Tap a date in the traditional month grid to open its daily details. The Flutter package and app directory are named `srusti`.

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

Run `fvm flutter test --platform chrome` to check the same calendar flow in the browser.

Flutter generates localization code from `lib/l10n/app_kn.arb`. The app bundles Noto Serif Kannada for month headings, Noto Sans Kannada for controls and notes, and Barlow Condensed for the printed date numerals and English captions. [Noto font license](assets/fonts/OFL.txt) · [Barlow font license](assets/fonts/OFL-Barlow.txt).

## Calendar data

The month grid works offline and uses Gregorian dates. For 2026 and 2027, month grid accessibility labels and the daily Panchanga notice identify the illustrative Panchanga entries, lunar phases, and sunrise and sunset times. Sources for the selected fixed-date observances include [India Post](https://www.indiapost.gov.in/holidays-list), the [Indian Institute of Remote Sensing](https://www.iirs.gov.in/holidaycalender/), and [Karnataka central offices](https://gstkarnataka.gov.in/media/pdf/notifications/public-notices/2025-12-31_Holiday_List_for_the_year_2026_20251231_120602.pdf#page=2).

Both views share the same local sample data. The daily screen shows `ಲಭ್ಯವಿಲ್ಲ` for missing details. See the [MVP scope, implementation plan, and testing requirements](AGENTS.md).
