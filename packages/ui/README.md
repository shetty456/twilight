# Shared UI

`ui` contains presentation building blocks that can be used by any Twilight app. Import `package:ui/ui.dart`. Keep product names, routes, network calls, and feature-specific widgets in the app that owns them.

## Theme

Each app can supply its brand color and font family while using the same component styling:

```dart
const design = AppThemeConfig(
  primaryColor: Color(0xFF006B5E),
  fontFamily: 'MyAppFont',
);

MaterialApp(
  theme: AppTheme.light(config: design),
  darkTheme: AppTheme.dark(config: design),
  home: const HomePage(),
);
```

The existing `AppTheme.light(primaryColor: ...)` API remains available. The shared theme supplies charcoal dark surfaces, a matching light surface palette, and common button and field geometry. Apps can supply their brand color and font, and can override a control only for a deliberate product-specific need. Shared widgets read colors and text styles from `Theme.of(context)`; apps should prefer the theme's `ColorScheme` over fixed colors.

## Components

| Group | Public APIs |
| --- | --- |
| Actions | `AppButton`, `AppButtonVariant` |
| Authentication | `AppPhoneSignInScreen`, `AppGoogleSignInScreen`, `AppAuthShell`, `AppAuthLegal` |
| Forms | `AppTextField`, `AppTextArea`, `AppDropdown`, `AppCheckbox`, `AppRadio`, `AppSwitch` |
| Content | `AppCard`, `AppChip`, `AppBadge`, `AppDivider` |
| States | `LoadingWidget`, `AppEmptyState`, `AppErrorState` |
| Loading layouts | `AppSkeleton`, `AppSkeletonList`, `AppSkeletonCard`, `AppSkeletonGrid` |
| Feedback | `AppMessageBox`, `AppMessageKind`, `AppSnackbar`, `AppConfirmationSheet` |
| Sheets | `AppBottomSheet`, `AppDragHandle` |
| Operations | `AsyncAppButton`, `AppProgress`, `AppLoadingOverlay`, `AppOfflineBanner`, `AppAvatar` |

For form validation, place `AppTextField` or `AppDropdown` inside a `Form` and pass a `validator`. Provide all user-facing copy at the call site so each app can localize it.

Use the shared authentication screens for phone OTP and Google sign-in. Pass an app icon, title, subtitle, legal-link callbacks, and repository actions. Phone screens can select a plain or four-box OTP input and an optional resend cooldown. Keep provider wiring and post-sign-in navigation in the app; add new presentation variants to the shared screen API instead of copying a screen.

`AppSkeleton(isLoading: true, child: yourScreen)` turns an existing layout into a shimmer skeleton. For lists, provide sample items while loading or use `AppSkeletonList`, because an empty list has no widgets to transform. The shared UI package uses `skeletonizer` for this effect.
`AppSkeletonCard` and `AppSkeletonGrid` provide ready-made placeholders when a screen cannot render its real layout without data.

Use `AppBottomSheet.show(context, builder: ...)` for app-specific sheet content. It handles keyboard insets, scrolling, height, safe area, and the drag handle. `AppConfirmationSheet.show` uses the same shell for decisions and accepts optional warning text and extra content.

Build product-specific card content inside `AppCard` rather than creating another `Card` plus padding and tap handling. `AppCard` supports `padding`, `margin`, and `onTap`; the shared theme supplies its surface and corner shape.

Use `AsyncAppButton` for actions that return a `Future`; it disables itself until the action completes. `AppLoadingOverlay` blocks a screen during a longer operation. `AppOfflineBanner` receives connection state from the app or network package. `AppAvatar` displays an initial or icon when the image URL is absent or fails to load.
