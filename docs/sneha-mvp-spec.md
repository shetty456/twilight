# Sneha MVP product and engineering spec

**Status:** Draft for implementation. Product owner decisions marked **Confirm before release** remain open.

Sneha is an Android app for casual one-to-one text and voice conversations between strangers in India. A user signs in, completes a short profile, browses online people who use a compatible language, chooses a person and conversation mode, and sends a request. The recipient can accept or decline. A daily coin grant pays for usage; the MVP has no purchases or subscriptions.

## Release gate

**Confirm before release:** Will Sneha be distributed through Google Play? Google Play currently requires apps built to connect strangers spontaneously or enable anonymous communication to block minors using its age restriction tools. Sneha appears to meet both descriptions. An onboarding warning about adults does not replace that requirement. A Google Play release therefore needs an 18+ access restriction and the applicable Play Console setup. The product owner's earlier preference to allow all ages conflicts with this distribution requirement. Do not ship on Google Play until this is resolved. See [Google Play age-restricted content policy](https://support.google.com/googleplay/android-developer/answer/16302250) and [Developer Program Policy](https://support.google.com/googleplay/android-developer/answer/18265346).

## Goals and scope

### MVP goals

- Let a signed-in user find an available stranger and start a one-to-one text chat or voice call after the recipient accepts.
- Match male and female profiles across a shared Hindi or English preference.
- Grant and deduct free coins consistently on the server, and explain when the daily balance is exhausted.
- Give users immediate end, block, and report controls; give staff a manual report review and ban workflow.
- Keep text history visible to participants and available to authorized moderators.

### Outside the MVP

Coin purchases, subscriptions, paywalls, ratings, rating-based matching, reconnect requests, video, image or file messages, user search, contact lists, call recording, message deletion in the chat UI, and automated moderation decisions. History is read-only after a conversation ends; it is not a reconnect feature.

## User experience

1. **Sign in:** Use Google sign-in. The backend verifies the Google ID token and keeps the account identifier private. Other users see only Sneha profile fields, never Google name or email.
2. **First-use setup:** Ask for a unique nickname, male or female selection, and Hindi, English, or both as conversation languages. Assign a generated avatar. Show community standards and the privacy notice. Keep the setup to one screen where practical.
3. **Browse:** While the app is open, show available profiles that are online, use at least one common language, have the opposite selected gender, are not blocked in either direction, and are not already in a conversation or suspended. Show nickname, avatar, and shared language. Do not expose email, exact location, or Google photo.
4. **Request:** The initiator chooses a profile and selects **Text** or **Voice**. The recipient sees the initiator's public profile and mode, and can accept or decline. No audio or messages are exchanged before acceptance. The initiator can cancel while waiting.
5. **Conversation:** Text shows sent messages and remaining coins. Voice shows connection state, duration, remaining coins, mute, and end call. Both sides can end, block, or report at any time. Blocking ends the current conversation and prevents future visibility or requests in either direction.
6. **End:** Show a clear end state and return users to browsing if still online. Preserve completed text conversations in a read-only history view. Do not collect ratings in the MVP.
7. **No coins:** When a billable action cannot be covered, show the next daily grant time in India time. In voice, warn the payer when fewer than two coins remain and end the call when the available paid interval ends. There is no payment button in the MVP.

### Request and presence defaults

These defaults make the first implementation deterministic; the product owner can change them before development starts. A request expires after 30 seconds. A user may send one outgoing request at a time and may receive multiple incoming requests. Accepting one request atomically creates one conversation, rejects the other pending requests with **This person is unavailable**, and makes both participants unavailable to browsing. Declining or timing out leaves both available. Presence is active only while the app is open and connected; a stale heartbeat expires after 30 seconds. A duplicate accept or request race must not create a second conversation.

## Coins and usage

**Proposed starting configuration:** 10 daily coins per account, plus 5 one-time welcome coins on first account creation. The daily grant is made once per India calendar day and does not accumulate. The welcome grant is separate and remains until spent. These values are server configuration, not client constants. The product owner accepted 1 coin per sent text message and 2 coins per minute of voice; the proposed grants still need explicit approval.

| Action | Payer | Charge |
| --- | --- | --- |
| Send one text message | Sender | 1 coin on successful server acceptance |
| Voice call | Request initiator | 1 coin per 30 seconds of connected audio, equivalent to 2 coins per minute |
| Receive or read text, receive a call, browse, request, decline | No one | Free |

The server is authoritative for balances, grants, message acceptance, and call time. Reserve the next 30-second voice interval before it starts; if the payer lacks a coin, end the call instead of creating a negative balance. Do not charge for ringing, failed connection, or time before both participants connect. Refund an interval reserved but never connected. Apply each charge exactly once using an idempotency key. Show the current server balance after each action. If the recipient runs out of coins, the initiator can continue paying for voice; each participant pays for their own sent text messages.

Daily grants occur at 00:00 Asia/Kolkata. The backend must make the grant idempotent and must not issue it twice if a user signs in on multiple devices. Welcome coins are issued once per account, not once per installation. **Confirm before implementation:** whether unspent welcome coins should be spent before or after daily coins; proposed order is daily first.

## Safety, privacy, and moderation

- Show concise community standards before first conversation. Prohibit harassment, threats, sexual exploitation, grooming, impersonation, and sharing another person's private information. Provide a public child safety contact and an in-app reporting path in line with [Google Play Child Safety Standards](https://support.google.com/googleplay/android-developer/answer/14747720).
- Expose **Block** and **Report** from the profile, request, text chat, and voice call. A report records reporter, reported account, conversation, reason, optional description, timestamps, and relevant text message IDs. For voice, record call metadata and the user's report; the MVP does not record audio. Tell users this plainly.
- Route reports to a staff-only queue. Staff can inspect the report and relevant stored text, mark it reviewed, suspend or ban the reported account, and record a reason and reviewer. A ban immediately ends active sessions, hides the profile, rejects new requests, and blocks future sign-in. Automated ban decisions are outside the MVP.
- Keep Google account identifiers and email, if supplied, private. Do not claim that Sneha knows only a username: sign-in, messaging, voice signaling, moderation, and device/network operation process other data. Publish a privacy notice describing this and the fact that text is stored and is not end-to-end encrypted.
- Do not provide a per-message delete control in the MVP. **Confirm before release:** retention duration, account deletion and data request handling, staff access controls, and the incident escalation process. Retaining messages indefinitely by default is not an acceptable unspecified behavior.
- Restrict staff access to report evidence, log staff actions, and avoid placing message bodies or Google tokens in routine application logs.

## Backend and client design

The Sneha Flutter app should live under `apps/sneha/` and reuse this repository's `packages/auth`, `packages/network`, `packages/storage`, and `packages/ui` where appropriate. The existing Google sign-in flow in `apps/deeksha` is a reference; Sneha needs its own Android OAuth configuration and product-scoped backend account/profile data. Product features stay inside the Sneha app, following [architecture.md](architecture.md).

The backend needs authenticated operations for profile setup, online presence, eligible profile listing, request creation/cancellation/acceptance/decline, text delivery/history, voice signaling/session state, wallet balance/ledger, grants, block/report, and moderator review. Use a real-time channel for presence, requests, text delivery, and call signaling. Voice media should use a dedicated real-time media service or WebRTC infrastructure; the Flutter client must never decide billing or connection authorization alone.

Minimum records: `Account` (private Google subject and status), `Profile` (nickname, gender, languages, avatar), `Presence`, `ConversationRequest`, `Conversation`, `Message`, `WalletLedgerEntry`, `Block`, `Report`, and `ModeratorAction`. Record timestamps in UTC and calculate daily-grant boundaries in Asia/Kolkata. Use server-generated IDs and enforce unique account and request/conversation constraints in the database.

The server should define explicit request states (`pending`, `accepted`, `declined`, `cancelled`, `expired`, `unavailable`) and conversation states (`connecting`, `active`, `ended`). Every state transition must be authorized, idempotent, and safe when two requests are accepted nearly simultaneously. On reconnect, the client fetches the server state rather than assuming the last local state is current.

## Acceptance criteria

- A new eligible user can sign in, complete the minimal profile, receive exactly one welcome grant, and see only currently eligible online profiles with a shared language.
- The chosen recipient can accept or decline a text or voice request; a 30-second timeout and cancellation resolve cleanly. Simultaneous accepts cannot place a user in two conversations.
- No text or audio reaches the recipient before acceptance. A sent text costs exactly one coin; failed or duplicate sends do not double-charge.
- A connected voice call costs the initiator exactly one coin per completed or reserved 30-second interval, with no charge for unanswered requests. The call ends cleanly when the next interval cannot be funded.
- The daily grant occurs once per India calendar day, does not stack, and cannot be duplicated across devices. Zero balance explains when the next grant is available.
- Blocking immediately ends contact and prevents future discovery. Reporting creates a reviewable staff record. A banned account loses access and disappears from discovery.
- Text history survives app restart and is visible only to the two participants and authorized moderators. Google identity data is never displayed to other users.
- Android release setup, privacy notice, community standards, reporting contact, and Google Play age restriction are complete before Play submission.

## Decisions to confirm

1. Google Play distribution and the required 18+ restriction. This is the release blocker.
2. Starting daily and welcome grant amounts: proposed 10 and 5 coins.
3. Spending order for daily versus welcome coins: proposed daily first.
4. Request timeout and concurrent request behavior: proposed defaults above.
5. Text retention period, account deletion process, and moderation response expectations.

Future monetization should be specified separately. The wallet ledger and configurable rates are included now so coin packs and subscriptions can be added without replacing the core accounting model.
