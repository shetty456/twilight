# Sri MVP

Sri is the meditation activity tracker in the Twilight workspace. It uses Origin's phone OTP and Sri session endpoints. The first completed sitting establishes an adaptive recommendation. Rewards, practice score, and offline results are not available yet.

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

## Current contract

- `POST auth/otp/phone/request/` and `POST auth/otp/phone/verify/` establish a JWT session. Twilight's shared Dio client refreshes tokens.
- `POST sri/sessions/` starts a session without a chosen duration. The first sitting has no cap; later sittings return a recommendation and `max_session_seconds`. `POST sri/sessions/{id}/complete/` records elapsed seconds; `POST sri/sessions/{id}/abandon/` ends without counting it.
- `GET sri/sessions/current/` restores a running or expired session after a reload. `GET sri/sessions/` lists the first page of history; `GET sri/summary/` gives completed sessions, total seconds, today's seconds, active UTC days, and an advisory `recommended_seconds` after the first completion.
- `GET sri/activity-week/` gives completed session counts and seconds for each of the last seven UTC days. Progress uses this response for its chart.

The timer needs a network connection. Capped sessions have five minutes after the cap to confirm completion; the server then marks them expired. The history view shows the first 20 entries. Offline session recording is not available yet.
