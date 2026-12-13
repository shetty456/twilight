# Sneha

Authentication-only MVP. See [backend auth requirements](docs/backend-auth-requirements.md).

Run against local Origin: `make run-sneha-local PLATFORM=android` for Android emulator, or `make run-sneha-local` for iOS simulator.

Profile backend proposal: [backend profile requirements](docs/backend-profile-requirements.md).

People & Discovery uses real registered users by default. Three sample users require the explicit development flag `SNEHA_DISCOVERY_MOCK=true`; release and production builds always use the backend. See [discovery backend requirements](docs/backend-discovery-requirements.md). The confirmed public-profile endpoint is reused by the injectable Origin adapter.
