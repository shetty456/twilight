# Shared UI rule

- Use `packages/ui` for reusable buttons, fields, cards, feedback, and layout controls across Twilight apps. Check its public exports before building a local equivalent.
- Put reusable shape, padding, height, color-role, and interaction-state rules in `packages/ui`. Apps supply brand colors, fonts, content, and product-specific behavior through their themes and composition.
- A local wrapper may arrange app-specific content inside `AppCard` or another shared control. Do not duplicate the shared control's surface, border radius, padding behavior, or tap behavior in that wrapper.
- If a shared component lacks a needed general capability, extend its public API and add a focused shared test. Use a local override only when the need is truly product-specific, and document the reason at the call site.
- Keep the shared light and dark neutral surfaces in `AppColors`; avoid copying those color values into individual apps.
- Use `AppPhoneSignInScreen` and `AppGoogleSignInScreen` for app authentication UI. Apps pass identity, copy, legal actions, and auth callbacks; shared screens own common form and transition behavior. Put common Origin OTP request and token handling in `packages/network`, leaving app session state and navigation in the app.
