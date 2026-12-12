# Sneha Module 03 — People and discovery backend handoff

## Status

The frontend has People / Chats / Profile tabs, paginated name search, public profile viewing, and unavailable message/call entry points. `PeopleRepository` is the boundary between UI and data. The default `MockPeopleRepository` supplies fictional sample profiles (no presence). `OriginPeopleRepository` is an injectable adapter for the proposed envelope below; its list path is required by its constructor and is not assumed or called by default. Its public-profile read delegates to the existing Module 02 repository.

Please confirm the **list/search route and envelope**, eligibility rules, and whether presence will be supported. Existing authentication and private-profile services are reused. No new auth endpoints are requested.

## A/B. List and search (proposal, not an existing route)

Proposed `GET /api/v1/sneha/people/?limit=20&cursor=<opaque>&search=Sky`.
Bearer JWT required. The authenticated principal comes from the token. No client user ID parameter should control visibility. Please confirm whether the name wire field is `nickname` or `display_name` (the app uses `PublicProfile.displayName`). The examples below propose `display_name`. `search` is optional, trimmed, case-insensitive nickname matching; confirm Unicode handling, prefix versus substring, and maximum length. The client debounces changes by 350 ms and cancels obsolete results logically.

Server must exclude the current user, incomplete or underage profiles, suspended accounts, and accounts hidden by applicable blocking/visibility rules. Confirm how bilateral blocks will work when available. These restrictions also apply to search and public reads. Do not add gender, location, matching, recommendation, follower or friendship behavior.

Use a deterministic ordering with a unique tie-breaker and an opaque cursor bound to the search/filter. Suggested page limit default 20, maximum 50. End-of-list returns `next_cursor: null`. No private/authentication fields may be returned.

Example request: `GET /api/v1/sneha/people/?search=Sky&limit=20` with a bearer token.

Example response (`200`):
```json
{"results":[{"user_id":"user-123","display_name":"Sky","avatar_id":"😊","bio":"Books and music"}],"next_cursor":"opaque-next-page"}
```
Empty or no search matches (`200`): `{"results":[],"next_cursor":null}`.

Suggested errors to confirm: `400 invalid_cursor/invalid_query`, `401 token_not_valid`, `403 discovery_ineligible`, `429 throttled` if limits are added, `5xx` unavailable. Proposed envelope: `{"code":"invalid_cursor","detail":"Refresh the list and try again."}`. The frontend treats failed subsequent pages separately, retaining visible rows and a retry action. Please specify cursor expiry and recovery rules.

## C. Public profile (already confirmed)

`GET /api/v1/sneha/profiles/<user_id>/` requires a bearer token. `200` returns only `user_id`, `display_name`, `avatar_id`, `bio`. `404` means absent; please confirm the same response for inaccessible/blocked users to avoid exposing hidden identities. `401` invalid authentication; `403` if the backend intentionally differentiates visibility failures.

Example: `GET /api/v1/sneha/profiles/user-123/` returns
```json
{"user_id":"user-123","display_name":"Sky","avatar_id":"😊","bio":"Books and music"}
```
The frontend reuses `PublicProfile`, a separate type from `PrivateProfile`; date of birth, phone, email and account tokens have no public model fields.

## D. Presence (proposal only; not currently implemented by backend)

Presence must be explicit and optional. Until confirmed, the frontend does not display online/offline labels or create subscriptions. Unknown presence is never interpreted as offline. Proposed extension to rows/public responses:
```json
{"presence":{"status":"online","observed_at":"2026-12-12T10:00:00Z","expires_at":"2026-12-12T10:01:30Z"}}
```
`presence: null` or absence means unknown. Confirm whether an explicit offline status is returned and whether any timestamps are public. Avoid exposing private activity details by default.

Required capabilities, routes/transports to confirm:

| Capability | Proposed request | Response / event | Authorization |
| --- | --- | --- | --- |
| Heartbeat | Authenticated POST, e.g. `sneha/presence/heartbeat/`, `{}` | `200` own server-calculated status and expiry | Own user from JWT; no arbitrary user ID |
| Snapshot | Authenticated GET with a bounded list of visible user IDs | `200 {"results":[{"user_id":"user-123","presence":{...}}]}` | Apply discovery/block visibility |
| Subscribe | Authenticated socket/SSE subscription, `{"type":"presence.subscribe","user_ids":["user-123"]}` | Acknowledgement, snapshot, then `presence.changed` | Validate JWT and every visible ID; limit subscriptions |
| Unsubscribe | `{"type":"presence.unsubscribe","user_ids":["user-123"]}` | Acknowledgement | Own subscription only |

Example event:
```json
{"type":"presence.changed","user_id":"user-123","sequence":42,"presence":{"status":"offline","observed_at":"2026-12-12T10:02:00Z","expires_at":"2026-12-12T10:03:30Z"}}
```
Suggested heartbeat interval 30 seconds, expiry 90 seconds, all server controlled. Confirm these values. Unexpected disconnect must expire the session automatically; logout is insufficient. Specify multiple-device aggregation, background handling, token refresh/re-authentication, reconnect snapshots, sequence ordering, and how blocks/removals terminate subscriptions. Client subscriptions should only cover visible people while the app is foregrounded, unsubscribe when hidden/backgrounded/disposed, and clear stale statuses at expiry. No subscription is started in the current implementation because no transport has been confirmed.

Presence errors to confirm: `400 invalid_ids`, `401 token_not_valid`, `403 forbidden`, `429 too_many_subscriptions`, `5xx` temporarily unavailable. Supply matching socket close/error codes and heartbeat acknowledgements. An expired/disconnected stream should become unknown until a fresh snapshot arrives.

## Fixtures and configuration

`fixtures/discovery.json` contains proposed list, search-empty, error, public and presence fixtures. Executable UI fixtures are in `MockPeopleRepository` and are clearly fictional `demo-person-*` users. These are not real registered users or real presence data. The shared `API_BASE_URL` and `APP_ENV` configuration is reused; local CORS remains `http://localhost:3000`. Confirm any socket URL/origin and authentication mechanism; no socket secrets or service keys belong in the frontend.

To integrate the list backend, confirm the route/schema above and replace the provider with `OriginPeopleRepository(ref.watch(dioClientProvider), listPath: '<confirmed relative route>')`. The repository interface is unchanged. The current adapter intentionally ignores presence until its freshness/lifecycle contract is confirmed.
