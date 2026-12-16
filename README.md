# Twilight

Flutter monorepo for the studio's product portfolio. Shared infrastructure lives in `packages/`; each product lives in `apps/`. Starting a new product means creating a thin app shell and connecting it — not rebuilding the platform.

---

## Prerequisites

| Tool | Install |
|------|---------|
| FVM | `brew tap leoafarias/fvm && brew install fvm` |
| Melos | `dart pub global activate melos` (then add `~/.pub-cache/bin` to your PATH) |

> All Flutter commands in this repo run through **FVM**. Do not use a globally installed `flutter` directly.

---

## Initial Setup

```bash
# 1. Clone the repo
git clone https://github.com/shetty456/twilight.git
cd twilight

# 2. Install the pinned Flutter version
fvm install

# 3. Resolve all workspace dependencies
fvm flutter pub get

# 4. Verify everything is in order
fvm flutter analyze
```

---

## Running an App on Your Phone

Connect your device via USB (enable USB debugging on Android / trust the Mac on iOS).

```bash
# List connected devices
fvm flutter devices

# Run the deeksha app on a specific device against the shared testing backend
cd apps/deeksha
fvm flutter run -d <device-id>

# Or let Flutter pick the only connected device
cd apps/deeksha
fvm flutter run
```

The default API is `https://origin-production-5ab8.up.railway.app/api/v1/`.
Set `--dart-define=API_BASE_URL=https://<host>/api/v1/` to use another backend.

> For iOS you need Xcode installed and a valid Apple developer account configured.

---

## Making Changes

1. Edit code in `apps/<your-app>/` for product-specific features.
2. Edit code in `packages/<package>/` for shared infrastructure.
3. Re-run the app — hot reload (`r`) and hot restart (`R`) work as normal in the running session.

After changing any `pubspec.yaml`:

```bash
fvm flutter pub get
```

---

## Building for Distribution

### Android APK (sideload / testing)

```bash
cd apps/deeksha

# Debug APK
fvm flutter build apk --debug \
  --dart-define=APP_ENV=development

# Release APK (requires signing config — see docs/flavors.md)
fvm flutter build apk --release \
  --dart-define=APP_ENV=production \
  --dart-define=API_BASE_URL=https://<production-host>/api/v1/
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

### Android App Bundle (Google Play)

```bash
cd apps/deeksha
fvm flutter build appbundle --release \
  --dart-define=APP_ENV=production \
  --dart-define=API_BASE_URL=https://<production-host>/api/v1/
```

Output: `build/app/outputs/bundle/release/app-release.aab`

### iOS Archive (App Store / TestFlight)

```bash
cd apps/deeksha
fvm flutter build ipa --release \
  --dart-define=APP_ENV=production \
  --dart-define=API_BASE_URL=https://<production-host>/api/v1/
```

> Requires Xcode, a provisioning profile, and an Apple distribution certificate.

---

## Common Workspace Commands

Run from the **repo root**. Use `make help` to see all available commands.

```bash
make setup          # Install Flutter SDK + resolve dependencies (first time)
make get            # Resolve dependencies
make analyze        # Static analysis
make format         # Format all Dart code
make test           # Run all tests
make clean          # Clean build artifacts
make run APP=deeksha
make build-apk-debug APP=deeksha
make build-apk APP=deeksha API_BASE_URL=https://<production-host>/api/v1/
make build-aab APP=deeksha API_BASE_URL=https://<production-host>/api/v1/
make build-ipa APP=deeksha API_BASE_URL=https://<production-host>/api/v1/
```

Use `APP=sneha`, `APP=deeksha` or `APP=sri`. Omitting `APP` keeps the
deeksha as the default. Build artifacts are written under the selected app's
`build/` directory.

Or run the underlying commands directly:

```bash
fvm flutter analyze
fvm dart format .
bash scripts/test_workspace.sh
```

---

## Creating a New App

See **[docs/creating-an-app.md](docs/creating-an-app.md)** for the full step-by-step guide.

The short version:

1. Create a Flutter app in `apps/<your-product>`
2. Update the `name`, bundle ID, and `ProductConfig` in the new app
3. Add the new path to the `workspace:` list in the root `pubspec.yaml`
4. Add the new path to `packages:` in `melos.yaml`
5. Run `fvm flutter pub get` from the root
6. Start building features

---

## Repository Structure

```
twilight/
├── apps/
│   ├── deeksha/
│   ├── sneha/
│   └── sri/
├── packages/
│   ├── core/              # Config, errors, logging, result type
│   ├── auth/              # Auth abstractions and Riverpod providers
│   ├── network/           # Dio client, interceptors, error mapping
│   ├── ui/                # Theme, shared widgets, design primitives
│   ├── analytics/         # Analytics interface (no-op default)
│   ├── ads/               # Opt-in AdMob integration and consent flow
│   └── storage/           # Key-value storage abstraction
├── docs/                  # Architecture and workflow documentation
├── .fvmrc                 # Pinned Flutter version
├── pubspec.yaml           # Dart pub workspace root
└── melos.yaml             # Melos script runner
```

---

## Documentation

| Doc | What it covers |
|-----|---------------|
| [Architecture](docs/architecture.md) | Dependency rules, package boundaries |
| [Getting Started](docs/getting-started.md) | Full environment setup walkthrough |
| [Creating an App](docs/creating-an-app.md) | Step-by-step guide for a new product |
| [State Management](docs/state-management.md) | When to use widget state vs Riverpod |
| [Authentication](docs/authentication.md) | AuthRepository pattern |
| [Networking](docs/networking.md) | DioClient, product API services |
| [Analytics](docs/analytics.md) | Shared mechanism, product-owned events |
| [AdMob](docs/ads.md) | Opt-in package and app setup for ads |
| [Flavors](docs/flavors.md) | App vs flavor, environment setup |

---

## Flutter Version

Pinned to **Flutter 3.35.6** (Dart 3.9.2) via FVM. See `.fvmrc`.

### Profile version and release build number

Use `make run APP=sneha` or a workspace build target such as `make build-aab APP=deeksha`. The profile shows the app's marketing version, build number, and Git revision. The build target embeds the same version and number in the native package. Direct Flutter or IDE launches without the workspace defines show “Local build”.

By default the build number is the app's pubspec build-number baseline plus the number of commits reachable from HEAD. Release from a single mainline with full Git history. Before enabling Play uploads, compare with the highest code already uploaded for each app and set a sufficient baseline. To rebuild the same commit for a new upload, or use a per-app CI counter, pass a higher `BUILD_NUMBER`. The marketing version can stay unchanged across feature commits.
