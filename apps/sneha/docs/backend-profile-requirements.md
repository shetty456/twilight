# Confirmed integration update

The default frontend repository now calls the authenticated Origin API. Profile GET/POST/PATCH use `sneha/profile/`; public GET uses `sneha/profiles/{user_id}/`. Only read 404 responses are treated as an absent profile. Deletion posts `{"confirm":"DELETE"}` to `me/delete-account/` after explicit confirmation, then clears the session. Run `make migrate` in the backend checkout before local use. Terms and Privacy URLs remain pending. The mock remains available for tests but is no longer the app default.

The proposal below records the original handoff; the confirmed routes above supersede its deletion route and mock-default statements.

# Sneha profile backend handoff (proposed, unconfirmed)

The frontend currently uses `MockSnehaProfileRepository`, scoped to the authenticated account in browser/device preferences. No profile HTTP request is made. Sri uses `GET me/` for account identity, and Deeksha reads profile hints from auth tokens; neither supplies a Sneha profile API. Please confirm the routes and schemas below before a real repository is enabled. All paths are relative to the existing API root `/api/v1/`. The backend team says Sneha routes live under `/sneha`; the exact suffixes below are proposals.

## Models and completion

**Private profile**: `user_id` (stable string UUID or stringified ID), `display_name` (nickname), `avatar_id` (a selected Unicode emoji, with legacy `avatar_1` to `avatar_6` accepted during migration), `date_of_birth` (`YYYY-MM-DD`), `bio`, `is_complete`, `created_at`, `updated_at` (ISO 8601 UTC). Return this only to the authenticated owner. Never return phone, email, tokens, or date of birth in a public profile response.

**Public profile**: `user_id`, `display_name`, `avatar_id`, `bio`. A public read must not expose `date_of_birth`, phone, or other auth data.

`is_complete` should be a server-calculated boolean. A profile is complete when the required fields exist and pass validation, including the age requirement. The client gates authenticated navigation on this value; a missing profile (404) means creation is required. Please confirm whether an auth response will also carry a completion hint; the profile read remains authoritative.

## Proposed contracts

| Capability | Proposed route and request | Success response | Auth / ownership | Validation and errors |
| --- | --- | --- | --- | --- |
| Mine | `GET /sneha/profile/` | `200` private profile; `404` when absent | Bearer JWT; owner only | `401` invalid token, `403` denied, `5xx` failure |
| Create | `POST /sneha/profile/` with `display_name`, `avatar_id`, `date_of_birth`, `bio` | `201` private profile | Bearer JWT; user ID from token, never client body | `400` invalid fields/under 18, `409` already exists, `401`, `429`, `5xx` |
| Update | `PATCH /sneha/profile/` with changed `display_name`, `avatar_id`, `bio` | `200` private profile | Bearer JWT; owner only | `400` invalid fields, `404` absent, `401`, `403`, `5xx`; DOB not editable |
| Public read | `GET /sneha/profiles/{user_id}/` | `200` public profile | Confirm whether JWT is required; no private fields | `404` unknown/hidden, `401` if protected, `5xx` |
| Delete account | **Route to confirm**, e.g. `DELETE /sneha/account/` | `204` and revoked sessions | Reauthenticated owner; confirm step-up policy | `401`, `403`, `409` if blocked, `5xx`; cascade/revoke required |

These route names and status codes are proposals for backend review, not current API facts. The frontend does not call them yet. For account deletion, confirm whether the existing shared Origin account service owns deletion rather than a Sneha route. Deletion must cover the profile and future associated data, revoke active/refresh tokens, and define retention obligations.

## Example requests and mock fixtures

Create request:
```json
{"display_name":"Sky","avatar_id":"😊","date_of_birth":"2000-05-14","bio":"Tea and long walks"}
```

Private profile response / local mock fixture:
```json
{"user_id":"user-123","display_name":"Sky","avatar_id":"😊","date_of_birth":"2000-05-14","bio":"Tea and long walks","is_complete":true,"created_at":"2026-12-12T10:00:00Z","updated_at":"2026-12-12T10:00:00Z"}
```

Update request:
```json
{"display_name":"Sky Bird","avatar_id":"🥰","bio":"Coffee and music"}
```

Public profile response / mock fixture:
```json
{"user_id":"user-123","display_name":"Sky Bird","avatar_id":"🥰","bio":"Coffee and music"}
```

Missing profile fixture: `404` with `{"code":"profile_not_found","detail":"Profile not found."}`. Invalid age fixture: `400` with `{"code":"underage","detail":"You must be at least 18 years old."}`. Ownership fixture: `403` with `{"code":"forbidden","detail":"Not allowed."}`. Confirm actual error envelope and stable codes; the frontend currently uses generic errors for unavailable profile writes.

## Validation and configuration to confirm

- Nickname: required, trimmed, maximum 60 characters; uniqueness and moderation rules to confirm. This is a pseudonym, not a legal name.
- Date of birth: required on create; at least 18 years old as of server date; never editable or public. Confirm minimum accepted date and timezone rule.
- Bio: optional, maximum 150 characters; trim and sanitize for display.
- Avatar: one of a Unicode emoji from the face expressions in the `emoji_picker_flutter` catalog. The client provides a random starter emoji and offers a card grid of face expressions. Legacy `avatar_1` through `avatar_6` are displayed for existing local mock profiles. Confirm whether the backend accepts emoji strings or requires a separate stable avatar ID/catalog.
- Timestamps: UTC ISO 8601; backend generated. User ID: backend generated/read from authenticated principal.
- CORS: allow the local Sneha web origin for `/sneha` and existing auth routes. Existing build configuration supplies `API_BASE_URL` and `APP_ENV`; no new frontend secret is required.

Until the backend contract is ready, the mock is local to one browser/device and is not synchronized across devices. It does not enforce server-side ownership or age eligibility; those remain required backend responsibilities.
