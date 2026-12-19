# Sneha

Authentication-only MVP. See [backend auth requirements](docs/backend-auth-requirements.md).

Run against local Origin: `make run-sneha-local PLATFORM=android` for Android emulator, or `make run-sneha-local` for iOS simulator.

Profile backend proposal: [backend profile requirements](docs/backend-profile-requirements.md).

People & Discovery uses real registered users by default. Three sample users require the explicit development flag `SNEHA_DISCOVERY_MOCK=true`; release and production builds always use the backend. See [discovery backend requirements](docs/backend-discovery-requirements.md). The confirmed public-profile endpoint is reused by the injectable Origin adapter.

## Direct text chat

The chat UI is implemented behind `ChatRepository`. The confirmed Origin HTTP chat routes are active by default. Conversations, messages, sends and read acknowledgements persist on the backend. An authenticated SSE stream delivers message, conversation and read-receipt events while the app is foregrounded. Five-second HTTP snapshot polling remains a fallback.

Run `make run-sneha-chat-preview` from the monorepo root to enable sample People and persistent mock chat on localhost:3000. Sign in and complete your profile using the local backend first. The development chat menu can simulate incoming messages, receipts, send failures, disconnects and restrictions. Production/release builds cannot enable these mocks. Normal `make run-sneha-web` uses real chat. Test live delivery with two real accounts in separate browser profiles; no push delivery occurs while a browser is closed.

See [chat backend requirements](docs/backend-chat-requirements.md) for proposed routes, event schemas, authorization, idempotency, reconnection and the checks that still require two real test accounts.
