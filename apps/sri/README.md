# Sri MVP

Sri is the meditation activity tracker in the Twilight workspace. This first increment uses Origin's phone OTP and Sri session endpoints. It does not show goals, rewards, recommendations, or offline results because those backend contracts do not exist yet.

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
- `POST sri/sessions/` starts a session; `POST sri/sessions/{id}/complete/` records elapsed seconds; `POST sri/sessions/{id}/abandon/` ends without counting it.
- `GET sri/sessions/` lists the first page of history; `GET sri/summary/` gives completed sessions, total seconds, and active days measured in UTC.

The timer needs a network connection and currently does not recover an active session after a browser reload. The history view shows the first 20 entries. These are explicit next increments, not simulated offline support.
