import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/market/market_config_store.dart';
import '../../core/market/sign_in_country.dart';
import '../../core/guest_session.dart';
import '../../navigation/auth_gate.dart';
import 'otp_verification_screen.dart' show OtpArgs;
import '../../providers/auth_provider.dart';
import '../../core/legal/policy_links.dart';
import '../profile/about_screen.dart' show openPolicy;

import '../../ui/appearance_settings.dart';
import '../../ui/sg_appearance.dart';
import '../../ui/sg_brand.dart';
import '../../ui/sg_text.dart';
import '../../ui/sg_tokens.dart';
import '../../ui/sg_widgets.dart';
import '../../ui/sg_banner.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.sessionExpired = false,
    this.accountDeleted = false,
    this.countryResolver = resolveSignInCountry,
    this.returnReason,
    this.next,
    this.startInSignUp = false,
    this.startInEmail = false,
  });

  /// Arrived here because the session ended: says to log in again.
  final bool sessionExpired;

  /// The rider has just deleted their account: say so.
  final bool accountDeleted;

  /// Opened from inside the app by a guest (Book, or a menu item that needs an
  /// account): says why, offers "Skip for now", and signing in returns there.
  final SignInReason? returnReason;

  /// The screen to open after signing in (a guest's deep link).
  final String? next;

  /// Opens on "Create your account" (tests, proof shots).
  final bool startInSignUp;

  /// Opens on email + password (after sign-up set a password but could not
  /// sign in with it).
  final bool startInEmail;

  /// Which country a fresh install starts on (SIM, network, then device locale).
  /// A parameter so a test can answer without a phone.
  final Future<SignInCountry> Function() countryResolver;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

/// Which credential the rider is using.
///
/// Mobile + OTP stays the default and the primary route: it is what the
/// pilot's riders have, it needs no password, and it is how an account is
/// created in the first place. Email + password is for someone who has set
/// one, and for QA accounts that must be reachable without waiting on SMS.
enum LoginMode { mobile, email }

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _mfaController = TextEditingController();

  late LoginMode _mode = widget.startInEmail
      ? LoginMode.email
      : LoginMode.mobile;
  bool _showPassword = false;

  /// "Create your account": the same number and code, then the name step.
  /// A number that already has an account simply signs in.
  late bool _signUp = widget.startInSignUp;

  /// Opened by a guest from inside the app (or for a screen they asked for).
  bool get _fromApp => widget.returnReason != null || widget.next != null;

  /// The country the number is dialled in. India until the SIM/locale answer
  /// arrives; once the rider taps a country that answer is never applied.
  SignInCountry _country = SignInCountry.india;
  bool _countryPicked = false;

  @override
  void initState() {
    super.initState();
    // This screen's own target, or none: never one left by an earlier
    // sign-in screen.
    pendingNext = widget.next;
    if (_fromApp) {
      // Opened from inside the app: keep the market and language the rider
      // is in. The SIM could flip a US guest back to +91 and English.
      final current = _currentCountryCode();
      _country = current == SignInCountry.usa.isoCode
          ? SignInCountry.usa
          : SignInCountry.india;
      _countryPicked = true;
      return;
    }
    widget.countryResolver().then((c) {
      if (!mounted || _countryPicked) return;
      _setCountry(c);
    });
  }

  String? _currentCountryCode() {
    try {
      return Provider.of<MarketConfigStore>(
        context,
        listen: false,
      ).current.countryCode;
    } on ProviderNotFoundException {
      return MarketConfigStore.instance.current.countryCode;
    }
  }

  /// Sets the country and switches the app's market to it, so the OTP request,
  /// validation and every later screen use that market.
  void _setCountry(SignInCountry c) {
    setState(() => _country = c);
    // The languages follow the market: in Telugu, choosing the United States
    // switches the app to English (it offers English and Spanish there).
    SgAppearance.instance.setMarket(c.isoCode);
    if (_keyboardWasOpen) _scheduleReveal();
    try {
      unawaited(
        Provider.of<MarketConfigStore>(
          context,
          listen: false,
        ).selectCountry(c.isoCode),
      );
    } on ProviderNotFoundException {
      unawaited(MarketConfigStore.instance.selectCountry(c.isoCode));
    }
  }

  /// Only shown once the server has asked for it, which it does only for an
  /// operator account and only after the password was accepted.
  bool _needsMfa = false;

  /// The number (or email) field: scrolled into view when the keyboard opens,
  /// so it and the pinned button are both visible.
  final GlobalKey _fieldKey = GlobalKey();
  final GlobalKey _titleKey = GlobalKey();
  bool _keyboardWasOpen = false;
  double _lastInset = 0;
  Timer? _revealTimer;

  /// Reveals the field once the keyboard has stopped moving: every change of
  /// the inset (the keyboard animates open over several frames) restarts the
  /// timer, so the last, settled inset wins. Also run after a mode or country
  /// switch while the keyboard is up, because the form changes height.
  void _scheduleReveal() {
    _revealTimer?.cancel();
    _revealTimer = Timer(const Duration(milliseconds: 120), () {
      if (mounted) _revealField();
    });
  }

  void _revealField() {
    // Put the heading at the top edge: the heading and the field sit together,
    // so neither is ever half-cut by the scroll position.
    final ctx = _titleKey.currentContext ?? _fieldKey.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0,
      duration: const Duration(milliseconds: 150),
    );
  }

  Future<void> _safePushToOtp(String phone) async {
    // Avoid web focus traversal crash by releasing focus before route change.
    FocusManager.instance.primaryFocus?.unfocus();
    await SchedulerBinding.instance.endOfFrame;
    await Future<void>.delayed(const Duration(milliseconds: 16));
    if (!mounted) return;
    context.push(
      '/otp',
      extra: OtpArgs(phone: phone, signUp: _signUp),
    );
  }

  /// Why the last email sign-in failed; stays on screen until the next try.
  String? _signInError;

  Future<void> _signInWithEmail() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || !email.contains('@')) {
      showSgBanner(context, sgStrings(context).enterEmail);
      return;
    }
    if (password.isEmpty) {
      showSgBanner(context, sgStrings(context).enterPassword);
      return;
    }

    setState(() => _signInError = null);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final code = await auth.loginWithEmail(
      email: email,
      password: password,
      mfaCode: _needsMfa ? _mfaController.text.trim() : null,
    );

    if (!mounted) return;

    if (code == null) {
      // Straight to the app (or back to where a guest was). No OTP screen:
      // the password WAS the proof.
      finishSignIn(context);
      return;
    }

    setState(() {
      if (code == 'AUTH_MFA_REQUIRED' || code == 'AUTH_MFA_INVALID') {
        _needsMfa = true;
      }
      _signInError = auth.error ?? sgStrings(context).signInFailed;
    });
  }

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      showSgBanner(context, sgStrings(context).enterEmailFirst);
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.requestPasswordReset(email);
    if (!mounted) return;

    // The same message whatever the server found. It deliberately does not
    // confirm whether an account exists -- see the backend's
    // password_views.FORGOT_MESSAGE.
    showSgBanner(context, sgStrings(context).resetLinkSent);
  }

  Future<void> _requestOtp() async {
    final phone = _phoneController.text.trim();
    if (phone.length < 10) {
      showSgBanner(context, sgStrings(context).validPhone);
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    // India still builds +91XXXXXXXXXX exactly as before; the United States
    // builds +1XXXXXXXXXX. The country the rider picked decides, not whatever
    // market was cached.
    final formattedPhone = _country.phoneFor(phone);
    final response = await authProvider.requestOtp(formattedPhone);

    if (!mounted) return;

    if (response != null && response['status'] == 'success') {
      showSgBanner(context, sgStrings(context).otpSent);
      await _safePushToOtp(formattedPhone);
      return;
    }

    showSgBanner(
      context,
      (response?['message'] ?? sgStrings(context).otpRequestFailed).toString(),
      error: true,
    );
  }

  Future<void> _pickCountry() async {
    // Like the language sheet: closing it must not hand focus back to the
    // number field and open the keyboard.
    FocusManager.instance.primaryFocus?.unfocus();
    final l = sgStrings(context);
    final names = {
      SignInCountry.india: l.countryIndia,
      SignInCountry.usa: l.countryUnitedStates,
    };
    final picked = await showModalBottomSheet<SignInCountry>(
      context: context,
      backgroundColor: SgColors.bg100,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(SgRadius.lg)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(SgSpace.s4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.signInCountry, style: SgText.title),
              SizedBox(height: SgSpace.s3),
              for (final c in SignInCountry.values)
                Semantics(
                  button: true,
                  selected: c == _country,
                  excludeSemantics: true,
                  label: '${names[c]} ${c.dialPrefix}',
                  child: InkWell(
                    key: Key('login_country_${c.isoCode.toLowerCase()}'),
                    onTap: () => Navigator.of(sheet).pop(c),
                    borderRadius: BorderRadius.circular(SgRadius.md),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: Row(
                        children: [
                          Text(c.flag, style: SgText.title),
                          SizedBox(width: SgSpace.s3),
                          Expanded(
                            child: Text(
                              '${names[c]} ${c.dialPrefix}',
                              style: SgText.body,
                            ),
                          ),
                          if (c == _country)
                            SgIcon(
                              SgIcons.check,
                              size: 22,
                              color: SgColors.goldText,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    _countryPicked = true;
    _setCountry(picked);
  }

  /// "Skip for now" on the first screen: home as a guest, no account and no
  /// token.
  void _skip() {
    FocusManager.instance.primaryFocus?.unfocus();
    GuestSession.instance.enter();
    context.go('/home');
  }

  /// "Skip for now" when opened from inside the app: back to where the guest
  /// was, still a guest.
  void _backAsGuest() {
    FocusManager.instance.primaryFocus?.unfocus();
    pendingNext = null;
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/home');
    }
  }

  void _toggleSignUp() => setState(() {
    if (_keyboardWasOpen) _scheduleReveal();
    _signUp = !_signUp;
    _mode = LoginMode.mobile;
    _needsMfa = false;
  });

  @override
  void dispose() {
    // Gone by Back or pop without signing in: its target goes with it.
    // (finishSignIn has already taken it on success.)
    if (pendingNext != null && pendingNext == widget.next) pendingNext = null;
    _revealTimer?.cancel();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _mfaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final l = sgStrings(context);
    final mobile = _mode == LoginMode.mobile;
    final layout = SgLayout.of(context);
    // With the keyboard up the small print gives its room to the form; the
    // button stays pinned.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    if (inset != _lastInset) {
      _lastInset = inset;
      if (keyboardOpen) _scheduleReveal();
    }
    _keyboardWasOpen = keyboardOpen;

    final bottomBar = Padding(
      padding: EdgeInsets.fromLTRB(
        SgSpace.s5,
        SgSpace.s2,
        SgSpace.s5,
        SgSpace.s4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!keyboardOpen) ...[
            Text(
              l.termsLine,
              textAlign: TextAlign.center,
              style: SgText.caption.copyWith(
                fontSize: SgText.sizeSmall,
                height: 1.4,
              ),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final link in kRiderPolicyLinks.where(
                  (l) => l.path == '/terms' || l.path == '/privacy',
                ))
                  TextButton(
                    key: Key('login_link_${link.path.substring(1)}'),
                    onPressed: () => openPolicy(link),
                    child: Text(
                      link.path == '/terms' ? l.termsLink : l.privacyLink,
                      style: SgText.caption.copyWith(
                        color: SgColors.goldText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );

    // At very large text (iOS accessibility sizes reach ~3x) a pinned footer
    // fills the screen and hides the form; it scrolls with the form instead.
    final pinFooter = MediaQuery.textScalerOf(context).scale(16) / 16 <= 1.5;
    return Scaffold(
      backgroundColor: SgColors.bg000,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      SgSpace.s5,
                      SgSpace.s4,
                      SgSpace.s5,
                      SgSpace.s4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: SgBrandLockup(
                                  wordmarkSize: layout.wordmarkSize,
                                ),
                              ),
                            ),
                            IconButton(
                              key: const Key('login_language_button'),
                              tooltip: l.changeLanguage,
                              constraints: BoxConstraints(
                                minWidth: SgLayout.current.touchHeight,
                                minHeight: SgLayout.current.touchHeight,
                              ),
                              onPressed: () {
                                // Release focus first: when the sheet closes
                                // Flutter would hand focus (and the keyboard)
                                // back to the number field.
                                FocusManager.instance.primaryFocus?.unfocus();
                                showLanguagePicker(context);
                              },
                              icon: Icon(
                                Icons.language,
                                color: SgColors.inkMuted,
                                size: 24,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: SgSpace.s6),
                        if (widget.sessionExpired || widget.accountDeleted) ...[
                          Container(
                            key: Key(
                              widget.accountDeleted
                                  ? 'login_account_deleted'
                                  : 'login_session_expired',
                            ),
                            padding: EdgeInsets.all(SgSpace.s3),
                            decoration: BoxDecoration(
                              color: SgColors.bg100,
                              borderRadius: BorderRadius.circular(SgRadius.md),
                              border: Border.all(color: SgColors.line),
                            ),
                            child: Text(
                              widget.accountDeleted
                                  ? l.accountDeleted
                                  : l.authSessionExpired,
                              style: SgText.body,
                            ),
                          ),
                          SizedBox(height: SgSpace.s4),
                        ],
                        Text(
                          !mobile
                              ? l.signInEmailTitle
                              : (_signUp
                                    ? l.createAccountHeading
                                    : l.signInHeading),
                          key: _titleKey,
                          style: SgText.title,
                        ),
                        if (widget.returnReason != null) ...[
                          SizedBox(height: SgSpace.s2),
                          Text(
                            widget.returnReason == SignInReason.book
                                ? l.signInToBook
                                : l.signInToContinue,
                            key: const Key('login_return_reason'),
                            style: SgText.body.copyWith(
                              color: SgColors.inkMuted,
                            ),
                          ),
                        ],
                        SizedBox(height: SgSpace.s3),
                        if (!mobile) ...[
                          KeyedSubtree(
                            key: _fieldKey,
                            child: _EmailField(
                              key: const Key('login_email_field'),
                              controller: _emailController,
                            ),
                          ),
                          SizedBox(height: SgSpace.s3),
                          _PasswordField(
                            key: const Key('login_password_field'),
                            controller: _passwordController,
                            obscure: !_showPassword,
                            onToggle: () =>
                                setState(() => _showPassword = !_showPassword),
                          ),
                          if (_needsMfa) ...[
                            SizedBox(height: SgSpace.s3),
                            // Shown only for an operator account, and only
                            // after the password was already accepted.
                            _EmailField(
                              key: const Key('login_mfa_field'),
                              controller: _mfaController,
                              hint: l.mfaCodeHint,
                              keyboardType: TextInputType.number,
                            ),
                          ],
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              key: const Key('login_forgot_password'),
                              onPressed: auth.isLoading
                                  ? null
                                  : _forgotPassword,
                              child: Text(
                                sgStrings(context).forgotPassword,
                                style: SgText.body.copyWith(
                                  color: SgColors.goldText,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (mobile) ...[
                          KeyedSubtree(
                            key: _fieldKey,
                            child: _PhoneField(
                              controller: _phoneController,
                              country: _country,
                              hint: l.phoneHint,
                              changeLabel: l.changeCountry,
                              onPrefixTap: _pickCountry,
                            ),
                          ),
                        ],
                        SizedBox(height: SgSpace.s3),
                        if (!mobile && _signInError != null) ...[
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _signInError!,
                              key: const Key('login_error'),
                              style: SgText.body.copyWith(
                                color: SgColors.danger,
                              ),
                            ),
                          ),
                          SizedBox(height: SgSpace.s3),
                        ],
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
                            key: const Key('login_submit'),
                            label: mobile ? l.signInContinue : l.signInButton,
                            onPressed: mobile ? _requestOtp : _signInWithEmail,
                          ),
                        SizedBox(height: SgSpace.s3),
                        // Carry on as a guest: home from the first screen,
                        // back to the booking (or menu) when opened from
                        // inside the app.
                        SgOutlineButton(
                          key: const Key('login_skip'),
                          label: l.skipForNow,
                          onPressed: auth.isLoading
                              ? null
                              : (_fromApp ? _backAsGuest : _skip),
                        ),
                        SizedBox(height: SgSpace.s3),
                        if (mobile && _country.dialPrefix == '+1') ...[
                          Text(
                            l.smsConsentLine,
                            key: const Key('login_sms_consent'),
                            textAlign: TextAlign.center,
                            style: SgText.caption.copyWith(
                              fontSize: SgText.sizeSmall,
                              height: 1.4,
                            ),
                          ),
                          SizedBox(height: SgSpace.s1),
                        ],
                        SizedBox(height: SgSpace.s1),
                        // Mobile is first and default: it is what a pilot rider
                        // has, it needs no password, and it is the only route
                        // that can CREATE an account. Email is for someone who
                        // has set a password, and for QA accounts that must be
                        // reachable without waiting on an SMS.
                        if (!_signUp)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              key: Key(
                                mobile ? 'login_tab_email' : 'login_tab_mobile',
                              ),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, kSgTouch),
                                padding: EdgeInsets.zero,
                              ),
                              onPressed: () => setState(() {
                                if (_keyboardWasOpen) _scheduleReveal();
                                _mode = mobile
                                    ? LoginMode.email
                                    : LoginMode.mobile;
                                _needsMfa = false;
                              }),
                              child: Text(
                                mobile ? l.useEmail : l.useMobile,
                                style: SgText.body.copyWith(
                                  color: SgColors.goldText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        // Sign-up is offered on sign-in, plainly: a new rider
                        // has no other way to an account.
                        SizedBox(height: SgSpace.s2),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              _signUp ? l.haveAccountPrompt : l.signUpPrompt,
                              style: SgText.body.copyWith(
                                color: SgColors.inkMuted,
                              ),
                            ),
                            SizedBox(width: SgSpace.s1),
                            TextButton(
                              key: Key(
                                _signUp ? 'login_to_sign_in' : 'login_sign_up',
                              ),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, kSgTouch),
                                padding: EdgeInsets.symmetric(
                                  horizontal: SgSpace.s1,
                                ),
                              ),
                              onPressed: _toggleSignUp,
                              child: Text(
                                _signUp ? l.signInLink : l.createAccountLink,
                                style: SgText.body.copyWith(
                                  color: SgColors.goldText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (!pinFooter) bottomBar,
                      ],
                    ),
                  ),
                ),
                if (pinFooter) bottomBar,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The phone field: the country prefix (flag, dial code, chevron) sits inside
/// the field and opens the country sheet; then the number.
class _PhoneField extends StatelessWidget {
  const _PhoneField({
    required this.controller,
    required this.country,
    required this.hint,
    required this.changeLabel,
    required this.onPrefixTap,
  });

  final TextEditingController controller;
  final SignInCountry country;
  final String hint;
  final String changeLabel;
  final VoidCallback onPrefixTap;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: SgLayout.current.fieldHeight),
    decoration: BoxDecoration(
      color: SgColors.bg200,
      border: Border.all(color: SgColors.lineStrong),
      borderRadius: BorderRadius.circular(SgRadius.md),
    ),
    child: Row(
      children: [
        Semantics(
          button: true,
          label: '$changeLabel ${country.dialPrefix}',
          excludeSemantics: true,
          child: InkWell(
            key: const Key('login_country_prefix'),
            onTap: onPrefixTap,
            borderRadius: BorderRadius.horizontal(
              left: Radius.circular(SgRadius.md),
            ),
            child: Padding(
              padding: EdgeInsets.only(
                left: SgSpace.s3,
                right: SgSpace.s2,
                top: SgSpace.s2,
                bottom: SgSpace.s2,
              ),
              // Scales down rather than squeeze the number field at large
              // text sizes.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(country.flag, style: SgText.title),
                    SizedBox(width: SgSpace.s2),
                    Text(
                      country.dialPrefix,
                      style: SgText.title.copyWith(
                        fontSize: SgText.sizeTitle,
                        height: 26 / 20,
                      ),
                    ),
                    Icon(
                      Icons.arrow_drop_down,
                      color: SgColors.inkMuted,
                      size: 24,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Container(
          width: 1,
          height: SgLayout.current.dividerHeight,
          color: SgColors.line,
        ),
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            autofillHints: const [AutofillHints.telephoneNumberNational],
            style: SgText.title.copyWith(
              fontSize: SgText.sizeTitle,
              height: 26 / 20,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: hint,
              hintStyle: SgText.body.copyWith(color: SgColors.inkSubtle),
              contentPadding: EdgeInsets.symmetric(horizontal: SgSpace.s3),
            ),
          ),
        ),
      ],
    ),
  );
}

/// A dark text field matching the phone input's styling.
class _EmailField extends StatelessWidget {
  const _EmailField({
    super.key,
    required this.controller,
    this.hint = 'you@example.com',
    this.keyboardType = TextInputType.emailAddress,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType keyboardType;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: SgLayout.current.fieldHeight),
      decoration: BoxDecoration(
        color: SgColors.bg200,
        border: Border.all(color: SgColors.line),
        borderRadius: BorderRadius.circular(SgRadius.md),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        // An email field must not be "helped": autocorrect turns an address
        // into a word, and suggestions offer the last person's address on a
        // shared phone.
        autocorrect: false,
        enableSuggestions: false,
        style: TextStyle(color: SgColors.ink, fontSize: SgText.sizeBody),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: TextStyle(
            color: SgColors.inkSubtle,
            fontSize: SgText.sizeBody,
          ),
        ),
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    super.key,
    required this.controller,
    required this.obscure,
    required this.onToggle,
  });

  final TextEditingController controller;
  final bool obscure;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: SgLayout.current.fieldHeight),
      decoration: BoxDecoration(
        color: SgColors.bg200,
        border: Border.all(color: SgColors.line),
        borderRadius: BorderRadius.circular(SgRadius.md),
      ),
      padding: const EdgeInsets.only(left: 16, right: 4),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscure,
              autocorrect: false,
              enableSuggestions: false,
              style: TextStyle(color: SgColors.ink, fontSize: SgText.sizeBody),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: sgStrings(context).passwordHint,
                hintStyle: TextStyle(
                  color: SgColors.inkSubtle,
                  fontSize: SgText.sizeBody,
                ),
              ),
            ),
          ),
          IconButton(
            key: const Key('login_password_visibility'),
            onPressed: onToggle,
            icon: Icon(
              obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: SgColors.inkMuted,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
