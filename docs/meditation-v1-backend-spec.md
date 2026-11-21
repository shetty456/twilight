# Meditation V1 backend engineering specification

**Status:** Engineering kickoff draft. Read the [shared product contract](meditation-v1-product-contract.md) first. Proposed thresholds and economy amounts are configurable and require founder approval before beta. This is a specification, not authorization to begin implementation.

## 1. Responsibility and existing platform

Build a product module at `Origin/backend/products/meditation/` and mount it under `/api/v1/meditations/`. Keep product models, recommendation rules, session workflow, serializers, views, admin, and tests inside that module. Reuse Origin's `core.users.User`, `core.identity`, JWT auth, PostgreSQL, OpenAPI tooling, and observability. Follow Origin's `AGENTS.md` and architecture rules. Do not add Supabase, microservices, AI, or a content library to V1.

The mobile Google ID-token exchange expected by Deeksha (`POST /api/v1/auth/google/token/`) is absent from the Origin checkout inspected for this spec. Identity and frontend engineers must confirm or implement one mobile-compatible Google sign-in route before account-backed session sync. The meditation API uses the resulting Origin JWT. FTUX may run locally without a backend account; the first session is uploaded after sign-in.

Origin already has signed object-storage URLs, but V1 music is proposed as one bundled app asset. The backend does not need a meditation media catalogue or streaming endpoint. Its main job is trustworthy history, adaptation, rewards, and dashboard aggregates.

## 2. Domain model and ownership

| Model | Required fields / invariants |
| --- | --- |
| `MeditationProfile` | One-to-one `user`; `original_baseline_seconds` nullable then set once; `baseline_session_id`; `current_capacity_seconds` nullable; `current_suggestion_seconds` nullable; `recommendation_version`; `time_zone` IANA name; optional reminder preference; `first_practice_at`; timestamps. Never put these product fields on shared `User`. |
| `PracticeSession` | UUID ID; unique `(user, client_session_id)`; `practice_type` (`breath_awareness` in V1); `source` (`ftux`, `regular`); `started_at`, `ended_at` UTC; `active_seconds`; `completion_reason`; `time_zone_at_end`; server-derived `practice_date`; `outcome` (`qualifying`, `short_attempt`, `interrupted`); `suggestion_id` nullable; `comfort` nullable; `synced_at`; `validation_flags` private. Immutable timing after acceptance; correction is a separate audited operation. |
| `Recommendation` | UUID ID; user; `duration_seconds`; `capacity_seconds`; `rule_version`; `generated_at`; compact input summary (session IDs/day maxima, last suggestion and feedback). One active recommendation per user, with history retained for audit. No spiritual level or rank. |
| `Wallet` | One-to-one user; cached nonnegative coin balance; timestamps. The ledger, not this cache, is the audit source. |
| `CoinTransaction` | UUID ID; user; signed integer `amount`; `kind` (`initial_grant`, `daily_practice`, `inactivity_loss`, `reversal`, `admin_adjustment`); unique `event_key`; optional session/practice date; balance after; created time; rule version. Immutable. |
| `BadgeAward` | User, badge code, awarded time, source session/practice day; unique `(user, badge_code)`. Non-spendable, never removed by coin loss. Keep the V1 badge list small and configuration-backed. |

Use database constraints and indexes for unique client session IDs, recent sessions per user, qualifying sessions by practice date, transaction event keys, and current recommendation lookup. Store UTC timestamps. Derive `practice_date` from `ended_at` in the IANA time zone submitted for that session; never use the server host's local date. Preserve the captured zone for historical consistency if a user travels.

Do not create social, feed, cohort, marketplace, or generic inventory tables in V1. A future practice type can extend the `practice_type` enum without changing the core session contract.

## 3. Session lifecycle and sync

The Flutter client owns elapsed-time capture; the server cannot prove that a person meditated. Treat client duration as a claim with bounded validation, not as a secure attestation. The client creates a UUID at start, durably checkpoints active elapsed time, and submits one final record after the user saves or after interrupted-session recovery. The backend accepts the same client UUID only once per user and returns the original response on retry. A session belongs only to its authenticated owner.

**Proposed qualifying rule:** `completion_reason` is `user_stopped` or `recovered_save`, and `active_seconds >= 30`. A shorter attempt is stored as `short_attempt`, shown without negative language, and does not set baseline or earn a participation reward. A process-killed attempt is `interrupted` unless the user explicitly saves its recovered active time; a saved recovery may qualify. The first qualifying session, whether labelled FTUX or regular, sets `original_baseline_seconds` in the same transaction; later uploads never overwrite it. When offline sessions queue up, upload oldest first. If a second device has already set a baseline, keep that first server-accepted baseline and retain all later history.

Validate `started_at <= ended_at`, positive plausible duration, valid time zone and enum values, bounded future clock skew, and a maximum accepted wall-clock span (proposed 24 hours). Do not reject an otherwise useful offline session solely because the phone clock changed; flag it for review and avoid granting duplicate rewards. Record full actual duration, but cap each session's input to the recommendation model at a configurable 60 minutes so an outlier cannot cause a large suggestion. Never infer practice from app opens or music playback alone.

On successful session creation, one database transaction must save the session, set baseline if appropriate, grant at most one daily participation reward, award any earned badge, and calculate the next recommendation before the response. A retry must not repeat any side effect. Emit analytics after commit. A lightweight background job may repair/recompute aggregates later.

## 4. Recommendation rule, V1 proposal

Implement a deterministic, versioned pure function. The exact percentages and windows are **proposals for founder review**, not silent product commitments. All clamps and thresholds belong in product configuration; persist the rule version used for each suggestion.

1. For the first qualifying session, set the immutable original baseline to its actual active duration. The first later suggestion is that duration rounded to the nearest 15 seconds and clamped to 30 seconds–30 minutes.
2. For subsequent practice, take the longest qualifying continuous session on each of the five most recent practice days. Cap each input at 60 minutes, then use their median as the current capacity estimate. Multiple sessions increase daily total time but do not count as five separate capacity observations.
3. Keep the previous suggestion if evidence is mixed. Increase it by at most 10% after three practice days in which the user reached the suggestion without marking it “too long.” Decrease it by up to 20% after two of the last three suggested sessions ended below 70% of the suggestion, or sooner when the user explicitly marks a session “too long.” If the last practice was at least seven days ago, reduce the next suggestion by up to 20% without changing the original baseline.
4. Round to 15 seconds, clamp to 30 seconds–30 minutes, and never increase more than once per practice day. A short attempt and an interrupted attempt never increase the suggestion. Record the reason code (`initial`, `steady`, `comfortable_progress`, `repeated_early_end`, `too_long`, `return_after_break`) so product analytics can inspect behavior.

The suggestion is optional UI guidance. Reaching it does not end a session, change qualifying status, or increase the daily coin reward. Add fixture tests for a 45-second FTUX, repeated five-minute sessions, one interrupted early end, repeated two-minute early ends, multiple same-day sessions, and a return after inactivity.

## 5. Wallet, loss-aversion experiment, and badges

Use an immutable transaction ledger plus a cached wallet balance. Initial endowment and daily reward values are configuration values. For staging only, engineers may use illustrative values such as 20 initial coins and 5 per qualifying practice day; **production values require founder approval**. Grant the endowment once per account, after the first qualifying session is claimed. Grant participation once per user and practice date, independent of session length or suggestion completion. Enforce a unique event key such as `daily-practice:<user>:<practice_date>`. Multiple devices and duplicate uploads must not duplicate coins.

Implement the inactivity-loss rule as a separate, disabled V1 feature flag with configurable idle days, grace period, amount, floor, and recovery behavior. No real money or purchased value can be lost. When enabled for a controlled experiment, run one idempotent scheduled evaluation per user/date; log deductions in the ledger and make the rule visible to users. If an offline session later proves that the user practiced on a penalized date, issue an explicit compensating credit rather than rewriting the ledger. A loss must never depend on failure to reach a suggested duration. Do not ship deductions until copy, utility, grace, experiment assignment, and founder approval are finalized.

Badges are independent awards for practice milestones, not wallet entries. Use two or three simple V1 codes only after copy is approved. Do not build gifting, trading, spending, or randomized rewards in this module.

## 6. HTTP API contract

All routes use Origin JWT except the shared Google sign-in route. JSON timestamps are UTC ISO 8601. Lists use cursor pagination. All user data is scoped to `request.user`; never accept a user ID in a client write. Use stable machine-readable errors: `INVALID_SESSION`, `SESSION_CONFLICT`, `INVALID_TIME_ZONE`, `NOT_AUTHENTICATED`, `RATE_LIMITED`, and `NOT_FOUND`. API schemas and examples belong in Origin OpenAPI.

| Method and route | Contract |
| --- | --- |
| `GET /api/v1/meditations/me/` | Profile/baseline, current capacity, next suggestion, wallet summary, server time, FTUX claim status. Nulls before first qualifying sync. |
| `PUT /api/v1/meditations/me/` | Set preferred IANA time zone and optional notification preference. Do not accept client edits to baseline, capacity, coins, or badges. |
| `POST /api/v1/meditations/sessions/` | Idempotent session upload; response includes normalized session, qualifying flag, baseline if newly set, latest recommendation, wallet, newly awarded badges. |
| `GET /api/v1/meditations/sessions/?cursor=...` | Authenticated user's history, newest first, including short/interrupted attempts labelled neutrally. |
| `GET /api/v1/meditations/recommendation/` | Current optional suggestion, rule version, generated time, non-judgmental reason label. No suggestion before first qualifying session. |
| `GET /api/v1/meditations/dashboard/` | Query: `range=week` or `range=month`, plus `anchor=YYYY-MM-DD`. Return local-date daily totals and session counts, qualifying practice days, weekly/monthly consistency, original baseline, current capacity, latest suggestion, coins, and badges. Aggregate from accepted server records. |
| `GET /api/v1/meditations/wallet/` | Balance and recent transactions, paginated when needed. No client debit/credit endpoint. |
| `GET /api/v1/meditations/badges/` | Earned badge codes and award dates only. |

Example session upload and response (values illustrate the proposed rule):

```json
{
  "client_session_id": "5c72d3f4-2aa5-4da0-9d88-87e75f36ac2d",
  "practice_type": "breath_awareness",
  "source": "ftux",
  "started_at": "2026-11-21T04:30:00Z",
  "ended_at": "2026-11-21T04:34:00Z",
  "active_seconds": 240,
  "time_zone": "Asia/Kolkata",
  "completion_reason": "user_stopped",
  "suggestion_id": null,
  "comfort": null
}
```

```json
{
  "session": {"id": "server-uuid", "client_session_id": "5c72d3f4-2aa5-4da0-9d88-87e75f36ac2d", "practice_date": "2026-11-21", "active_seconds": 240, "outcome": "qualifying"},
  "original_baseline_seconds": 240,
  "recommendation": {"id": "server-uuid", "duration_seconds": 240, "rule_version": "v1", "reason": "initial"},
  "wallet": {"balance": 25, "new_transactions": ["initial_grant", "daily_practice"]},
  "new_badges": []
}
```

For a duplicate client session ID with identical payload, return the original result without another grant. For the same ID with materially different timing, return `409 SESSION_CONFLICT`. For invalid input return `400`; unauthenticated `401`; resource not owned `404`; rate limit `429`. Frontend and backend should freeze the JSON field names together before implementation.

The read models should use these shapes (the numbers are illustrative):

```json
{
  "profile": {"time_zone": "Asia/Kolkata", "first_practice_at": "2026-11-21T04:34:00Z"},
  "original_baseline_seconds": 240,
  "current_capacity_seconds": 240,
  "recommendation": {"id": "server-uuid", "duration_seconds": 240, "rule_version": "v1", "reason": "initial", "generated_at": "2026-11-21T04:34:01Z"},
  "wallet": {"balance": 25},
  "ftux_claimed": true,
  "server_time": "2026-11-21T04:35:00Z"
}
```

```json
{
  "range": "week",
  "anchor": "2026-11-21",
  "time_zone": "Asia/Kolkata",
  "days": [{"date": "2026-11-21", "total_active_seconds": 240, "qualifying_session_count": 1, "has_practice": true}],
  "summary": {"total_active_seconds": 240, "session_count": 1, "practice_day_count": 1},
  "original_baseline_seconds": 240,
  "current_capacity_seconds": 240,
  "recommendation_seconds": 240,
  "coin_balance": 25,
  "badge_codes": []
}
```

Every date in the requested week/month must appear in `days`, including dates with zero activity, ordered oldest to newest. For an account without a qualifying session, baseline/capacity/recommendation fields are `null`, wallet balance is zero, and the dashboard still returns zero-filled dates. Errors use `{"code":"SESSION_CONFLICT","message":"This attempt was already saved with different timing.","details":{}}`; do not return only a human string.

## 7. Analytics, privacy, and operations

Server-authoritative events: `session_accepted`, `qualifying_practice_day`, `baseline_set`, `recommendation_generated`, `coin_transaction_posted`, `badge_awarded`, and `sync_rejected`. Attach anonymous internal user ID, event ID, timestamp, rule version, practice date, and numeric values needed for analysis. Do not put journal text, Google tokens, or raw identifiers in analytics. Proposed north-star computation and retention cohorts must exclude app opens without practice.

The server stores private meditation history. No public practice APIs exist in V1. Enforce authentication and per-user access on every route; limit staff access to support needs and audit administrative corrections. Provide data export and account-deletion behavior before release. Define session/analytics retention, backup, and deletion periods with the founder. Keep reward corrections append-only. Add monitoring for session sync failures, duplicate submissions, grant anomalies, recommendation errors, and job failures.

## 8. Delivery milestones and acceptance

1. **Identity and session record:** Confirm mobile Google sign-in, create product module and schema, implement session upload/history, offline idempotency and FTUX baseline.
2. **Recommendations and dashboard:** Implement pure rule function, versioned recommendation record, aggregates, API schemas and fixtures.
3. **Rewards:** Ledger, once-per-day participation, badges, disabled inactivity rule, reconciliation for late offline sync.
4. **Release readiness:** Access control, export/deletion flow, analytics, observability, load/race tests and staging environment for Flutter integration.

Backend tests must prove: first 45-second session qualifies; subthreshold attempts do not set baseline; duplicate uploads never duplicate rewards; the earliest accepted qualifying session fixes baseline; three sessions on one date earn one daily reward but sum to daily total; a short but qualifying session still preserves participation; suggestion can decrease or stay constant; UTC/local-date boundary is correct; two simultaneous devices cannot grant twice; offline backfill is reconciled; another user's history is inaccessible; a ledger replay preserves balance. Run Origin's architecture check before submission.

## 9. Decisions the engineers should escalate

The engineering foundation can start with configuration and flags. Product approval is required for qualification threshold, recommendation tuning, the music asset, initial/daily coin amounts, the value and display of coins, inactivity-loss enablement and copy, comfort question, launch geography/age, notification policy, data retention, and deletion behavior. Do not silently activate the loss rule or publish the app while these remain unresolved.

## 10. Integration edge cases to agree with frontend

- **Late offline sessions:** Accept an older session after newer ones without changing an already fixed original baseline. Recompute current capacity and the next suggestion from the complete accepted history. Issue a missing daily participation reward at most once for its practice date. If inactivity loss is enabled later, use a compensating ledger entry for a previously penalized date.
- **Concurrent devices:** Two devices may upload sessions for the same local date. Both valid sessions belong in history and daily total time; only one daily reward and one practice-day count are allowed. The database constraint, not a client check, enforces this.
- **Clock anomalies:** An offline phone may have a changed wall clock. Preserve the attempt with a validation flag when reasonable, avoid automatic duplicate rewards, and provide a support path. The frontend must show a sync state that does not imply the user's meditation was lost.
- **Recommendation changes during sync:** The upload response returns the server's latest suggestion after that session is processed. The client replaces its cached suggestion and retains the suggestion ID originally shown with each uploaded session. An old suggestion ID is valid if it belonged to that user when the session began.
- **Staging contract:** Provide deterministic test accounts or fixtures for no history, a 45-second first session, multiple same-day sessions, a lower next suggestion, offline backfill, a duplicate upload, and a disabled inactivity-loss feature. Share the OpenAPI schema and error examples with the Flutter engineer before screen integration.
