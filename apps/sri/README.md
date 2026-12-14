# Sri MVP

Sri is the meditation activity tracker in the Twilight workspace. It uses Origin's phone OTP and Sri session endpoints. The first completed sitting establishes an adaptive recommendation. Progress, practice score and credits come from Origin; offline session completion is not available.

## Run locally in Chrome

1. Start Origin's Docker services and run `make migrate` in `origin/`.
2. Set `OTP_ECHO_FOR_TESTING=True` in Origin's ignored local `.env`, then recreate its web container with `docker compose up -d --force-recreate web`. This returns the OTP in the request response for local testing only.
3. From `twilight/`, run `fvm flutter pub get`.
4. From `twilight/apps/sri/`, run:

```bash
fvm flutter run -d chrome --web-port 8080 \
  --dart-define=APP_ENV=development \
  --dart-define=API_BASE_URL=http://localhost:8000/api/v1/
```

Open `http://localhost:8080/`. Enter a phone number with its country code; the local test code appears on the sign-in screen. The browser and API run on localhost, so the existing development CORS setting applies.

## Run on a physical device

Connect the phone and computer to the same network, and start Origin so it listens on the computer's LAN interface. From `twilight/apps/sri/`, run:

```bash
fvm flutter devices
fvm flutter run -d <device-id> \
  --dart-define=APP_ENV=development \
  --dart-define=API_BASE_URL=http://<computer-lan-ip>:8000/api/v1/
```

Replace the placeholders with the device ID and computer's LAN IP. `localhost` on a phone refers to the phone itself. Android debug builds permit local HTTP and include internet access. Android release builds include internet access but require HTTPS for the API. Use an HTTPS backend or tunnel for iOS; iOS may also ask for local network access when connecting to a LAN host. Internet access itself has no runtime permission prompt.

## Current contract

- `POST auth/otp/phone/request/` and `POST auth/otp/phone/verify/` establish a JWT session. Twilight's shared Dio client refreshes tokens.
- `POST sri/sessions/` starts a session without a chosen duration. The first sitting has no cap; later sittings return a recommendation and `max_session_seconds`. `POST sri/sessions/{id}/complete/` records elapsed seconds; `POST sri/sessions/{id}/abandon/` ends without counting it.
- `GET sri/sessions/current/` restores a running or expired session after a reload. `GET sri/sessions/` provides paginated history; `GET sri/summary/` provides activity, practice score, streak and an advisory `recommended_seconds` after the first completion.
- `GET sri/activity-week/` drives the dashboard's seven-day activity. `GET sri/progress/?period=...` drives the Progress chart and totals; `GET sri/rewards/summary/` and `GET sri/rewards/ledger/` drive credit balance, policy and history.
- `GET me/` supplies the verified profile name and contact information. `GET` and `PATCH sri/preferences/` sync meditation sound and chime settings. Appearance stays on this device. Reminders cannot be enabled until delivery is implemented; English is the only supported language.

Starting and completing a session needs a network connection. The on-screen timer uses server session timestamps and continues across lifecycle changes. Capped sessions have a backend-configured grace period to confirm completion; the server then marks them expired. Offline session completion is not available yet.
