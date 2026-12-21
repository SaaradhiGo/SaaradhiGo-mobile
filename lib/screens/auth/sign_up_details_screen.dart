/// Create account, after the code: first name, last name and email (all
/// required: receipts and account recovery use the email), then an optional
/// password to also sign in with email.
///
/// The number is already proved (its `phone_proof` came from the code), so
/// no second code is asked for. Finishing returns to where sign-in was
/// opened: the same booking for a guest, else home.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/guest_session.dart';
import '../../navigation/auth_gate.dart';
import '../../providers/auth_provider.dart';
import '../../services/push_notification_service.dart';
import '../../ui/appearance_settings.dart';
import '../../ui/sg_text.dart';
import '../../ui/sg_tokens.dart';
import '../../ui/sg_widgets.dart';

class SignUpDetailsScreen extends StatefulWidget {
  const SignUpDetailsScreen({
    super.key,
    required this.phone,
    required this.phoneProof,
    this.noAccountUnderSignIn = false,
    this.deviceToken = PushNotificationService.getToken,
  });

  final String phone;
  final String phoneProof;

  /// Shows "No account for this number yet. Let's create one." above the form.
  final bool noAccountUnderSignIn;

  /// The push token sent with the new session. A parameter for tests.
  final Future<String?> Function() deviceToken;

  @override
  State<SignUpDetailsScreen> createState() => _SignUpDetailsScreenState();
}

/// A sensible shape check; the server has the last word (AUTH_EMAIL_INVALID).
final _emailShape = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class _SignUpDetailsScreenState extends State<SignUpDetailsScreen> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  String? _firstError;
  String? _lastError;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _create() async {
    final l = sgStrings(context);
    final first = _first.text.trim();
    final last = _last.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    setState(() {
      _firstError = first.isEmpty ? l.signUpFirstNameRequired : null;
      _lastError = last.isEmpty ? l.signUpLastNameRequired : null;
      _emailError = email.isEmpty
          ? l.signUpEmailRequired
          : (_emailShape.hasMatch(email) ? null : l.signUpEmailInvalid);
      _passwordError = password.isNotEmpty && password.length < 10
          ? l.signUpPasswordShort
          : null;
    });
    if (_firstError != null ||
        _lastError != null ||
        _emailError != null ||
        _passwordError != null) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();

    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    String? token;
    try {
      token = await widget.deviceToken();
    } catch (_) {}
    final result = await auth.completeSignUp(
      phone: widget.phone,
      phoneProof: auth.signUpProof ?? widget.phoneProof,
      fullName: '$first $last',
      email: email,
      password: password.isEmpty ? null : password,
      deviceToken: token,
    );
    if (!mounted) return;
    switch (result) {
      case SignUpResult.signedIn:
        if (auth.signUpVerificationSent) {
          messenger.showSnackBar(SnackBar(content: Text(l.signUpVerifySent)));
        }
        finishSignIn(context);
      case SignUpResult.emailInUse:
        setState(() => _emailError = l.signUpEmailInUse);
      case SignUpResult.emailInvalid:
        setState(() => _emailError = l.signUpEmailInvalid);
      case SignUpResult.failed:
        _say(auth.error ?? l.signUpFailed);
      case SignUpResult.signInWithEmail:
        _say(auth.error ?? l.signUpFailed);
        _toEmailSignIn();
      case SignUpResult.verifyAgain:
      case SignUpResult.roleMismatch:
        // Back to the number: this proof is spent, or the number is a
        // driver's. Still a guest, still on the same booking underneath.
        _say(auth.error ?? l.signUpFailed);
        _backToNumber();
    }
  }

  /// The password is set but signing in with it failed: replace the sign-in
  /// screens with email sign-in, over the screen sign-in was opened from.
  void _toEmailSignIn() {
    final router = GoRouter.of(context);
    final matches = router.routerDelegate.currentConfiguration.matches;
    var n = 0;
    for (final m in matches.reversed) {
      if (!kAuthRoutes.contains(m.matchedLocation)) break;
      n++;
    }
    if (n == 0 || n >= matches.length) {
      router.go('/login?mode=email');
      return;
    }
    // Opened from inside the app: back to browsing as a guest underneath.
    GuestSession.instance.enter();
    for (var i = 0; i < n; i++) {
      router.pop();
    }
    router.push('/login?mode=email&return=account');
  }

  /// Pops this step and the code screen, back to the number.
  void _backToNumber() {
    final router = GoRouter.of(context);
    final matches = router.routerDelegate.currentConfiguration.matches;
    var n = 0;
    for (final m in matches.reversed) {
      if (m.matchedLocation != '/sign-up-details' &&
          m.matchedLocation != '/otp') {
        break;
      }
      n++;
    }
    if (n == 0 || n >= matches.length) {
      router.go('/login');
      return;
    }
    for (var i = 0; i < n; i++) {
      router.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = sgStrings(context);
    final auth = context.watch<AuthProvider>();
    final layout = SgLayout.of(context);
    // Once sign-up holds a session the account exists: no way out of this
    // step without the details.
    final locked = auth.signUpSessionHeld;
    return PopScope(
      canPop: !locked,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _say(l.signUpFinishDetails);
      },
      child: Scaffold(
        backgroundColor: SgColors.bg000,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  SgSpace.s5,
                  SgSpace.s2,
                  SgSpace.s5,
                  SgSpace.s5,
                ),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      key: const Key('signup_back'),
                      tooltip: l.back,
                      constraints: const BoxConstraints(
                        minWidth: kSgTouch,
                        minHeight: kSgTouch,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: locked ? null : () => context.pop(),
                      icon: SgIcon(SgIcons.back, size: 24, color: SgColors.ink),
                    ),
                  ),
                  SizedBox(height: SgSpace.s3),
                  Text(l.createAccountHeading, style: SgText.caption),
                  SizedBox(height: SgSpace.s1),
                  Text(l.signUpNameTitle, style: SgText.title),
                  if (widget.noAccountUnderSignIn) ...[
                    SizedBox(height: SgSpace.s2),
                    Text(
                      l.noAccountYet,
                      key: const Key('signup_no_account_notice'),
                      style: SgText.body,
                    ),
                  ],
                  SizedBox(height: SgSpace.s4),
                  _Field(
                    key: const Key('signup_first_name'),
                    errorKey: const Key('signup_first_name_error'),
                    label: l.signUpFirstName,
                    controller: _first,
                    error: _firstError,
                    onChanged: () => setState(() => _firstError = null),
                    keyboardType: TextInputType.name,
                    capitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.givenName],
                  ),
                  SizedBox(height: SgSpace.s3),
                  _Field(
                    key: const Key('signup_last_name'),
                    errorKey: const Key('signup_last_name_error'),
                    label: l.signUpLastName,
                    controller: _last,
                    error: _lastError,
                    onChanged: () => setState(() => _lastError = null),
                    keyboardType: TextInputType.name,
                    capitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.familyName],
                  ),
                  SizedBox(height: SgSpace.s3),
                  _Field(
                    key: const Key('signup_email'),
                    errorKey: const Key('signup_email_error'),
                    label: l.signUpEmail,
                    help: l.signUpEmailWhy,
                    controller: _email,
                    error: _emailError,
                    onChanged: () => setState(() => _emailError = null),
                    hint: 'you@example.com',
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                  ),
                  SizedBox(height: SgSpace.s3),
                  _Field(
                    key: const Key('signup_password'),
                    errorKey: const Key('signup_password_error'),
                    label: l.signUpPasswordOptional,
                    controller: _password,
                    error: _passwordError,
                    onChanged: () => setState(() => _passwordError = null),
                    hint: l.signUpPasswordHint,
                    obscure: !_showPassword,
                    autofillHints: const [AutofillHints.newPassword],
                    suffix: IconButton(
                      key: const Key('signup_password_visibility'),
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                      icon: Icon(
                        _showPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: SgColors.inkMuted,
                        size: 20,
                      ),
                    ),
                  ),
                  SizedBox(height: SgSpace.s5),
                  if (auth.isLoading)
                    SizedBox(
                      height: layout.buttonHeight,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: SgColors.gold500,
                        ),
                      ),
                    )
                  else
                    SgPrimaryButton(
                      key: const Key('signup_create'),
                      label: l.signUpCreate,
                      onPressed: _create,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A labelled text field styled like the sign-in fields, with an optional
/// help line under the label and an error line under the field.
class _Field extends StatelessWidget {
  const _Field({
    super.key,
    required this.errorKey,
    required this.label,
    required this.controller,
    required this.onChanged,
    this.help,
    this.error,
    this.hint,
    this.keyboardType = TextInputType.text,
    this.capitalization = TextCapitalization.none,
    this.obscure = false,
    this.autofillHints,
    this.suffix,
  });

  final Key errorKey;
  final String label;
  final String? help;
  final String? error;
  final String? hint;
  final TextEditingController controller;
  final VoidCallback onChanged;
  final TextInputType keyboardType;
  final TextCapitalization capitalization;
  final bool obscure;
  final Iterable<String>? autofillHints;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: SgText.label),
      if (help != null) ...[
        SizedBox(height: SgSpace.s1),
        Text(help!, style: SgText.caption),
      ],
      SizedBox(height: SgSpace.s1),
      Container(
        constraints: BoxConstraints(minHeight: SgLayout.current.fieldHeight),
        decoration: BoxDecoration(
          color: SgColors.bg200,
          border: Border.all(
            color: error == null ? SgColors.line : SgColors.danger,
          ),
          borderRadius: BorderRadius.circular(SgRadius.md),
        ),
        padding: EdgeInsets.only(
          left: SgSpace.s4,
          right: suffix == null ? 16 : 4,
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: (_) {
                  if (error != null) onChanged();
                },
                keyboardType: keyboardType,
                textCapitalization: capitalization,
                obscureText: obscure,
                autocorrect: false,
                enableSuggestions:
                    !obscure && keyboardType == TextInputType.name,
                autofillHints: autofillHints,
                style: SgText.body.copyWith(color: SgColors.ink),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: SgText.body.copyWith(color: SgColors.inkSubtle),
                ),
              ),
            ),
            ?suffix,
          ],
        ),
      ),
      if (error != null) ...[
        SizedBox(height: SgSpace.s1),
        Text(
          error!,
          key: errorKey,
          style: SgText.caption.copyWith(color: SgColors.danger),
        ),
      ],
    ],
  );
}
