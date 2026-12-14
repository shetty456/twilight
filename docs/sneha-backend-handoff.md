# Sneha backend engineering handoff

**Audience:** Origin backend engineer and Sneha Android frontend developer  
**Status:** Ready for backend implementation with the explicit release decisions at the end  
**Related product brief:** [Sneha MVP product spec](sneha-mvp-spec.md)

Sneha needs a backend for one-to-one text and voice conversations between strangers in India. Users sign in with Google, create a minimal public profile, browse eligible online profiles, choose a person and text or voice, and send a request. The recipient must accept before a conversation starts. Free daily coins fund usage. The MVP has **no payment, subscription, or paywall**; exhausted users see when their next daily grant arrives. The backend owns matching eligibility, request state, wallet accounting, message history, call authorization, blocks, reports, and bans.

## Existing platform and first dependency

Implement Sneha as a product area in the existing Django REST Framework Origin backend, mounted below `/api/v1/sneha/`. Reuse Origin's `users.User`, identity and JWT infrastructure, PostgreSQL, and OpenAPI generation. Keep Sneha profile and moderation data separate from shared identity data. The Flutter client sends `Authorization: Bearer <access>` and refreshes with `/api/v1/auth/jwt/refresh/`.

**First dependency to verify and deliver:** The Twilight mobile Google sign-in implementation expects `POST /api/v1/auth/google/token/` with `{ "id_token": "..." }` and an `{ "access": "...", "refresh": "..." }` response. That route is absent from the Origin backend checkout inspected for this handoff. Add a mobile ID-token exchange or agree on an equivalent mobile-compatible route with the frontend developer before Sneha authentication work proceeds. Validate Google's signature, issuer, expiry, and configured audience server-side; link by verified Google subject, not client-supplied email. A new Sneha sign-in must resolve to the same Origin user on later sign-ins.

Origin currently exposes ordinary Django ASGI and does not include a real-time consumer or media stack. Choose and document a production-capable real-time transport for presence, invitations, message delivery, and call signaling. WebSocket is the contract below; Django Channels with a shared channel layer is one implementation option. Choose a voice media provider or WebRTC infrastructure that can issue short-lived, conversation-scoped join credentials and report join/leave state. Do not route live audio through the Django application server.

## Fixed MVP rules

| Area | Rule |
| --- | --- |
| Profile | Unique nickname, `male` or `female`, language set containing `hi`, `en`, or both, and server-generated avatar ID. Never expose Google email or ID to peers. |
| Discovery | Show only online, available, unbanned, mutually unblocked users with opposite selected gender and at least one shared language. No search or rating rank. |
| Presence | Online only while the app is foregrounded and maintains a live connection; expire after 30 seconds without a heartbeat. An active conversation makes a user unavailable for new requests. |
| Request | Initiator selects recipient and `text` or `voice`; recipient accepts or declines. No auto-connect. Proposed 30-second expiry. One outgoing pending request and one active conversation per user. Multiple incoming requests may wait; accepting one makes others unavailable. |
| Text | Each sender pays 1 coin per accepted message. Message history is stored and remains readable after the conversation ends. No editing, deletion, attachments, or new messages to an ended conversation. |
| Voice | Request initiator pays 1 coin per 30 seconds of connected call time, equivalent to 2 coins per minute. Recipient pays nothing for receiving the call. No recording in MVP. |
| Wallet | Proposed 10 daily coins, plus a one-time 5-coin welcome gift. Daily grant resets at 00:00 `Asia/Kolkata`; unused daily coins do not roll over. Welcome coins persist. All amounts and rates are server configuration. |
| Exhaustion | Reject an unfunded text send. For voice, stop before a new unfunded 30-second interval. Return a structured `INSUFFICIENT_COINS` result and next grant timestamp. No purchase API in MVP. |
| Safety | Either participant can end, block, or report. Staff review reports manually and can suspend or ban. Ban prevents auth use, presence, discovery, requests, messages, and calls. |

Treat the numeric grants, 30-second request timeout, and daily-before-welcome spending order as **provisional defaults**; make them configuration values so engineering can start without hardcoding a product decision. All other rules above reflect the product discussion.

## Data model and constraints

Names are illustrative; use the project's naming conventions. All timestamps are UTC in storage. Generate opaque public IDs; do not use email or Google subject as a public identifier.

| Record | Minimum fields and constraints |
| --- | --- |
| `SnehaProfile` | `user` unique FK; `public_id` unique; `nickname` unique case-insensitively; `gender` enum; `languages` validated nonempty set; `avatar_id`; `created_at`, `updated_at`; `status` if product-specific suspension is needed. |
| `Presence` | `user` unique; `foreground`, `last_heartbeat_at`, `connection_id`, `updated_at`. Presence must expire without relying on a disconnect callback. |
| `ConversationRequest` | public ID, initiator, recipient, mode, status, created/expiry/resolved times. Forbid self-request and duplicate pending pair/mode. Serialize acceptance against both user rows. |
| `Conversation` | public ID, request, initiator, recipient, mode, status, accepted/connected/ended times, end reason, optional media room reference. Exactly two distinct users. |
| `Message` | public ID, conversation, sender, body, monotonically increasing conversation sequence, client idempotency key, created time. Unique `(sender, client_idempotency_key)`; sender must be a participant. Plain text only, bounded length. |
| `Wallet` | user unique; daily grant date and remaining daily balance; remaining welcome balance. Nonnegative balances. Lock row for all grants and spends. |
| `WalletLedgerEntry` | immutable user, delta, bucket, reason, reference type/ID, idempotency key, balance-after, created time. Unique key per grant, message, or call interval. |
| `Block` | blocker, blocked, created time; unique ordered pair. A block is directional in storage but excludes discovery/contact in both directions. |
| `Report` | reporter, reported, optional conversation, reason code, optional description, state, created time; associate text evidence by message ID or conversation ID. |
| `ModeratorAction` | actor, target, report, action, reason, timestamp. Record suspension/ban and reversal. |

Do not store an unbounded copy of media payloads or Google tokens in Sneha tables. Add indexes for eligible presence lookup, each user's requests/conversations, conversation message sequence, wallet grants, and moderator queue.

## HTTP API contract

All routes below are relative to `/api/v1/`. Use JSON, JWT authentication, UTC ISO 8601 timestamps, opaque IDs, and cursor pagination for lists. The same public profile shape should be used in discovery, requests, and conversation participants:

```json
{"id":"usr_opaque","nickname":"Asha","avatar_id":"avatar_03","gender":"female","languages":["hi","en"],"online":true}
```

Never return the peer's email, Google name, Google ID, exact location, wallet, or moderation state. For errors, return a stable machine code and readable message, for example `{"code":"INSUFFICIENT_COINS","message":"Come back after your next daily grant.","details":{"next_grant_at":"2026-11-22T18:30:00Z"}}`. Use 400 for invalid input, 401 for unauthenticated, 403 for banned/forbidden, 404 for inaccessible resources, 409 for state conflicts, and 429 for rate limits.

| Method and path | Input | Response and behavior |
| --- | --- | --- |
| `GET sneha/me/` | None | Private Sneha profile or `profile_complete: false`, wallet snapshot, active request/conversation IDs, and server time. Used to recover after reconnect. |
| `PUT sneha/me/profile/` | `nickname`, `gender`, `languages` | Validate and create/update profile; generate avatar on first creation. Return private profile. Reject duplicate nickname. |
| `GET sneha/discovery/?cursor=...` | Cursor | Paginated eligible public profiles, latest server time. Server filters every rule; client filters are cosmetic. |
| `GET sneha/wallet/` | None | `daily_balance`, `welcome_balance`, `total_balance`, `next_grant_at`, configured rates. Apply due grant idempotently before returning. |
| `POST sneha/requests/` | `recipient_id`, `mode` (`text` or `voice`), `client_request_id` | Create pending request after both sides' eligibility checks; return request and `expires_at`. Idempotent per initiator and client ID. Require at least one coin to request voice, then recheck at acceptance. |
| `GET sneha/requests/?state=pending` | None | Current incoming and outgoing requests for recovery. |
| `POST sneha/requests/{id}/accept/` | None | Recipient only; atomically create one conversation and resolve competing requests; return conversation. |
| `POST sneha/requests/{id}/decline/` | None | Recipient only; resolve request. |
| `POST sneha/requests/{id}/cancel/` | None | Initiator only; resolve request. |
| `GET sneha/conversations/?cursor=...` | Cursor | Participant's conversation history, newest first. |
| `GET sneha/conversations/{id}/` | None | Participant-only mode, status, peer public profile, coin payer, server times, end reason. For active voice, include current media connection metadata but not a long-lived credential. |
| `GET sneha/conversations/{id}/messages/?before=...` | Cursor | Participant-only ordered text history. Voice conversations return no messages. |
| `POST sneha/conversations/{id}/messages/` | `body`, `client_message_id` | Active text only. Atomically check sender's wallet, spend 1 coin, assign sequence, store message, and emit delivery event. Return message and balance. Retry with same client ID returns same result without a second charge. |
| `POST sneha/conversations/{id}/voice-credential/` | None | Participant-only, active/connecting voice only; return short-lived scoped credential and room ID. Never mint for a blocked or banned account. |
| `POST sneha/conversations/{id}/end/` | Optional reason | Participant only; idempotently end text or voice, stop future charges, release availability, notify peer. |
| `POST sneha/blocks/` | `user_id` | Create block idempotently; terminate mutual active request/conversation. |
| `GET sneha/blocks/` | None | User's blocked public profiles. |
| `DELETE sneha/blocks/{user_id}/` | None | Unblock; do not restore old requests. |
| `POST sneha/reports/` | `user_id`, optional `conversation_id`, `reason`, optional `description` | Validate relationship or visible profile, save report, return report ID. Do not auto-ban. |

Expose a staff-only report list/detail and suspension/ban action through Django admin or a protected admin API. The engineer can choose which, but it must support a real manual review workflow and audit actions. Publish these REST shapes in Origin's OpenAPI schema so the Flutter client can implement against them.

### Representative request and response

```http
POST /api/v1/sneha/requests/
Authorization: Bearer <access>
Content-Type: application/json

{"recipient_id":"usr_opaque","mode":"voice","client_request_id":"uuid-from-client"}
```

```json
{"id":"req_opaque","status":"pending","mode":"voice","initiator_id":"usr_self","recipient_id":"usr_opaque","expires_at":"2026-11-21T10:00:30Z"}
```

Use `201` for a newly created request, message, block, or report; `200` for successful reads, updates, actions, and idempotent retries. A successful accept returns the conversation, for example:

```json
{"id":"con_opaque","status":"connecting","mode":"voice","initiator_id":"usr_self","recipient":{"id":"usr_opaque","nickname":"Asha","avatar_id":"avatar_03","gender":"female","languages":["hi","en"],"online":true},"payer_id":"usr_self","accepted_at":"2026-11-21T10:00:10Z","connected_at":null,"ended_at":null,"end_reason":null}
```

Wallet and message responses use these fields, so the frontend can render balance and history without guessing:

```json
{"daily_balance":10,"welcome_balance":5,"total_balance":15,"next_grant_at":"2026-11-21T18:30:00Z","rates":{"text_send_coins":1,"voice_coins_per_30_seconds":1}}
```

```json
{"message":{"id":"msg_opaque","conversation_id":"con_opaque","sequence":1,"sender_id":"usr_self","body":"Hello","created_at":"2026-11-21T10:01:00Z"},"wallet":{"daily_balance":9,"welcome_balance":5,"total_balance":14,"next_grant_at":"2026-11-21T18:30:00Z"}}
```

## Real-time contract

Use an authenticated `wss://.../ws/sneha/` connection. Authenticate at handshake with a short-lived token or another secure method supported by the chosen stack; do not put a reusable JWT in a URL that may be logged. Heartbeat every 15 seconds while the app is foregrounded; expire presence after 30 seconds without one. Closing or backgrounding removes discovery availability immediately when observed. REST remains authoritative for all mutations; socket events inform the UI and may be replayed or missed. Each event has `event_id`, `type`, `occurred_at`, and `data`; on reconnect, the client calls `me/`, pending requests, active conversation, wallet, and message history to resync.

| Event | Recipient | Payload essentials |
| --- | --- | --- |
| `presence.changed` | Eligible browsing clients | Public user ID and online/available state; client refreshes discovery if eligibility changed. |
| `request.received` | Recipient | Request ID, mode, public initiator, expiry. |
| `request.updated` | Both request users | Request ID, final status, reason. |
| `conversation.started` | Both participants | Conversation ID, mode, peer public profile, payer user ID. |
| `message.created` | Both participants | Message ID, conversation ID, sequence, sender, body, timestamp. |
| `wallet.updated` | Wallet owner | Balances, next grant time. |
| `voice.state` | Both participants | Conversation ID, connecting/connected/disconnected/ended, server timestamp, remaining funded seconds for payer. |
| `conversation.ended` | Both participants | Conversation ID, reason, ended timestamp. |
| `account.suspended` | Affected user | Reason category; server then closes the socket. |

Events are advisory, not a replacement for access checks. A block or ban must prevent future events containing private conversation content. Rate limit requests, messages, and reconnects; bound message length and pending requests. Keep abuse thresholds configurable.

## State transitions and race handling

`Request: pending -> accepted | declined | cancelled | expired | unavailable`. Only the recipient accepts/declines; only the initiator cancels; expiry is server-controlled. Any terminal transition is final. `Conversation: connecting -> active -> ended` for voice; accepted text can become active immediately. A conversation ends on explicit end, block, ban, insufficient caller coins, or sustained media disconnection. Return the already-resolved state for an idempotent retry and `409 STATE_CONFLICT` for an incompatible transition.

Accept must lock both user/account rows in a stable order, check that both are still online, available, unblocked, and eligible, create exactly one conversation, mark the accepted request, and resolve other pending requests involving either user. Do not rely on a client-side cancellation loop. Expiry workers and accept requests must use the same transaction rules. Require a usable coin for a voice caller before acceptance; require a coin from a sender only when a text message is sent. A recipient with zero coins may accept a voice call.

## Wallet and call billing

Grant daily coins lazily and idempotently on wallet reads and billable actions; a scheduled job may also pregrant them. Compute grant date in `Asia/Kolkata`, store a unique `(user, grant_date, daily_grant)` ledger key, replace expired daily balance with the new daily amount, and never erase welcome coins. Apply daily coins before welcome coins as the provisional spending order. Lock wallet rows for grant/spend; balances must never go negative.

For text, message persistence and the debit are one database transaction. For voice, do not start billing during ringing. The media provider's authenticated join state should determine when both participants are connected. At connection start, debit 1 coin for interval 0 and permit up to 30 seconds of connected audio. At each 30-second boundary, debit 1 coin for the next interval or terminate the call. An interval that has begun is chargeable even if the caller ends early; refund only an interval reserved before a connection that never began. Each interval has a unique `(conversation, interval_number)` ledger reference. On worker retry or duplicate media event, never debit twice. Persist connected and ended timestamps and end reason. Stop media access when the server ends a call; do not trust the Flutter timer or a client's claim that a call ended.

Send a wallet update after every debit and a low balance voice warning when fewer than two coins remain. Return `next_grant_at` in UTC. Ten daily coins buy five minutes of voice or ten sent messages; the five welcome coins can supplement either. No coin is granted merely because the app was reinstalled.

## Safety and operations

Moderation is manual in the MVP. A report must include a reason from a controlled list (`harassment`, `sexual_content`, `threats`, `child_safety`, `spam`, `other`) plus optional description. A moderator can review the relevant conversation text and call metadata, then resolve, suspend, ban, or dismiss the report. Store who acted and when. No call audio is recorded, so voice reports rely on participant descriptions and metadata. Blocks prevent contact immediately even if staff have not reviewed a report.

Keep private Google identifiers out of public serializers. Store message text only in the conversation database and authorized report view; do not log bodies, ID tokens, or media credentials. Define a documented retention/deletion policy and access controls before production launch. The MVP chat UI has no delete-message button, but backend account/data handling still needs a product and privacy decision. Add metrics and alerts for request failures, socket connections, media join failures, ledger anomalies, report backlog, and ban actions without exposing message content.

Enforce suspension and bans on every authenticated HTTP request, WebSocket handshake, and media credential request; an already issued JWT must not bypass the account status check. On ban, close active sockets and revoke active media access where the provider supports it.

## Delivery order and definition of done

1. **Identity and profile:** mobile Google token exchange verified, Sneha profile model/API, unique nicknames, private/public serializers, OpenAPI examples.
2. **Wallet and discovery:** idempotent grants, ledger, presence, eligibility filters, block rules, and pagination.
3. **Requests and text:** real-time transport, atomic accept/decline/cancel/expiry, messages, history, idempotent debit, reconnect recovery.
4. **Voice:** media provider choice and credentials, join/leave integration, authoritative 30-second billing, exhaustion and disconnection handling.
5. **Moderation and launch readiness:** reports, staff queue, suspension/ban, audit log, load/race tests, privacy/retention configuration, release controls.

The backend handoff is done when migrations, documented API schemas, an environment setup guide, and automated tests cover: repeated Google sign-in; unique nickname conflict; online expiry; gender/language/block filtering; two concurrent accepts involving the same person; expiry versus accept; duplicate message retries; grant rollover across India midnight; simultaneous wallet spends; duplicate call interval events; call ending at zero balance; forbidden access to another user's history; and immediate ban/block enforcement. Provide a staging backend and sample accounts so frontend work can integrate each milestone as it lands.

## Decisions to return to the product owner

These do not prevent building the foundational backend, but they must be closed before release:

1. **Google Play and age access:** Google Play policy requires apps connecting strangers anonymously or spontaneously to block minors. The requested all-ages onboarding warning conflicts with that release path. Confirm 18+ Google Play launch or a different distribution strategy. See [Google Play policy](https://support.google.com/googleplay/android-developer/answer/16302250).
2. **Coin defaults:** approve 10 daily and 5 welcome coins; confirm daily-before-welcome spending.
3. **Request defaults:** approve 30-second expiry and competing-request resolution.
4. **Data governance:** approve text retention duration, account deletion/data request process, moderator access policy, and response time for urgent reports.
5. **Voice provider:** engineer to recommend a provider/architecture with expected cost and latency before implementing media integration.
6. **India scope:** confirm whether India-only means Play Store country availability or a server-enforced access rule. No location data or geolocation check is specified for the MVP.
