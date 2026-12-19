# Sneha incoming calls and lock-screen ringing

**Status** — Proposed implementation. Audience: Origin, Android, iOS, Flutter, and release owners.

## What a user should experience

A calls B from an existing Sneha chat. A immediately sees **Calling…**. B can see who is calling and answer or decline when Sneha is open, in the background, or the phone is locked. When at least one of B’s devices has presented an incoming-call alert, A sees **Ringing…** and hears ringback. A device can present a silent alert under the user’s sound or Focus settings. Answering from the lock screen joins the same call. Conversation audio starts only after acceptance.

If B is unreachable, A stays on **Calling…** until Origin expires the invitation. B can later see a missed call. If A cancels first, B must never be able to answer a stale invitation. Explicit operating-system force-stop, revoked notification permissions, lack of network, and platform delivery restrictions can prevent live alerting. Cover these conditions separately from ordinary background use.

## Starting point

Origin creates one versioned CallSession, reserves the two participants, publishes caller and callee events, and reconciles expired sessions. Its initial ringing state describes an outstanding invitation. Sneha currently translates that state directly to **Ringing…** for the caller. The Flutter overlay plays a short system alert every three seconds while showing an incoming call. The authenticated shell currently ends a call when backgrounded. These behaviors explain both the misleading caller status and the missing locked-screen alert.

Relevant code: Origin’s `backend/products/sneha/calls.py`, `api/calls.py`, and `management/commands/reconcile_calls.py`; Twilight’s [signaling adapter](../lib/calling/origin_call_signaling.dart), [call controller](../lib/calling/call_controller.dart), [call UI](../lib/calling/call_layer.dart), and [app lifecycle handling](../lib/people/authenticated_shell.dart). Keep the existing WebRTC offer/answer exchange and Origin-issued TURN credentials for audio.

## Origin implementation

1. **Register installations.** Add an authenticated, idempotent installation registration endpoint. Bind an opaque installation ID, platform, push environment, token, and supported calling capabilities to the authenticated user. Upsert on login, token rotation, and application upgrade. Remove the binding on logout and replace it on account switch. Prune invalid tokens after provider feedback. Keep APNs and FCM credentials on the server. Exclude device tokens and provider credentials from logs.
2. **Persist invitation dispatch with call creation.** In the same transaction as the new call, enqueue one invitation per eligible callee installation. Key jobs by call, installation and event type so retrying the caller’s request cannot create another invitation. A worker sends only after commit, rechecks eligibility, state and expiry, and retries transient delivery failures within the remaining ring window. One failed installation must not block another. Use the existing foreground event stream in parallel.
3. **Define the invitation payload.** Include schema version, call UUID, state version, server expiry and the minimum caller display information needed for a native alert. Bind it to the intended installation/account. Keep message content, session tokens, SDP and relay credentials out. Use provider expiry bounded by the server deadline. Treat the authenticated call snapshot as authoritative before joining.
4. **Record presentation.** Proposed route: `POST /api/v1/sneha/calls/{id}/presented/`. Authenticate the callee and validate the installation binding. Record the first presentation time, bump the call version once and publish the updated snapshot to the caller. Repeat acknowledgments should succeed without another transition. Expose nullable `first_presented_at` in call snapshots so reconnecting clients recover the correct label. A successful push-provider response proves submission only.
5. **Serialize competing actions.** Reuse the locked accept, decline, cancel and expiry transitions. Bind a successful accept to the winning installation. Duplicate accepts from that installation return the same result. Other installations dismiss their alerts and must not negotiate media. Compare versions on clients so delayed presentation or cancellation cannot overwrite a newer state. A late answer receives the terminal snapshot or a typed expired/answered-elsewhere result.
6. **Recover consistently.** Release reservations and write history once on termination. Reconcile no-answer and connection timeouts with the existing worker. After reconnect, use the current call and conversation history to recover missed outcomes. Decide missed-call notification eligibility from the terminal outcome so a cancelled or answered call does not generate a misleading missed-call alert.

## Android implementation

- Register the Sneha application ID with Firebase. Implement a high-priority, time-limited FCM incoming-call message handler that can present a native call notification before Flutter starts. Configure a dedicated calls channel with ringtone, vibration, caller identity, Answer and Decline. Respect notification permissions, channel preferences and Do Not Disturb. Use the platform call notification style on supported versions and a compatible notification on older supported devices.
- Evaluate Android Telecom integration for ongoing call ownership, audio routing and foreground-service eligibility. Use a full-screen incoming-call activity only where platform permissions and distribution policy allow it. Ensure the heads-up or lock-screen notification remains actionable when full-screen presentation is unavailable.
- Key the notification and its actions by call UUID. Answer and Decline must work from a cold start. Persist the pending action briefly, reconcile it with Origin, and hand it to Flutter exactly once. Stop ringing and remove the notification on answer, decline, cancellation, expiry, or answer on another device. A local expiry timer bounds stale ringing if the cancellation never arrives.

Sources: [Android call notifications](https://developer.android.com/develop/ui/compose/notifications/call-style) and [FCM message priority](https://firebase.google.com/docs/cloud-messaging/android-message-priority).

## iOS implementation

- Configure the app’s Push Notifications and VoIP background capabilities, signing/provisioning, APNs environment and VoIP topic. Register the PushKit VoIP token with Origin independently of ordinary notification tokens.
- On a genuine incoming VoIP push, promptly report the call to CallKit using the Origin call UUID. Perform network reconciliation in parallel so a slow API or Flutter startup cannot delay the required native report. End the system call promptly if reconciliation finds it expired or withdrawn. Complete PushKit callbacks on every path.
- Map CallKit answer/end actions to Origin’s accept, decline or end operations. Handle CallKit audio-session activation and deactivation when attaching WebRTC audio. Follow cancellation and state changes through the call’s signaling connection and expiry timer. Reserve VoIP pushes for incoming calls. Test sandbox and production APNs separately.

Source: [Apple’s incoming VoIP push and CallKit guidance](https://developer.apple.com/documentation/pushkit/responding-to-voip-notifications-from-pushkit).

## Flutter and sound ownership

Use one coordinator keyed by call ID for push, native actions, app resume and Origin stream events. On resume or cold start, restore the authenticated account, consume any pending native action, and fetch current state. A foreground event and a push for the same call must produce one alert and one audio session. Choose a single ringtone owner per platform. Stop the existing repeating Flutter alert when native presentation owns ringing. Keep Sneha’s themed interface for the in-app call.

| Caller display | Evidence | Sound |
| --- | --- | --- |
| Calling… | Invitation created, no presentation acknowledged | No ringback |
| Ringing… | First recipient device reported presentation | Start caller ringback once |
| Connecting… | Origin accepted one recipient installation | Stop ringtone and ringback |
| Connected | Media connection established | Conversation audio |
| Ended, missed, busy or failed | Terminal outcome | Stop all call sounds and release audio focus |

Replace unconditional background hang-up with lifecycle handling that preserves a ringing or accepted native call through lock, unlock and app transitions. Keep explicit logout and user hang-up as termination paths. Handle microphone denial on answer, interrupted audio, route changes and media failure without leaving a ringing notification or a busy reservation. A late native callback must never reopen the previous caller’s screen.

## Delivery order and compatibility

1. Ship additive Origin fields, registration, outbox worker and acknowledgment contract. Exercise them with test installations. Keep old app versions functional through existing signaling and actions.
2. Implement one Android-to-Android vertical slice through locked-screen answer, real audio and hang-up. Then implement iOS and test both platform directions. Provision separate development and production provider credentials through the normal release process.
3. Enable native invitations for capability-advertising test installations first. New callers contacting legacy devices may remain on Calling… until accepted. Older callers may continue to show their legacy ringing label. Verify mixed-version behavior before broad rollout.
4. Track call creation, push submission, provider failure category, first presentation, answer, connection and terminal outcome by call ID. Measure create-to-presentation and answer-to-audio latency. Investigate by platform and app version without logging tokens, audio, or negotiation payloads. Provide a server-side switch to pause native dispatch while retaining foreground calling.

## Acceptance tests

| Scenario | Pass condition |
| --- | --- |
| Both apps open; push and stream arrive in either order | One incoming alert, one acknowledgment, one ringback; mute, speaker and hang-up work |
| Screen locked, app backgrounded, or process reclaimed normally | Native alert identifies caller; lock-screen Answer starts two-way audio, Decline updates caller |
| No network, disabled notifications, or explicit force-stop | Caller receives no false presentation acknowledgment; invitation expires; history is correct after recovery |
| Silent mode, Focus or notification channel silenced | OS sound preferences are respected; no second ringtone from Flutter |
| Caller cancels before push arrives or while phone rings | Late invite cannot join; displayed alert is dismissed or expires within the invitation window |
| Two recipient devices answer simultaneously | One winner, one media session, other device dismisses, one history entry |
| Duplicate or reordered push, SSE replay, worker restart | Idempotent presentation, action and terminal state; no resurrected ringtone |
| Logout, account switch, rotated token, or invalid installation | Old account cannot act on the invitation; new registration receives only its own calls |
| TURN failure or microphone denial after answer | Both sides leave connecting, show an actionable outcome and can immediately place another call |

Automate backend authorization, idempotency, expiry and transaction races; Flutter state transitions and ringback ownership; and native cold-start action handling. Run physical-device tests on Android and iOS, including a Xiaomi/MIUI or HyperOS device, with one phone on Wi-Fi and one on cellular. Capture the app versions, OS versions, lock state, permission settings, call ID and observed timeline. Completion requires a real lock-screen answer with audible two-way speech and a subsequent successful call. The existing [two-device audio test](two-device-call-test.md) supplies the media checks.
