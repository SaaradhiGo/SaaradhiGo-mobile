/// Create account, after the code: the name, then an optional email and
/// password to sign in with later.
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

class _SignUpDetailsScreenState extends State<SignUpDetailsScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;

  @override
  void initState() {
    super.initState();
    // The password field shows once an email is typed.
    _email.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _create() async {
    final l = sgStrings(context);
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    if (name.isEmpty) return _say(l.signUpNameRequired);
    if (email.isNotEmpty && !email.contains('@')) return _say(l.enterEmail);
    if (email.isNotEmpty && password.length < 10) {
      return _say(l.signUpPasswordRequired);
    }
    FocusManager.instance.primaryFocus?.unfocus();

    final auth = context.read<AuthProvider>();
    String? token;
    try {
      token = await widget.deviceToken();
    } catch (_) {}
    final result = await auth.completeSignUp(
      phone: widget.phone,
      phoneProof: auth.signUpProof ?? widget.phoneProof,
      fullName: name,
      email: email.isEmpty ? null : email,
      password: email.isEmpty ? null : password,
      deviceToken: token,
    );
    if (!mounted) return;
    switch (result) {
      case SignUpResult.signedIn:
        finishSignIn(context);
      case SignUpResult.emailInUse:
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
    final withEmail = _email.text.trim().isNotEmpty;
    // Once sign-up holds a session the account exists: no way out of this
    // step without a name.
    final locked = auth.signUpSessionHeld;
    return PopScope(
      canPop: !locked,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _say(l.signUpNameRequired);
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
                  SizedBox(height: SgSpace.s3),
                  _Field(
                    key: const Key('signup_name'),
                    controller: _name,
                    hint: l.signUpNameHint,
                    keyboardType: TextInputType.name,
                    capitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                  ),
                  SizedBox(height: SgSpace.s5),
                  Text(l.signUpEmailOptional, style: SgText.label),
                  SizedBox(height: SgSpace.s1),
                  Text(l.signUpEmailHelp, style: SgText.caption),
                  SizedBox(height: SgSpace.s2),
                  _Field(
                    key: const Key('signup_email'),
                    controller: _email,
                    hint: 'you@example.com',
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                  ),
                  if (withEmail) ...[
                    SizedBox(height: SgSpace.s3),
                    _Field(
                      key: const Key('signup_password'),
                      controller: _password,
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
                  ],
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

/// A text field styled like the sign-in fields.
class _Field extends StatelessWidget {
  const _Field({
    super.key,
    required this.controller,
    required this.hint,
    this.keyboardType = TextInputType.text,
    this.capitalization = TextCapitalization.none,
    this.obscure = false,
    this.autofillHints,
    this.suffix,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType keyboardType;
  final TextCapitalization capitalization;
  final bool obscure;
  final Iterable<String>? autofillHints;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: SgLayout.current.fieldHeight),
    decoration: BoxDecoration(
      color: SgColors.bg200,
      border: Border.all(color: SgColors.line),
      borderRadius: BorderRadius.circular(SgRadius.md),
    ),
    padding: EdgeInsets.only(left: SgSpace.s4, right: suffix == null ? 16 : 4),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            textCapitalization: capitalization,
            obscureText: obscure,
            autocorrect: false,
            enableSuggestions: !obscure && keyboardType == TextInputType.name,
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
  );
}
