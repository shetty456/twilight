# Sneha Module 04 — Direct text chat backend handoff

## Confirmed HTTP integration (December 2026)

Origin now implements the proposed direct conversation, conversation list/detail, paginated history, idempotent send and read routes below. The frontend's `OriginChatRepository` calls them by default with the shared authenticated Dio client. The wire field for the participant is `nickname`. An ineligible/deleted participant can be null and the conversation becomes restricted. The backend supports a 2,000 Unicode-code-point text limit, `429 rate_limited` with `Retry-After: 60`, signed cursors expiring after 15 minutes, and database uniqueness for direct pairs and client IDs. See the authoritative backend contract at `origin/docs/sneha-chat-api.md`.

Origin now provides `GET sneha/chat/events/` as a bearer-authenticated SSE stream. The frontend opens it with fetch on web and an HTTP stream on native platforms, parses `message.created`, `conversation.updated`, and `messages.read`, deduplicates by sequence, and sends the signed event ID as a reconnect cursor. A stale cursor or `resync` triggers a snapshot refresh. `reauthenticate` reconnects through the shared JWT refresh interceptor. The existing five-second HTTP polling remains as a fallback and to reconcile snapshots. Backgrounding closes the stream and polling; resuming reconnects and refreshes. No push delivery is available while the app is offline.

The rest of this file is the original proposal. Confirmed HTTP details above and the backend contract take precedence over proposal wording.

## Integration status

The HTTP routes and SSE stream above are implemented. The remaining sections preserve the original proposed contract for reference; the confirmed backend contract at `origin/docs/sneha-chat-api.md` is authoritative. A development-only mock implements the same `ChatRepository` interface and persists sample history, drafts and pending sends locally.

Please confirm conversation/message routes, field names, pagination, limits, and the authenticated real-time transport before a real adapter is enabled. The backend is responsible for persistence, authorization, uniqueness, visibility, unread counts and receipts. The frontend is responsible for drafts, transient sending/failed states, idempotency identifiers, and rendering only confirmed events as received/read.

## Proposed models

Conversation:
```json
{"id":"conversation-123","participant":{"user_id":"user-456","nickname":"Sky","avatar_id":"😊","bio":"Books and music"},"last_message":{"id":"message-789","client_id":"58e4ad83e4d847cb90bf5dbf53777d71","conversation_id":"conversation-123","sender_id":"user-456","text":"Hello","created_at":"2026-12-13T10:00:00Z","read_at":null},"unread_count":1,"last_activity":"2026-12-13T10:00:00Z","restricted":false}
```
The participant reuses the existing **public** profile contract. Never include phone, email, date of birth or authentication fields. The frontend maps nickname to displayName. `last_message` may be null in a newly created conversation. Server-generated UTC timestamps are authoritative. Message text is plain text. The frontend currently proposes a maximum of 2,000 characters; confirm the exact Unicode length rule and server limit.

Message data has `id`, `client_id`, `conversation_id`, `sender_id`, `text`, `created_at`, and nullable `read_at`. Local `sending`, `sent`, `read`, and `failed` display states are held separately. The frontend generates one 128-bit client ID for each send intent and reuses it for every retry, including after restart.

## Proposed HTTP contracts

All routes require the existing bearer access token. Refresh through the existing shared Origin JWT service. Paths below are relative to `/api/v1/` and are not assumed to exist.

| Capability | Proposed request | Success | Authorization and errors |
| --- | --- | --- | --- |
| Get/create direct conversation | `POST sneha/conversations/direct/` with `{"participant_id":"user-456"}` | `200` existing or `201` created conversation | Eligible authenticated user; target eligible/visible; prevent self-chat; `400`, `403 communication_restricted`, `404 user_not_found`, `401` |
| List conversations | `GET sneha/conversations/?limit=20&cursor=...` | `200 {"results":[conversation],"next_cursor":null}` | Caller is participant of every result; latest activity descending with unique ID tie-breaker; `400 invalid_cursor`, `401` |
| Conversation detail | `GET sneha/conversations/conversation-123/` | `200` conversation | Participant only; `404` inaccessible/absent, `401` |
| History | `GET sneha/conversations/conversation-123/messages/?limit=20&before=...` | `200 {"results":[message],"next_cursor":null}` | Participant only; newest first; opaque cursor with stable `(created_at,id)` ordering; `400 invalid_cursor`, `401`, `404` |
| Send | `POST sneha/conversations/conversation-123/messages/` with `{"client_id":"58e4ad83e4d847cb90bf5dbf53777d71","text":"Hello"}` | `201` accepted message; `200` same message for idempotent replay | Eligible participant, conversation writable; `400 invalid_message`, `403 communication_restricted`, `404`, `409 idempotency_conflict`, `429 rate_limited`, `401` |
| Read receipt | `POST sneha/conversations/conversation-123/read/` with `{"through_message_id":"message-789"}` | `200 {"conversation":conversation,"read_at":"2026-12-13T10:01:00Z"}` | Participant only; through-message belongs to this conversation; monotonic/idempotent read watermark; `400 invalid_message`, `401`, `404` |

Empty list/history: `{"results":[],"next_cursor":null}`. Default page size 20 is proposed; confirm maximum size, cursor expiry and recovery. The client merges older pages by server ID/client ID and does not replace newer loaded history. Public profile navigation continues to use confirmed `GET sneha/profiles/<user_id>/`.

## Backend invariants

- Exactly one direct conversation per unordered pair of user IDs; enforce with a database constraint and race-safe create-or-get transaction.
- Exactly one accepted message per `(conversation_id, sender_id, client_id)`; retries return the original ID/timestamps. A reused client ID with changed text must fail with `409 idempotency_conflict`.
- Never trust sender ID, unread count, eligibility, or read state from a client body. Sender is the authenticated principal.
- Only participants may read history, send, subscribe, or acknowledge receipts. Enforce account/profile eligibility and existing restrictions/block rules on every write and subscription.
- Reject blank/whitespace-only messages, messages above the agreed length and forbidden payload types. The MVP sends plain text only.
- Apply server-side rate limits and document per-account/per-conversation limits, `Retry-After`, and whether a failure is retryable. The frontend retains failures and permits explicit retry with the original client ID.
- Unread counts must include only unread messages from the other participant. A mark-read operation must be monotonic and acknowledge only messages through the visible boundary; it must not read future messages.
- Define conversation/history visibility when an account is deleted or becomes blocked, and what message retention policy applies.

Error example:
```json
{"code":"communication_restricted","detail":"You can no longer message this user."}
```
Also confirm: `token_not_valid` (401), `invalid_cursor` (400), `invalid_message` (400), `idempotency_conflict` (409), `rate_limited` (429), and a safe 5xx envelope. Preserve text on timeout or ambiguous send results; the same client ID must reconcile a response lost after server acceptance.

## Original real-time transport proposal (superseded by confirmed SSE contract)

Provide a per-user authenticated connection carrying events for all their conversations, so unread counts update while Chats is closed. Confirm WebSocket versus SSE, connection URL, browser-compatible authentication, access-token refresh, session revocation and origin validation. Do not put long-lived bearer credentials in logged URLs; if short-lived socket tickets are required, specify their issuing endpoint and expiry. No socket is implemented against an assumed protocol.

Proposed event envelope: `{"event_id":"event-1","sequence":42,"type":"message.created","data":{...}}`.

Required payloads:

- `message.created`: `{"message":message,"conversation":conversation}`. Include the same client ID as HTTP acceptance so optimistic and echoed messages merge. Define whether the sender also receives the event.
- `conversation.updated` (also creation): `{"conversation":conversation}` with authoritative preview, last activity, unread count and restricted state.
- `messages.read`: `{"conversation_id":"conversation-123","reader_id":"user-456","message_ids":["message-789"],"read_at":"2026-12-13T10:01:00Z"}`. If using a read watermark instead of IDs, specify its ordering and how the adapter resolves loaded messages.
- `conversation.restricted`: `{"conversation":conversation,"reason":"communication_restricted"}`. The supplied snapshot must set restricted true; future sends must also fail server-side.

Confirm event ordering, replay cursor lifetime, duplicate delivery guarantees, subscription acknowledgements, maximum subscriptions and disconnect/error codes. On reconnect, authenticate, subscribe, then fetch authoritative conversation snapshots and newer history. Support event replay by cursor if available; if the cursor expires, return a resync signal. The adapter must order/deduplicate sequences before delivering typed events to the controller. The current mock emits ordered events; it does not prove server event semantics.

The frontend reconnects with capped exponential backoff, refreshes conversations, and fills missed visible history until it reaches an already loaded message. It cancels subscriptions/retry timers on background or disposal and reconnects on resume. Read requests occur only while the chat route is visible, the app is foregrounded, and the user is at the newest messages. Opening a public profile covers the chat and stops read acknowledgements. Users reading older history keep their position and get a new-message indicator.

## Presence and audio

Presence is still unavailable in the confirmed backend. No online/offline status is inferred or fabricated. The audio button remains a placeholder. No audio, attachments, group chat, reactions, editing/deletion, typing or push notifications are part of this module.

## Development fixtures and verification

Enable mock chat only with `APP_ENV=development`, a non-release build, and `SNEHA_CHAT_MOCK=true`. Optionally set `SNEHA_DISCOVERY_MOCK=true` for the three sample People profiles. `SNEHA_CHAT_MOCK_EMPTY=true` seeds an empty history for a fresh account/browser store. Existing persisted history is retained. Production and release builds always use the unavailable repository until the backend adapter is confirmed.

The mock starts with one conversation and 28 messages for pagination. The chat overflow menu in development can receive a sample message, simulate a receipt, fail the next send, disconnect/reconnect, and restrict a conversation. Sample history, drafts and the outbox use account-scoped local storage; they do not represent communication between devices. A fresh mock repository reads its persisted history. Test fixtures can seed an empty store and inject write failures.

Verified using automated mock tests: direct-conversation reuse, client-ID idempotency, local history persistence, failed-send restoration and retry, read receipts, unread visibility rules, pagination, missed-message catch-up, automatic reconnect, empty conversations, restrictions, storage failure recovery, whitespace validation, and no scroll jump while reading older history.

**Still requires the real backend and two test accounts/devices:** delivery latency, real-time authentication and ordering, persistent server history, cross-device receipts/unread counts, server uniqueness under concurrent requests, real network disconnect/timeout recovery, rate limits, and authorization/block enforcement. Before enabling production, confirm the real adapter and production local draft/outbox storage policy; current persistence is for development mock data.

Example mock launch from `apps/sneha`:
```sh
fvm flutter run -d chrome --web-port=3000 --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://localhost:8000/api/v1/ --dart-define=SNEHA_CHAT_MOCK=true --dart-define=SNEHA_DISCOVERY_MOCK=true
```
