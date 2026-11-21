# Meditation V1 Android frontend engineering specification

**Status:** Engineering kickoff draft. Read the [shared product contract](meditation-v1-product-contract.md) and [backend API specification](meditation-v1-backend-spec.md). “Meditation” is a working name. Proposed product defaults need founder review before beta. No application code is authorized by this document alone.

## 1. Objective and implementation boundary

Build a calm, Android-first Flutter app that makes it easy to begin breath-awareness meditation, stop freely, see personal practice history, and return tomorrow. The interface should feel like an activity tracker inspired by Google Fit: clear daily progress, simple historical views, and a prominent start action. Do not recreate Google Fit assets or build a content catalogue. The first meaningful screen should lead to meditation, not a questionnaire.

Use `Twilight/apps/meditation/` as a working code slug; the display name can change later, and the final Android package ID must be chosen before store release. Reuse `packages/auth`, `packages/network`, `packages/ui`, `packages/analytics`, and secure token storage. `packages/audio` supplies background playback patterns, but its current URL-based queue is not itself a meditation timer or guaranteed local-asset player. Evaluate whether to extend it for bundled music or use `just_audio` directly in the product app. Keep the session clock, lifecycle handling, and local outbox in the product app unless a second real cross-product use appears. Use Riverpod for feature state and route-level state; keep transient animation state local.

## 2. Navigation and screen inventory

| Screen | Required content and action |
| --- | --- |
| Launch/recovery gate | Restore local in-progress attempt and pending uploads first; check auth without blocking first practice. Route returning signed-in users with a baseline to Home. |
| FTUX instruction | One concise breath-awareness instruction sequence: sit comfortably, close eyes, breathe naturally, notice breath, stop whenever comfortable. Primary action **Begin**. No goal, experience, or duration question. Explain music can be muted. |
| Meditation session | Low-distraction screen with elapsed time increasing, pause/resume, music mute/volume, and **Finish** always available. FTUX has no suggestion or countdown. Later sessions may show a subtle optional suggestion and a bell toggle. A bell never auto-stops. |
| Completion | Positive, neutral reinforcement; actual active duration; no completion/failure score. If qualifying and signed in, show confirmed coin/badge changes returned by server. For an unsigned guest, show that the practice is saved on device and invite Google sign-in to preserve/sync it; do not show an unconfirmed server balance. |
| Google sign-in | Small, explicit step after guest FTUX or from Settings. On success upload pending sessions oldest first and refresh dashboard. If skipped or offline, retain local history and allow another practice. |
| Home/dashboard | Primary **Meditate** action; today's total active time, session count, practice days this week, optional next suggestion, subtle coin balance, and short recent history. Show original baseline and current capacity in a clearly personal, non-ranking context. Avoid a dense dashboard. |
| History | Calendar or weekly/monthly activity view; sessions grouped by local date; total time and continuous-session durations shown separately. Short/interrupted attempts use neutral labels. No social comparison. |
| Rewards | Coin balance, transparent transaction history and earned badges. If loss aversion is enabled later, show the exact rule and grace before any deduction; never use alarming copy. |
| Settings/privacy | Music and bell preferences, notification opt-in, account/sync state, export/delete entry points, privacy notice, and help. Profile is private in V1. |

No feed, profiles of other users, comments, follows, challenges, content browsing, payments, or marketplace screens in V1. Keep navigation expandable without showing empty future tabs. A simple Home/History/Rewards/Settings structure is a proposal; test the final hierarchy in a low-fidelity prototype before implementation.

## 3. FTUX and session journey

1. On first launch, show instructions and the Begin action immediately. Load the bundled music asset without a network dependency. The session starts only when the user taps Begin, not when the screen opens.
2. Generate a `client_session_id` UUID and persist a local attempt record before starting elapsed time or music. The timer measures **active** practice time, not wall-clock time. No target or hidden countdown is visible in FTUX.
3. The user can pause, resume, mute, lock the screen, or finish. Audio focus interruption pauses time and music. If the app is backgrounded normally, session timing may continue while the app's media service remains active; the exact Android behavior must be tested on target devices. If the process dies, show a recovery prompt using only the last durable active-time checkpoint.
4. On Finish, stop time and music immediately, persist the final local record, then show completion without waiting for a network response. A signed-in app queues the upload; an unsigned app keeps the attempt locally until sign-in. Never lose a completed practice because the network fails.
5. A signed-in completion reconciles with the server's `outcome`, baseline, suggestion, wallet, and badges. A local estimate must be replaced by the server result. If the server rejects a record, preserve it and show a recoverable sync state rather than deleting it or promising rewards.

**Proposed qualification:** 30 active seconds and intentional save. A shorter attempt remains in local history but does not set the baseline or show a coin award. Do not call it failed. An interrupted attempt can be saved or discarded by the user; never silently claim that wall time after a crash was meditation.

## 4. Local clock, audio, and offline storage

The session clock must be independent of audio position. Use a monotonic elapsed-time source for active intervals; pausing excludes time. Persist the UUID, start UTC time, current active seconds, time zone, suggestion ID, music state, and lifecycle state at start, on pause/resume, and periodically while active. Use transactional local storage (for example SQLite) for attempts and an upload outbox; the existing key-value storage is not sufficient as the only source of session history. Keep the last checkpoint recoverable after an app process restart. Do not calculate elapsed time solely from `DateTime.now()` or audio playback position.

Bundle one owned/licensed gentle music loop for offline FTUX. Support seamless looping, mute, volume, and appropriate Android audio focus behavior. The music should stop or pause when the practice stops or pauses. A muted session is fully valid. When the screen locks, audio and session tracking should continue if the app and OS permit; show a media notification with pause/finish controls if that behavior is implemented. A process kill must not create unbounded extra duration.

The outbox stores complete attempts and sync state (`pending`, `uploading`, `synced`, `needs_attention`). Retry with exponential backoff on connectivity and sign-in restoration, preserving the same `client_session_id`. Upload queued sessions oldest first. Never create a new UUID on retry. Local history must remain useful offline, with an explicit **Not synced** indicator when account-backed results are not current. Reward balances and recommendation cards show last confirmed values and timestamp when offline.

## 5. Backend integration and state ownership

Use the Origin JWT client and app-local repositories for the `/api/v1/meditations/` endpoints. The frontend must use exactly the server field names and error codes in the backend spec. The backend is authoritative for `outcome`, original baseline, current capacity, suggestion, practice-day status, coin transactions, and badges. The client is authoritative only for locally measured elapsed active time and pending upload state until the server accepts a session.

Suggested feature areas: `ftux`, `session`, `history`, `dashboard`, `rewards`, `account`, and `sync`. A single `SessionController` owns the timer/audio lifecycle and emits immutable states (`idle`, `preparing`, `active`, `paused`, `finishing`, `completed`, `interrupted`). A `SyncController` owns the outbox and retry, independent of the session UI. Riverpod providers expose server snapshots without duplicating session state. The session UI should not invoke wallet mutations directly; it submits a session and renders the server response.

| User action | API call / local action | UI result |
| --- | --- | --- |
| Sign in | Existing or newly agreed mobile Google exchange; then `GET meditations/me/` and outbox sync | Restore private account state; sync pending attempts. |
| Start FTUX | Local durable record only | Immediate session screen, no spinner for network. |
| Finish session | Local final save, then `POST meditations/sessions/` when authenticated | Immediate completion; later reconcile server outcome and rewards. |
| Open Home | `GET meditations/me/`, `GET meditations/dashboard/?range=week` | Cached/local state first, refresh server state. |
| Open History | `GET meditations/sessions/`, `GET meditations/dashboard/?range=month` | Merge unsynced local attempts without duplicate rows by client ID. |
| Open Rewards | `GET meditations/wallet/`, `GET meditations/badges/` | Show confirmed balance and transaction history. |
| Begin later session | `GET meditations/recommendation/` when online; use last confirmed suggestion offline | Suggestion optional; no required duration. |

Handle `401` by restoring/refreshing tokens using the shared client, then preserving pending practice if re-authentication is needed. Handle `409 SESSION_CONFLICT` by stopping automatic retry for that UUID and showing a recoverable support state. Handle `400 INVALID_SESSION` by retaining local data for review. Distinguish no internet, expired auth, server outage, invalid record, and empty history in the UI.

## 6. Adaptive experience and progress UI

The recommendation card states a simple suggestion such as “You might try 4 minutes today” and makes **Start without a target** equally available. Never label a lower recommendation as regression. During a later session, the suggested time can be indicated subtly; a gentle bell may sound once at that point, and the timer continues upward. The user can disable the bell. A one-tap optional comfort question after a session (`comfortable`, `too_long`, `not_sure`) is proposed to help distinguish discomfort from interruption; skipping it has no penalty.

Home should distinguish: today's **total** time, today's number of sessions, and **continuous** sitting capacity. Weekly consistency should count practice days, not total minutes. Progress rings must have text labels and not imply that a suggested duration must be filled to count. The original baseline may be shown in History or an insight card, but avoid comparisons to other people. Use personally meaningful milestone copy such as “You returned on three days this week,” rather than “advanced meditator.”

Rewards should celebrate participation once per local day even if a user stops before the suggestion. A daily reward is never multiplied by longer duration or extra sessions. Coin balance must have an accessible transaction explanation. The inactivity-loss feature remains hidden while disabled by the backend; the frontend must not invent countdowns or losses.

## 7. Design, accessibility, and content

Use a calm light/dark Material theme with high contrast, generous spacing, restrained motion, and clear typography. Android system font scaling must not hide Finish/Pause. Respect reduced-motion settings. Provide screen-reader labels for progress rings, session controls, and charts; do not communicate progress only through color or sound. Support Hindi and English localization if they are selected for launch; otherwise use a localization-ready string system and keep the initial language explicitly documented. Avoid sectarian imagery and claims that meditation cures a condition. The first instructions should be reviewed for plain language and user comfort.

The app should ask for only permissions needed for chosen behavior. Do not request microphone, contacts, location, or health-data access for V1. Notification permission should be requested only after the user opts into reminders. Offline practice must not require notification permission.

## 8. Analytics and privacy

Use the shared analytics interface for client events: `ftux_viewed`, `session_started`, `session_paused`, `session_resumed`, `session_finished_local`, `session_sync_succeeded`, `session_sync_failed`, `suggestion_viewed`, `suggestion_reached`, `comfort_selected`, `dashboard_viewed`, `reward_viewed`, and `notification_opted_in`. Include anonymous account ID when signed in, client session ID, app version, event time, and numeric durations where appropriate. Do not send journal text, Google tokens, or raw personal identifiers. Server events remain authoritative for accepted sessions, qualifying practice days, coins, and badges.

Practice history is private by default. No public sharing controls appear in V1. Explain local-only versus synced storage, coin rules if enabled, and data export/deletion plainly in Settings. Do not use pressure copy, shame for missed days, or repeated urgent notifications. If reminders are included, make them opt-in, easy to turn off, and configurable; exact cadence requires founder approval.

## 9. Test strategy and delivery milestones

1. **FTUX and local session:** Build the guest-first instruction/session/completion path with bundled music, durable timer state, pause/resume, lock-screen/lifecycle tests, and no network dependency.
2. **Identity and sync:** Integrate the agreed Google route, JWT storage, outbox upload/retry, duplicate prevention, and signed-in history.
3. **Personalization and progress:** Render server recommendation, Home aggregates, History calendar, and optional bell/comfort feedback.
4. **Rewards and release readiness:** Confirmed wallet/badges, privacy/settings, analytics, accessibility, localization, and app-store preparation.

Required tests: 45-second FTUX completion; a short accidental attempt; pause excludes time; phone interruption; screen lock; process termination/recovery; offline completion then sign-in; duplicate retry with same UUID; failed upload without lost history; multiple sessions same day; server suggestion lower than previous without negative copy; bell never stops session; zero coins or disabled loss feature does not block meditation; large font and screen reader access to Finish.

## 10. Founder and cross-team decisions

Before beta, confirm the product contract's qualification threshold, guest-first auth, optional bell and comfort feedback, music asset, reward/loss rules, launch region/age, localization languages, notification policy, privacy retention/deletion, and exact dashboard layout. The frontend and backend engineers must freeze the session upload/response schema and Google mobile sign-in route together before implementing integration. These decisions do not require building social V2 features now.
