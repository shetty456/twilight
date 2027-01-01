# Deeksha

Deeksha is the display name for the pregnancy-focused story app. The name shown
inside Flutter is configurable with `DEEKSHA_APP_NAME`. The Android package name
and iOS bundle ID are `com.twilight.deeksha`.

## Run the app

The app uses the shared testing backend at
`https://origin.triveniapp.com/api/v1/` by default.
The backend must be reachable from the device.

```sh
fvm flutter run -d <device-id>
```

To use another backend, pass `--dart-define=API_BASE_URL=https://<host>/api/v1/`.
For a local Android emulator, use `http://10.0.2.2:8000/api/v1/`; for a
physical phone, use your computer's LAN IP and run Origin bound to
`0.0.0.0:8000`. Pass `APP_ENV=production` for production builds; those builds
require an HTTPS API URL.

Google sign-in is the default logged-out screen. The app obtains a Google ID
token and exchanges it for an Origin JWT session. The default Google web/server
client ID is configured in `lib/config/product_config.dart`; when using a
different backend, pass its client ID with
`--dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>`. Android OAuth setup
also needs an OAuth client for `com.twilight.deeksha` and the signing
certificate SHA-1 for the build being tested. See
[Google sign-in integration](docs/google-sign-in.md) for the full Android, iOS,
and backend setup.

Phone and OTP sign-in appear only in debug builds with
`APP_ENV=development`, including `make run APP=deeksha` and
`make build-apk-debug APP=deeksha`. Release APK and AAB builds show only
Google sign-in.

## Backend contract

- `POST auth/google/token/` with `{"id_token":"<Google ID token>"}` returns
  `{"access":"<JWT>","refresh":"<JWT>"}`. Origin verifies the Google token
  against its configured web/server client ID.
- `POST auth/jwt/refresh/` refreshes the Origin access token.
- `GET stories/series/`
- Series include a `thumbnail` storage key and may include a signed HTTP(S)
  `thumbnail_url`. They may also set `is_featured` to choose the Home spotlight.
  Without that flag, Home favors a story with artwork and a description, and
  avoids recently played stories when possible. The spotlight is omitted from
  the "More stories" row. A gradient appears when artwork is unavailable.
- `GET stories/series/{series_id}/episodes/`
- `GET stories/episodes/{episode_id}/media/` returns
  `{"episode_id":"...","audio_url":"https://...","expires_in":3600}`;
  `audio_url` and `expires_in` are `null` when audio is not ready.
  Deeksha requests a fresh media URL each time playback starts, including
  after a pause, because these URLs expire.
- `POST stories/playback-progress/` with `episode_id` and `progress_seconds`

Home shows the latest recent listen first. Saved stories and recent listening
history are also in Profile and kept on the device. Opening a recent episode
resumes from its local position. Sign-out clears this local library because
the backend does not yet expose account-scoped saved stories or a progress-read
endpoint.

Story requests use the Origin JWT obtained from Google sign-in. The app stores
the Origin token pair and Google profile details in platform secure storage.
The phone and OTP fallback uses `auth/otp/phone/request/` and
`auth/otp/phone/verify/` to obtain the same kind of Origin session.

Episodes without an `audio_key` open as reading episodes. Audio playback
requires an `audio_key` and a reachable media URL from Origin.

## Android release signing

Google Play needs a release AAB signed with a private upload key. Put the
keystore at `android/upload-keystore.jks`, copy
`android/key.properties.example` to `android/key.properties`, and replace the
placeholder passwords with the keystore's values. Both private files are
ignored by Git. Back up the keystore and passwords securely; future updates
must use the same upload key unless it is reset in Play Console.

From the repository root, run `make build-aab APP=deeksha` after configuring
the key. The bundle is written to
`apps/deeksha/build/app/outputs/bundle/release/app-release.aab`. Google Play
re-signs installs with its app signing certificate, so register that
certificate's SHA-1 for `com.twilight.deeksha` in the Android Google OAuth
client before testing Google sign-in through Play.

## Codemagic Android releases

Connect the repository in Codemagic and manually run
**Deeksha Android build only** on the branch containing this configuration.
It tests Deeksha and runs `make build-aab APP=deeksha` to produce a signed
artifact for inspection. This workflow doesn't connect to Google Play.
If you need a specific artifact version code, set
`DEEKSHA_PREVIEW_BUILD_NUMBER` in the build environment group.
For the free tier, add the repository under a personal account with billing
disabled. The workflow uses the Mac mini M2 runner covered by that allowance.

Upload the existing Android upload keystore under the signing reference
`deeksha_upload_key`. Create the `deeksha_android_build` environment
group with these protected variables.

- `DEEKSHA_GOOGLE_SERVICES_JSON_BASE64` contains the base64-encoded Deeksha
  Android Firebase configuration.
- `DEEKSHA_MIXPANEL_PROJECT_TOKEN` contains the Deeksha Mixpanel project token.
  The workflow uses the EU endpoint.

The workflow uses the existing Origin production URL. Set
`DEEKSHA_API_BASE_URL` in the group to override it with another HTTPS URL.

After validating the build-only workflow, **Deeksha Android publish to
Internal testing** can be run manually from `main`. It reads the latest
version code from Play and uploads the next version to Internal testing.
It requires a separate `deeksha_android_internal` group with
`GOOGLE_PLAY_SERVICE_ACCOUNT_CREDENTIALS`, scoped to testing releases for
`com.twilight.deeksha`. Neither workflow has a push trigger.

## Google Play in-app review

In release builds, Deeksha requests the card the next time the listener
returns to Home after hearing audio in the current app session. Playback can
continue while the card is shown. The shared `app_review` package keeps a
90-day cooldown after a completed request. Debug builds ask
at startup and bypass the app cooldown. Google Play controls whether the card
appears and does not report whether a rating was submitted.

Debug builds show a message if the API is unavailable or fails. Release builds
report those outcomes as `review_request_failed` in Mixpanel. Listeners can also
open the store listing from **Profile → Rate Deeksha on Google Play**.
The `review_request_finished` event means the Play API returned without an
error. It cannot confirm a displayed card or a submitted review.

The shared service tests exercise the request without opening Play. To see
the real card, install the AAB from the Google Play internal testing track
using an enrolled tester account selected in Play Store. After that first
Play install, Google also supports testing later locally deployed builds on
that device. Internal testers cannot leave public reviews on test versions.
See [Google Play's test instructions](https://developer.android.com/guide/playcore/in-app-review/test).

## Mixpanel on Android

1. Create a Deeksha project in Mixpanel and copy its **Project Token** from
   **Settings → Project Settings**. Save it in `apps/deeksha/.env`, which Git
   ignores. Keep only public build configuration in this file because Flutter
   can embed its values in the app. Deeksha's Mixpanel project is hosted in
   the EU, so use these settings.

   ```dotenv
   DEEKSHA_MIXPANEL_PROJECT_TOKEN=YOUR_PROJECT_TOKEN
   DEEKSHA_MIXPANEL_SERVER_URL=https://api-eu.mixpanel.com
   ```

   If you use a separate test project, match its data residency. Use
   `https://api-in.mixpanel.com` for India or omit the server URL for the
   US SDK default.
2. Connect an Android device and run `make run APP=deeksha` from the repository
   root. The Makefile loads `apps/deeksha/.env` automatically. If you invoke
   Flutter directly from this directory, pass the file explicitly.

   ```sh
   fvm flutter run -d ANDROID_DEVICE_ID --dart-define-from-file=.env
   ```
3. Launch the app, sign in with Google, and play an episode. Look for
   `app_opened`, `login_completed`, `play_started`, and
   `listen_time_recorded` in Mixpanel after the SDK uploads them.
4. Run `make build-apk-debug APP=deeksha` for a debug APK or
   `make build-aab APP=deeksha` for a release bundle. Both load the same file.
   Use the production project's token for the release bundle if you tested
   with a separate Mixpanel project.

Mixpanel stays off in web builds and when the project token is omitted.

| Event | Trigger |
| --- | --- |
| `app_opened` | App process starts |
| `login_started`, `login_completed` | Google sign-in begins and succeeds, with `method=google` |
| `home_page_visited` | Listener shell opens on Home or the listener switches back to the Home tab |
| `series_detail_page_opened` | Series detail opens, with `series_id` |
| `episode_play_clicked` | Listener explicitly requests playback of an episode |
| `play_started` | Audio begins advancing, with `start_position_ms` and `start_reason` (`user` or `autoplay_next`) |
| `play_completed` | Playback reaches the end of an episode |
| `play_failed` | An episode fails to load or play, or autoplay cannot advance. Includes `stage`, `reason`, and `http_status` when available. |
| `listen_time_recorded` | New measured listening time, sent about every 30 seconds and when playback pauses, changes episode, completes, or stops |

Playback events include episode and series IDs. `play_started`,
`play_completed`, and `listen_time_recorded` also share a
`playback_session_id` for each episode play. A pause and resume keep the same
ID. Phone and OTP sign-in are development-only and emit no login events.

For total listen time, sum the `listen_time_ms` property on
`listen_time_recorded` and divide by 60,000 for minutes. Use Mixpanel's unique
users on the same event for unique listeners. Divide total minutes by unique
listeners only when reporting average minutes per listener. The app identifies
users with the stable Origin account ID when present in the session, without
sending account contact details. On Google sign-in and session restore, it
sets the Mixpanel user profile's sign-in method and display name when available.
Pauses, buffering, and seeked-over audio are excluded. A force-close can lose
the most recent unreported interval.
