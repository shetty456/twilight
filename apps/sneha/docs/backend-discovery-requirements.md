# Sneha People & Discovery backend contract

## Confirmed integration

All requests use the existing bearer JWT. The app defaults to real users from `GET /api/v1/sneha/people/`. No new auth service is needed. The backend's `nickname` maps to the existing frontend `displayName` model field.

Request example: `GET /api/v1/sneha/people/?search=Sky&limit=20&cursor=<opaque>`.

Response (`200`):
```json
{"results":[{"user_id":"user-123","nickname":"Sky","avatar_id":"😊","bio":"Books and music"}],"next_cursor":null}
```

Empty response (`200`): `{"results":[],"next_cursor":null}`. The UI displays “No people yet” and “New people will appear here as they join Sneha.” Search with no matches has its own empty message. Pull-to-refresh restarts without a cursor.

The backend must exclude self and ineligible accounts and enforce visibility on search and listing. Confirmed eligibility includes active users with completed adult profiles. Blocking is not currently implemented. Public reads reuse authenticated `GET /api/v1/sneha/profiles/<user_id>/`, returning only user ID, nickname, avatar and bio; absent/ineligible users return 404.

Pagination: limit 1–50 (client requests 20), opaque cursor, `next_cursor: null` at the end. Confirmed cursors expire after 15 minutes and are tied to caller and search. Search is trimmed, Unicode-normalized case-insensitive substring matching, max 40 normalized characters.

Errors: `400 invalid_query`, `400 invalid_cursor` (restart without cursor), `401` invalid/expired JWT (shared refresh handling), `403 discovery_ineligible`, and server/network errors. Example: `{"code":"invalid_cursor","detail":"Refresh the list and try again."}`. The UI retains existing rows when loading another page fails, offers retry, and supports refreshing to recover an expired cursor. No backend rate throttle is currently configured.

## Outstanding dependency: presence

No presence infrastructure exists in the confirmed backend. Online/offline labels stay hidden. If presence is added, return an optional explicit status with freshness/expiry semantics. Confirm the wire field and stale-status behavior before integration; do not infer offline from missing data. No fake online status, heartbeat or socket implementation is included.

## Development fixtures

Exactly three fictional sample users are available only when explicitly enabled with `--dart-define=SNEHA_DISCOVERY_MOCK=true`, `APP_ENV=development`, and a non-release build. Production and release builds always use the real repository. Tests may explicitly override the repository and can supply `MockPeopleRepository(fixtures: [])` for an empty list.

Example local preview command (from `apps/sneha`):
```sh
fvm flutter run -d chrome --web-port=3000 --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://localhost:8000/api/v1/ --dart-define=SNEHA_DISCOVERY_MOCK=true
```

Normal `make run-sneha-web` uses real registered users. Message and audio-call interfaces remain unavailable until their modules are implemented. No additional backend route is needed for this minimal discovery scope.
