import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_button.dart';
import 'app_feedback.dart';
import 'app_text_field.dart';

enum AppOtpStyle { field, boxes }

typedef AppRequestCode = Future<String?> Function(String phone);
typedef AppVerifyCode = Future<void> Function(String phone, String code);

/// Shared entry point for choosing an available sign-in method.
class AppAuthMethodScreen extends StatefulWidget {
  const AppAuthMethodScreen({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onGoogleTap,
    this.onPhoneTap,
    this.showPhoneSignIn = true,
    this.phoneUnavailableMessage,
    this.legalPrefix,
    this.onTermsTap,
    this.onPrivacyTap,
  });

  final Widget icon;
  final String title;
  final String subtitle;
  final Future<void> Function()? onGoogleTap;
  final VoidCallback? onPhoneTap;

  /// Whether to display the phone option and its availability text.
  final bool showPhoneSignIn;
  final String? phoneUnavailableMessage;
  final String? legalPrefix;
  final VoidCallback? onTermsTap;
  final VoidCallback? onPrivacyTap;

  @override
  State<AppAuthMethodScreen> createState() => _AppAuthMethodScreenState();
}

class _AppAuthMethodScreenState extends State<AppAuthMethodScreen> {
  bool _googleBusy = false;
  String? _googleError;

  Future<void> _signInWithGoogle() async {
    final action = widget.onGoogleTap;
    if (_googleBusy || action == null) return;
    setState(() {
      _googleBusy = true;
      _googleError = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted)
        setState(
          () =>
              _googleError = 'Could not sign in with Google. Please try again.',
        );
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppAuthShell(
    icon: widget.icon,
    title: widget.title,
    subtitle: widget.subtitle,
    centered: false,
    footer:
        widget.onTermsTap == null && widget.onPrivacyTap == null
            ? null
            : AppAuthLegal(
              onTermsTap: widget.onTermsTap,
              onPrivacyTap: widget.onPrivacyTap,
              prefix: widget.legalPrefix ?? 'Read our ',
            ),
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton(
          label: 'Continue with Google',
          key: const ValueKey('auth-google-choice'),
          onPressed: widget.onGoogleTap == null ? null : _signInWithGoogle,
          isLoading: _googleBusy,
          expanded: true,
        ),
        if (_googleError != null) ...[
          const SizedBox(height: 8),
          Text(
            _googleError!,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (widget.showPhoneSignIn) ...[
          const SizedBox(height: 12),
          AppButton(
            key: const ValueKey('phone-sign-in-choice'),
            onPressed: widget.onPhoneTap,
            variant: AppButtonVariant.secondary,
            icon: Icons.phone_outlined,
            label: 'Continue with phone',
            expanded: true,
          ),
          if (widget.phoneUnavailableMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              widget.phoneUnavailableMessage!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ],
    ),
  );
}

/// Shared auth layout. Product identity and authentication actions come from the app.
class AppAuthShell extends StatelessWidget {
  const AppAuthShell({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.body,
    this.footer,
    this.centered = false,
  });

  final Widget icon;
  final String title;
  final String subtitle;
  final Widget body;
  final Widget? footer;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight <= 760;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          compact ? 24 : 32,
                          compact ? 20 : 36,
                          compact ? 24 : 32,
                          compact ? 24 : 36,
                        ),
                        child: Column(
                          crossAxisAlignment:
                              centered
                                  ? CrossAxisAlignment.center
                                  : CrossAxisAlignment.stretch,
                          children: [
                            if (!compact && !centered)
                              const SizedBox(height: 36),
                            Align(
                              alignment:
                                  centered
                                      ? Alignment.center
                                      : Alignment.centerLeft,
                              child: icon,
                            ),
                            SizedBox(
                              height:
                                  compact
                                      ? 32
                                      : centered
                                      ? 36
                                      : 72,
                            ),
                            Text(
                              title,
                              textAlign:
                                  centered ? TextAlign.center : TextAlign.start,
                              style: theme.textTheme.headlineLarge?.copyWith(
                                fontSize: centered ? 32 : 38,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              subtitle,
                              textAlign:
                                  centered ? TextAlign.center : TextAlign.start,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            SizedBox(height: compact ? 24 : 44),
                            if (centered) const Spacer(),
                            body,
                            if (footer != null) ...[
                              if (!centered) const Spacer(),
                              const SizedBox(height: 24),
                              footer!,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class AppAuthLegal extends StatefulWidget {
  const AppAuthLegal({
    super.key,
    this.onTermsTap,
    this.onPrivacyTap,
    this.prefix = 'Read our ',
  });

  final VoidCallback? onTermsTap;
  final VoidCallback? onPrivacyTap;
  final String prefix;

  @override
  State<AppAuthLegal> createState() => _AppAuthLegalState();
}

class _AppAuthLegalState extends State<AppAuthLegal> {
  late final TapGestureRecognizer _terms =
      TapGestureRecognizer()..onTap = () => widget.onTermsTap?.call();
  late final TapGestureRecognizer _privacy =
      TapGestureRecognizer()..onTap = () => widget.onPrivacyTap?.call();

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text.rich(
      TextSpan(
        text: widget.prefix,
        children: [
          TextSpan(
            text: 'Terms of Service',
            style: TextStyle(color: theme.colorScheme.primary),
            recognizer: _terms,
          ),
          const TextSpan(text: ' and '),
          TextSpan(
            text: 'Privacy Policy',
            style: TextStyle(color: theme.colorScheme.primary),
            recognizer: _privacy,
          ),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: TextAlign.center,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        height: 1.6,
      ),
    );
  }
}

/// Phone and OTP steps with app supplied network actions.
class AppPhoneSignInScreen extends StatefulWidget {
  const AppPhoneSignInScreen({
    super.key,
    required this.icon,
    required this.title,
    required this.onRequestCode,
    required this.onVerifyCode,
    this.phoneSubtitle = 'Enter your phone number to continue.',
    this.phoneHeading,
    this.codeHeading,
    this.codeActionLabel,
    this.phoneLabel = 'Phone number (include country code)',
    this.phoneHint = '+91 98765 43210',
    this.initialPhone = '',
    this.defaultCountryCode,
    this.phoneValidationMessage = 'Include a country code, for example +91…',
    this.codeStyle = AppOtpStyle.field,
    this.otpActiveColor,
    this.resendCooldown,
    this.developmentCodeLabel = 'Local test code',
    this.startupError,
    this.errorMessageFor,
    this.onTermsTap,
    this.onPrivacyTap,
  });

  final Widget icon;
  final String title;
  final String phoneSubtitle;
  final String? phoneHeading;
  final String? codeHeading;
  final String? codeActionLabel;
  final String phoneLabel;
  final String phoneHint;
  final String initialPhone;
  final String? defaultCountryCode;
  final String phoneValidationMessage;
  final AppOtpStyle codeStyle;
  final Color? otpActiveColor;
  final Duration? resendCooldown;
  final String developmentCodeLabel;
  final String? startupError;
  final String Function(Object error, {required bool verifying})?
  errorMessageFor;
  final AppRequestCode onRequestCode;
  final AppVerifyCode onVerifyCode;
  final VoidCallback? onTermsTap;
  final VoidCallback? onPrivacyTap;

  @override
  State<AppPhoneSignInScreen> createState() => _AppPhoneSignInScreenState();
}

class _AppPhoneSignInScreenState extends State<AppPhoneSignInScreen> {
  late final TextEditingController _phone = TextEditingController(
    text: widget.initialPhone,
  );
  final TextEditingController _code = TextEditingController();
  final FocusNode _codeFocus = FocusNode();
  Timer? _resendTimer;
  int _resendSeconds = 0;
  bool _busy = false;
  String? _submittedPhone;
  String? _developmentCode;
  String? _phoneError;
  String? _error;
  String? _status;

  @override
  void initState() {
    super.initState();
    _codeFocus.addListener(_refreshCodeBoxes);
  }

  void _refreshCodeBoxes() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phone.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  String get _normalizedPhone {
    final value = _phone.text.trim();
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (value.startsWith('+')) return '+$digits';
    final prefix = widget.defaultCountryCode;
    return prefix == null
        ? value.replaceAll(RegExp(r'[^\d+]'), '')
        : '$prefix$digits';
  }

  void _startCooldown() {
    final duration = widget.resendCooldown;
    if (duration == null) return;
    _resendTimer?.cancel();
    _resendSeconds = duration.inSeconds;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _resendSeconds--;
        if (_resendSeconds <= 0) timer.cancel();
      });
    });
  }

  Future<void> _sendCode({bool resend = false}) async {
    if (_busy || (resend && _resendSeconds > 0)) return;
    final phone = resend ? _submittedPhone : _normalizedPhone;
    if (phone == null || !RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
      setState(() {
        _phoneError = widget.phoneValidationMessage;
        _error = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _phoneError = null;
    });
    try {
      final code = await widget.onRequestCode(phone);
      if (!mounted) return;
      setState(() {
        _submittedPhone = phone;
        _developmentCode = code;
        _status = '${resend ? 'New code' : 'Code'} sent to $phone';
        _code.clear();
        _startCooldown();
      });
    } catch (error) {
      if (mounted) setState(() => _error = _message(error, verifying: false));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    final phone = _submittedPhone;
    if (_busy || phone == null) return;
    if (!RegExp(r'^\d{4}$').hasMatch(_code.text.trim())) {
      setState(() => _error = 'Enter the 4-digit code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onVerifyCode(phone, _code.text.trim());
    } catch (error) {
      if (mounted) setState(() => _error = _message(error, verifying: true));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _message(Object error, {required bool verifying}) =>
      widget.errorMessageFor?.call(error, verifying: verifying) ??
      error.toString().replaceFirst(RegExp(r'^[^:]+: '), '');

  void _changePhone() {
    _resendTimer?.cancel();
    _codeFocus.unfocus();
    setState(() {
      _submittedPhone = null;
      _resendSeconds = 0;
      _status = null;
      _code.clear();
      _error = null;
      _phoneError = null;
      _developmentCode = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final codeSent = _submittedPhone != null;
    final scheme = Theme.of(context).colorScheme;
    return AppAuthShell(
      icon: widget.icon,
      title:
          codeSent
              ? widget.codeHeading ?? widget.title
              : widget.phoneHeading ?? widget.title,
      subtitle:
          codeSent
              ? widget.codeHeading == null
                  ? 'Enter the code sent to $_submittedPhone.'
                  : _status ?? 'Code sent to $_submittedPhone'
              : widget.phoneSubtitle,
      footer:
          widget.onTermsTap == null && widget.onPrivacyTap == null
              ? null
              : AppAuthLegal(
                onTermsTap: widget.onTermsTap,
                onPrivacyTap: widget.onPrivacyTap,
              ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!codeSent) ...[
            Text(
              widget.phoneLabel,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: scheme.onSurface),
            ),
            const SizedBox(height: 10),
            AppTextField(
              controller: _phone,
              hint: widget.phoneHint,
              errorText: _phoneError,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[+\d\s()\-]')),
              ],
              autofillHints: const [AutofillHints.telephoneNumber],
              onSubmitted: (_) => _sendCode(),
              onChanged: (_) {
                if (_phoneError != null || _error != null) {
                  setState(() {
                    _phoneError = null;
                    _error = null;
                  });
                }
              },
            ),
          ] else ...[
            if (widget.codeHeading != null) ...[
              TextButton.icon(
                onPressed: _busy ? null : _changePhone,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Change number'),
              ),
            ],
            widget.codeStyle == AppOtpStyle.boxes
                ? _buildCodeBoxes(scheme)
                : AppTextField(
                  controller: _code,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  autofillHints: const [AutofillHints.oneTimeCode],
                  label: '4-digit code',
                  onSubmitted: (_) => _verify(),
                ),
          ],
          if (_developmentCode != null) ...[
            const SizedBox(height: 8),
            Text('${widget.developmentCodeLabel}: $_developmentCode'),
          ],
          if (_error != null || widget.startupError != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: AppMessageBox(
                message: _error ?? widget.startupError!,
                kind: AppMessageKind.error,
              ),
            ),
          ],
          const SizedBox(height: 20),
          AppButton(
            label:
                codeSent
                    ? widget.codeHeading == null
                        ? 'Continue'
                        : widget.codeActionLabel ?? 'Verify code'
                    : widget.phoneHeading == null
                    ? 'Continue'
                    : 'Send code',
            onPressed:
                _busy
                    ? null
                    : codeSent
                    ? _verify
                    : () => _sendCode(),
            isLoading: _busy,
            expanded: true,
          ),
          if (codeSent && widget.codeHeading == null)
            TextButton(
              onPressed: _busy ? null : _changePhone,
              child: const Text('Use another number'),
            ),
          if (codeSent && widget.resendCooldown != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed:
                  _busy || _resendSeconds > 0
                      ? null
                      : () => _sendCode(resend: true),
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(
                _resendSeconds > 0
                    ? 'Resend in ${_resendSeconds}s'
                    : 'Resend code',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCodeBoxes(ColorScheme scheme) {
    final code = _code.text;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: SizedBox(
        height: 64,
        child: Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                label: '4-digit verification code',
                child: TextField(
                  controller: _code,
                  focusNode: _codeFocus,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  autofocus: true,
                  showCursor: false,
                  style: const TextStyle(color: Colors.transparent),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    counterText: '',
                  ),
                  onChanged: (_) => setState(() => _error = null),
                  onSubmitted: (_) => _verify(),
                ),
              ),
            ),
            IgnorePointer(
              child: ExcludeSemantics(
                child: Row(
                  children: List.generate(4, (index) {
                    final active =
                        _codeFocus.hasFocus &&
                        index == (code.length < 4 ? code.length : 3);
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: index == 3 ? 0 : 10),
                        child: Container(
                          key: ValueKey('otp-digit-$index'),
                          height: 64,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  active
                                      ? widget.otpActiveColor ??
                                          scheme.onSurface
                                      : scheme.outline,
                              width: active ? 2 : 1,
                            ),
                          ),
                          child: Text(
                            index < code.length ? code[index] : '',
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontSize: 26,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared Google sign-in presentation with an app supplied sign-in action.
class AppGoogleSignInScreen extends StatefulWidget {
  const AppGoogleSignInScreen({
    super.key,
    required this.icon,
    required this.googleLogo,
    required this.title,
    required this.subtitle,
    required this.onSignIn,
    this.enabled = true,
    this.unavailableMessage,
    this.errorMessage = 'Could not sign in with Google. Please try again.',
    this.onTermsTap,
    this.onPrivacyTap,
  });

  final Widget icon;
  final Widget googleLogo;
  final String title;
  final String subtitle;
  final Future<void> Function() onSignIn;
  final bool enabled;
  final String? unavailableMessage;
  final String errorMessage;
  final VoidCallback? onTermsTap;
  final VoidCallback? onPrivacyTap;

  @override
  State<AppGoogleSignInScreen> createState() => _AppGoogleSignInScreenState();
}

class _AppGoogleSignInScreenState extends State<AppGoogleSignInScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _signIn() async {
    if (_busy || !widget.enabled) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSignIn();
    } catch (error) {
      if (mounted) setState(() => _error = widget.errorMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppAuthShell(
      icon: widget.icon,
      title: widget.title,
      subtitle: widget.subtitle,
      centered: true,
      footer:
          widget.onTermsTap == null && widget.onPrivacyTap == null
              ? null
              : AppAuthLegal(
                onTermsTap: widget.onTermsTap,
                onPrivacyTap: widget.onPrivacyTap,
              ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.error),
            ),
            const SizedBox(height: 14),
          ],
          SizedBox(
            height: 56,
            child: OutlinedButton.icon(
              key: const ValueKey('google-sign-in'),
              onPressed: _busy || !widget.enabled ? null : _signIn,
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF202124),
                disabledForegroundColor: const Color(0xFF5F6368),
                disabledBackgroundColor: const Color(0xFFE7E2E7),
                side: const BorderSide(color: Color(0xFFE2DCE2)),
              ),
              icon:
                  _busy
                      ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : widget.googleLogo,
              label: Text(
                _busy ? 'Signing in…' : 'Continue with Google',
                style: TextStyle(
                  color:
                      widget.enabled
                          ? const Color(0xFF202124)
                          : const Color(0xFF5F6368),
                ),
              ),
            ),
          ),
          if (!widget.enabled && widget.unavailableMessage != null) ...[
            const SizedBox(height: 16),
            Text(
              widget.unavailableMessage!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
