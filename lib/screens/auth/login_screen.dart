import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/market/market_config_store.dart';
import '../../core/market/sign_in_country.dart';
import '../../providers/auth_provider.dart';
import '../../core/legal/policy_links.dart';
import '../profile/about_screen.dart' show openPolicy;

import '../../ui/appearance_settings.dart';
import '../../ui/sg_appearance.dart';
import '../../ui/sg_brand.dart';
import '../../ui/sg_text.dart';
import '../../ui/sg_tokens.dart';
import '../../ui/sg_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.sessionExpired = false,
    this.countryResolver = resolveSignInCountry,
  });

  /// Arrived here because the session ended: says to log in again.
  final bool sessionExpired;

  /// Which country a fresh install starts on (SIM, then device locale).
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

  LoginMode _mode = LoginMode.mobile;
  bool _showPassword = false;

  /// The country the number is dialled in. India until the SIM/locale answer
  /// arrives; once the rider taps a country that answer is never applied.
  SignInCountry _country = SignInCountry.india;
  bool _countryPicked = false;

  @override
  void initState() {
    super.initState();
    widget.countryResolver().then((c) {
      if (!mounted || _countryPicked) return;
      _setCountry(c);
    });
  }

  /// Sets the country and switches the app's market to it, so the OTP request,
  /// validation and every later screen use that market.
  void _setCountry(SignInCountry c) {
    setState(() => _country = c);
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
    context.push('/otp', extra: phone);
  }

  Future<void> _signInWithEmail() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(sgStrings(context).enterEmail)));
      return;
    }
    if (password.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(sgStrings(context).enterPassword)));
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final code = await auth.loginWithEmail(
      email: email,
      password: password,
      mfaCode: _needsMfa ? _mfaController.text.trim() : null,
    );

    if (!mounted) return;

    if (code == null) {
      // Straight to the app. No OTP screen: the password WAS the proof.
      context.go('/home');
      return;
    }

    if (code == 'AUTH_MFA_REQUIRED' || code == 'AUTH_MFA_INVALID') {
      setState(() => _needsMfa = true);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(auth.error ?? sgStrings(context).signInFailed)),
    );
  }

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(sgStrings(context).enterEmailFirst)),
      );
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.requestPasswordReset(email);
    if (!mounted) return;

    // The same message whatever the server found. It deliberately does not
    // confirm whether an account exists -- see the backend's
    // password_views.FORGOT_MESSAGE.
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(sgStrings(context).resetLinkSent)));
  }

  Future<void> _requestOtp() async {
    final phone = _phoneController.text.trim();
    if (phone.length < 10) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(sgStrings(context).validPhone)));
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(sgStrings(context).otpSent)));
      await _safePushToOtp(formattedPhone);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          response?['message'] ?? sgStrings(context).otpRequestFailed,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _revealTimer?.cancel();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _mfaController.dispose();
    super.dispose();
  }

  /// Shown on a first launch only: no language saved on this device yet.
  late final bool _showLanguageTiles = !SgAppearance.instance.hasSavedLanguage;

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
          if (auth.isLoading)
            SizedBox(
              height: layout.buttonHeight,
              child: Center(
                child: CircularProgressIndicator(color: SgColors.gold500),
              ),
            )
          else
            SgPrimaryButton(
              key: const Key('login_submit'),
              label: mobile ? l.sendCode : l.signInButton,
              onPressed: mobile ? _requestOtp : _signInWithEmail,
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
                        Align(
                          alignment: Alignment.centerLeft,
                          child: SgBrandLockup(badgeSize: layout.badgeSize),
                        ),
                        SizedBox(height: SgSpace.s6),
                        if (widget.sessionExpired) ...[
                          Container(
                            key: const Key('login_session_expired'),
                            padding: EdgeInsets.all(SgSpace.s3),
                            decoration: BoxDecoration(
                              color: SgColors.bg100,
                              borderRadius: BorderRadius.circular(SgRadius.md),
                              border: Border.all(color: SgColors.line),
                            ),
                            child: Text(
                              l.authSessionExpired,
                              style: SgText.body,
                            ),
                          ),
                          SizedBox(height: SgSpace.s4),
                        ],
                        if (_showLanguageTiles) ...[
                          Text(l.langChooseTitle, style: SgText.heading),
                          SizedBox(height: SgSpace.s4),
                          Wrap(
                            spacing: SgSpace.s2,
                            runSpacing: SgSpace.s2,
                            children: [
                              for (final code in const ['te', 'hi', 'en'])
                                LanguageChip(
                                  key: Key('lang_tile_$code'),
                                  label: languageLabel(l, code),
                                  selected:
                                      SgAppearance.instance.language == code,
                                  onTap: () =>
                                      SgAppearance.instance.setLanguage(code),
                                ),
                            ],
                          ),
                          SizedBox(height: SgSpace.s5),
                        ],
                        Text(
                          mobile ? l.phoneTitle : l.signInEmailTitle,
                          key: _titleKey,
                          style: SgText.title,
                        ),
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
                          _CountryPicker(
                            selected: _country,
                            label: l.signInCountry,
                            names: {
                              SignInCountry.india: l.countryIndia,
                              SignInCountry.usa: l.countryUnitedStates,
                            },
                            onChanged: (c) {
                              _countryPicked = true;
                              _setCountry(c);
                            },
                          ),
                          SizedBox(height: SgSpace.s3),
                          KeyedSubtree(
                            key: _fieldKey,
                            child: _PhoneField(
                              controller: _phoneController,
                              dialPrefix: _country.dialPrefix,
                              hint: l.phoneHint,
                            ),
                          ),
                        ],
                        SizedBox(height: SgSpace.s2),
                        // Mobile is first and default: it is what a pilot rider
                        // has, it needs no password, and it is the only route
                        // that can CREATE an account. Email is for someone who
                        // has set a password, and for QA accounts that must be
                        // reachable without waiting on an SMS.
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
                      ],
                    ),
                  ),
                ),
                bottomBar,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One of the three first-launch language choices: a compact chip with the
/// language's name in its own script. It is as tall as its text needs (never a
/// fixed height), at least [SgLayout.touchHeight].
class LanguageChip extends StatelessWidget {
  const LanguageChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: selected ? SgColors.goldSoft : SgColors.bg200,
      borderRadius: BorderRadius.circular(SgRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SgRadius.pill),
        child: AnimatedContainer(
          duration: SgMotion.press,
          curve: SgMotion.curve,
          constraints: BoxConstraints(minHeight: SgLayout.current.touchHeight),
          padding: EdgeInsets.symmetric(
            horizontal: SgSpace.s4,
            vertical: SgSpace.s2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SgRadius.pill),
            border: Border.all(
              color: selected ? SgColors.gold500 : SgColors.line,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: Text(
            label,
            style: SgText.body.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    ),
  );
}

/// SIM country, then the device locale's country; see [defaultSignInCountry].
Future<SignInCountry> resolveSignInCountry() async => defaultSignInCountry(
  simIso: await readSimCountry(),
  localeCountry: PlatformDispatcher.instance.locale.countryCode,
);

/// The two sign-in countries as side-by-side choices: flag, short name and
/// dialling code, 56px tall, the selected one outlined in gold.
class _CountryPicker extends StatelessWidget {
  const _CountryPicker({
    required this.selected,
    required this.label,
    required this.names,
    required this.onChanged,
  });

  final SignInCountry selected;
  final String label;
  final Map<SignInCountry, String> names;
  final ValueChanged<SignInCountry> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    child: Row(
      children: [
        for (final c in SignInCountry.values) ...[
          if (c != SignInCountry.values.first) SizedBox(width: SgSpace.s2),
          Expanded(
            child: Semantics(
              button: true,
              selected: c == selected,
              excludeSemantics: true,
              label: '${names[c]} ${c.dialPrefix}',
              child: Material(
                color: c == selected ? SgColors.goldSoft : SgColors.bg200,
                borderRadius: BorderRadius.circular(SgRadius.md),
                child: InkWell(
                  key: Key('login_country_${c.isoCode.toLowerCase()}'),
                  onTap: () => onChanged(c),
                  borderRadius: BorderRadius.circular(SgRadius.md),
                  child: Container(
                    constraints: BoxConstraints(
                      minHeight: SgLayout.current.tileHeight,
                    ),
                    padding: EdgeInsets.symmetric(horizontal: SgSpace.s3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(SgRadius.md),
                      border: Border.all(
                        color: c == selected ? SgColors.gold500 : SgColors.line,
                        width: c == selected ? 2.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(c.flag, style: SgText.title),
                        SizedBox(width: SgSpace.s2),
                        Expanded(
                          child: Text(
                            '${names[c]} ${c.dialPrefix}',
                            style: SgText.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

/// The phone field: the chosen country's dialling code, then the number.
class _PhoneField extends StatelessWidget {
  const _PhoneField({
    required this.controller,
    required this.dialPrefix,
    required this.hint,
  });

  final TextEditingController controller;
  final String dialPrefix;
  final String hint;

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
        Padding(
          padding: EdgeInsets.symmetric(horizontal: SgSpace.s4),
          child: Text(
            dialPrefix,
            style: SgText.title.copyWith(
              fontSize: SgText.sizeTitle,
              height: 26 / 20,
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
