# Sneha authentication: backend handoff

Sneha uses the existing Origin authentication integration in `packages/network`. No Sneha-specific auth endpoints are requested.

## Reusable capabilities and current contracts

| Purpose | Request | Expected response |
| --- | --- | --- |
| Request phone OTP | `POST auth/otp/phone/request/` with `{"phone":"+91..."}` | Success; optional `dev_otp` or `otp` four-digit string in development |
| Verify phone OTP | `POST auth/otp/phone/verify/` with `{"phone":"+91...","otp":"1234"}` | `{"access":"JWT","refresh":"JWT"}` |
| Google sign-in | `POST auth/google/token/` with `{"id_token":"Google ID token"}` | `{"access":"JWT","refresh":"JWT"}` |
| Refresh | `POST auth/jwt/refresh/` with `{"refresh":"JWT"}` | Rotated `{"access":"JWT","refresh":"JWT"}` |

The client sends `Authorization: Bearer <access>` for protected requests. The shared interceptor retries a 401 once after refresh and clears tokens when refresh returns 400 or 401. Both JWTs should carry `exp`; Sneha checks refresh expiry during startup. Tokens are stored in the shared secure token store under a Sneha-specific key. Logout currently clears local tokens; there is no Origin logout contract in the shared integration.

## Backend confirmation or missing functionality

- Confirm all four existing Origin routes are enabled for the Sneha client and that the phone/Google responses use the models above.
- Confirm the OTP format, validity window, resend cooldown, throttling, and whether the development OTP is exposed on the local backend. The shared screen currently expects four digits and uses a 30-second resend cooldown.
- Confirm the status codes and response body for invalid/expired OTP, rate limiting, invalid Google ID token, expired/invalid refresh token, and unavailable service. The shared error mapper displays `detail` or the first response value for client errors, and generic text for server errors. Suggested semantic mapping to confirm: 400 invalid input/code, 401 invalid credentials/refresh, 429 throttled, 5xx service failure; these are not assumed contracts.
- Confirm whether server-side token revocation is required for logout. There is no shared logout API today.
- Provide app-specific Google OAuth registration for `com.twilight.sneha` (Android signing SHA fingerprints and iOS client setup) and the server client ID. Google sign-in is hidden without the server client ID.
- Provide Terms of Service and Privacy Policy HTTPS URLs. The legal links are rendered but require these URLs to open destinations.
- Production phone sign-in is disabled until the SMS provider is configured, matching the existing apps' behavior. Enable it only after delivery, abuse controls, and error responses are confirmed.

## Build-time configuration

`APP_ENV=development|production`; `API_BASE_URL` is an absolute API root ending in `/api/v1/` (production requires HTTPS); `GOOGLE_SERVER_CLIENT_ID`; `GOOGLE_IOS_CLIENT_ID` for iOS; `SNEHA_TERMS_URL`; `SNEHA_PRIVACY_URL`. For the Android emulator, the host backend at localhost:8000 is reached through `http://10.0.2.2:8000/api/v1/`; iOS simulator uses `http://localhost:8000/api/v1/`.
