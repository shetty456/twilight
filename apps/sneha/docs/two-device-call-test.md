# Test Sneha audio calls on two phones

The production Railway API keeps calls disabled until its public TURN relay and ICE configuration are deployed. Start against local Origin on one Wi-Fi network; then test across different networks against the release candidate. See `origin/docs/sneha-call-local-test.md` in the sibling backend checkout for backend setup.

1. Run Origin locally with `SNEHA_CALLS_ENABLED=true`, the reconciler, migrations, and two eligible test accounts. Keep the local database separate from production. Confirm `http://<LAN-IP>:8000/health/` opens on both phones.
2. Connect both phones and the development computer to the same Wi-Fi. Enable developer mode and attach both devices to Flutter. Find IDs with `fvm flutter devices`.
3. Run Sneha on each device from a separate terminal, replacing `<DEVICE-ID>` and `<LAN-IP>`:

   ```sh
   cd apps/sneha
   fvm flutter run -d <DEVICE-ID> \
     --dart-define=APP_ENV=development \
     --dart-define=API_BASE_URL=http://<LAN-IP>:8000/api/v1/ \
     --dart-define=SNEHA_CALL_LIVE=true
   ```

4. Sign in as different eligible users. Call from People, a public profile, or chat. Accept on the other phone; verify audio in both directions, mute, speaker/earpiece, cancel, decline, timeout, busy response, end, reconnection, and microphone release. Test while switching Sneha tabs and when backgrounding the app. The app ends an active call on backgrounding in this MVP.
5. Keep `SNEHA_CALL_MOCK` unset. Its simulation transmits no audio. Keep `SNEHA_CALL_LIVE` unset for production builds until the backend release gate is complete; then explicitly set it for the release build. Stop the local backend and reset its feature flag after testing.
6. Once Origin provisions the public TURN relay, put one device on Wi-Fi and the other on mobile data. Verify two-way audio and reconnection. Repeat with `--dart-define=SNEHA_CALL_RELAY_ONLY=true` in a development build. This forces relay candidates and confirms TURN works. Inspect the selected candidate pair on both devices; a direct candidate does not prove relay fallback. Never log SDP, TURN credentials, JWTs, or private ICE addresses in release builds.

If both phones show connected but audio is absent, collect Flutter logs from both phones and Origin logs for the call ID. Check microphone permission, offer/answer and ICE SSE events, and the peer connection state. Empty ICE server configuration is for same-network testing only; test other networks after TURN is deployed.
