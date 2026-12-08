# Sri MVP backend requirements

Audited against the local Origin Django backend and `apps/sri` Flutter client on 2026-12-08. All paths below are relative to `/api/v1/`. Authenticated calls use the shared JWT client. Sri policy belongs in `products.sri`; identity, profile and token management belong in reusable core services.

## Current integrations

| Capability | Reusable API and response | State |
| --- | --- | --- |
| Phone sign-in | `POST auth/otp/phone/request/` with `{"phone":"+919876543210"}` returns `{"detail":"OTP sent."}` and optional development-only `dev_otp`; `POST auth/otp/phone/verify/` with `{"phone":"...","otp":"1234"}` returns `{"access":"...","refresh":"..."}`. `POST auth/jwt/refresh/` renews access. | Integrated; tokens stored securely. |
| Google sign-in | `POST auth/google/token/` accepts `{"id_token":"..."}`. | Backend route exists; Flutter Google sign-in and a stable account response contract are not integrated. Do not switch login until the identity flow is verified end to end. |
| Sessions | `POST sri/sessions/` with `{}` creates or returns the running session. `GET sri/sessions/current/` returns `204` with no body when empty or `200` session JSON when started/expired. `POST sri/sessions/{id}/complete/` with `{"active_seconds":123}` and `POST sri/sessions/{id}/abandon/` with `{}` return session JSON. Session JSON has `id`, `status`, `planned_seconds`, `active_seconds`, `started_at`, `ended_at`, `expires_at`, `max_session_seconds`, `credits_earned`. | Integrated, including app resume/restart recovery and expiry. `409` may return an expired session or a conflict detail; the client retries current-session recovery. |
| Baseline and adaptive duration | `GET sri/summary/` returns `completed_sessions`, `total_seconds`, `active_days_utc`, `today_seconds`, `practice_score:{value,target}`, `recommended_seconds`, `current_streak_days`. | Integrated. First session has null recommendation and cap. After completion, recommendation is the median of up to three recent completed sittings; the backend enforces its configured cap and completion grace. Recommendation is advisory. |
| Welcome credits and policy | `GET sri/rewards/summary/` returns `balance`, `total_earned`, `total_deducted`, `total_spent`, `welcome_credits:{amount,status}`, and `credit_policy:{credits_per_full_minute,max_creditable_seconds,missed_day_debit,deduction_starts_after,minimum_balance,day_boundary}`. | Integrated. The backend creates the welcome entry exactly once, before the first sitting, when rewards are reconciled. Frontend only displays server values. |
| Credit history | `GET sri/rewards/ledger/?kind=all|earned|deducted|spent&page=1` returns DRF pagination `{count,next,previous,results}`. Each result has `id`, signed `amount`, `reason`, `session`, `activity_date`, `created_at`. | Integrated. Server owns earnings, deductions, spent classification and totals. No spending action exists in MVP. |
| Weekly activity | `GET sri/activity-week/` returns seven UTC days of `{date,total_seconds,completed_sessions}`. | Integrated for dashboard rings and weekly card. |
| Progress and history | `GET sri/progress/?period=week|month|year|all` returns `period`, `timezone`, `start`, `end_exclusive`, `total_seconds`, `completed_sessions`, `practice_days`, `practice_score:{value,target,scope}`, `current_streak_days`, and `buckets:[{start,total_seconds,completed_sessions}]`. `GET sri/sessions/?status=completed&start=<ISO-8601>&end_exclusive=<ISO-8601>&page=1` returns paginated sessions. | Integrated. Progress totals and buckets are authoritative; the client uses server period boundaries for matching history. |

The backend currently counts UTC days. Its practice score is a separate period consistency percentage and is never a credit balance. Credit awards and missed-day debits are idempotent ledger entries. Sri policy values should continue to come from Django configuration or a future policy store; Flutter must not encode their amounts or calculate balances.

## Missing capabilities and proposed contracts

### Shared authenticated account profile — blocker for real profile name/avatar

Core owns the user and verified identities, but Sri has no authenticated profile read endpoint. The app can currently show only the phone saved with the OTP token and a Sri feather placeholder avatar. This cannot verify a registered phone after Google login or display the Google account name/avatar.

Propose `GET me/` (core, authenticated), returning:

```json
{
  "id": "opaque-user-id",
  "name": "Asha",
  "avatar_url": "https://example.com/avatar.jpg",
  "identities": {
    "verified_phone": "+919876543210",
    "verified_email": "asha@example.com"
  }
}
```

Fields may be `null` when absent. Return only the authenticated user's data and never expose the Google subject or provider tokens. If remote avatars are not permitted, return `avatar_url: null` and retain the feather placeholder. Keep profile editing out of MVP. Confirm the exact Google token-login response and identity linking behavior before replacing phone OTP.

### Reminders and synced preferences — blocker for working reminder controls

Appearance and meditation sound are saved locally with shared preferences. The recommendation chime is also local. English is the only shipped language. The UI labels reminders and more languages as unavailable; no reminder is scheduled and no unsupported locale is offered. Cross-device preferences need a server contract only if product wants sync. Actual reminders also need a notification delivery or device scheduling implementation and an explicit timezone/permission flow.

Propose authenticated `GET sri/preferences/` and `PATCH sri/preferences/` with the same optional fields:

```json
{
  "reminders": {"enabled": true, "local_time": "07:30", "timezone": "Asia/Kolkata"},
  "meditation_sound_enabled": true,
  "recommendation_chime_enabled": true,
  "language": "en"
}
```

Validate IANA timezone, `HH:mm` local time and supported BCP-47 language tags. `PATCH` should merge supplied fields and return the complete saved object; `GET` should return defaults for a new user. Backend should define whether reminders are sent by server push or scheduled on device and how duplicate delivery is avoided. Do not enable the switch until delivery and permission handling work. Appearance may remain device local because it follows device settings.

### Account privacy controls — blocker for self-service data actions

Privacy Policy and Help currently open build-time URLs/email when configured. No account export or deletion route exists. For MVP privacy controls, prefer shared core endpoints rather than a Sri-specific user implementation:

```http
POST account/export/          # {} -> {"request_id":"...","status":"pending"}
GET  account/export/{id}/      # {"status":"pending|ready|failed","download_url":null|"https://..."}
DELETE account/               # confirmation contract to be agreed; 202 or 204
```

Define authentication re-check, retention/deletion timing, export expiry, and how deletion treats meditation sessions and ledger records before the frontend exposes these actions. Publish the privacy and support destinations and pass them as `SRI_PRIVACY_URL`, `SRI_TERMS_URL`, and `SRI_SUPPORT_EMAIL` build values; otherwise current links report unavailable.

## Integration and release blockers

1. **Profile identity:** no `GET me/`; name and verified phone/avatar cannot be trusted from the current phone token or inferred from Google credentials.
2. **Reminders:** no scheduling/delivery contract, permission handling or reminder state endpoint. The control remains unavailable.
3. **Languages:** no localized content or supported-locale contract beyond English. Preference selection remains unavailable.
4. **Account privacy actions:** no export/delete contract; only a configured privacy notice link can be shown.
5. **Google migration:** core has a token route, but Sri still uses phone OTP. Verify Google mobile/web client configuration, response schema and account linking before enabling Google sign-in.
6. **Offline completion:** sessions require an authenticated network request. A pending completion cannot be represented as saved offline; the app keeps/rechecks the running session instead. If offline completion is required, define a client-generated idempotency key, accepted event time, reconciliation and conflict response before building a queue.

No community, marketplace, goal setting or credit spending UI is required for this MVP.
