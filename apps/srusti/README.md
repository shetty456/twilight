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

Flutter generates localization code from `lib/l10n/app_kn.arb`. The bundled [Noto Sans Kannada](https://github.com/google/fonts/tree/9d71243b7/ofl/notosanskannada) font uses the [SIL Open Font License](assets/fonts/OFL.txt).

## Foundation status

The monthly, daily, and event editor screens are navigable shells. The local event repository is ready for integration when the event form and schedule are built. The plan is to bundle verified calendar data for January 2026 through December 2027 in a later phase.
