import '../../ui/appearance_settings.dart' show sgStrings;

import 'package:flutter/material.dart';

import '../../core/notifications/notification_permission.dart';
import '../../core/notifications/notification_prefs.dart';
import '../../services/notification_preferences_service.dart';
import '../../services/token_store.dart';
import '../../ui/sg_text.dart';
import '../../l10n/current_strings.dart';

String get kPrefsSaveFailed => sgStringsNow().npSaveFailed;

Map<String, String> get _channelNames => {
  'in_app': sgStringsNow().npChannelInApp,
  'push': sgStringsNow().npChannelPush,
  'sms': sgStringsNow().npChannelSms,
  'email': sgStringsNow().npChannelEmail,
};

/// Notification preferences (R4): GET and PUT /notifications/preferences/.
///
/// Consent rules, all enforced here as well as by the API:
/// * nothing is saved on opening the screen; a row is written only when the
///   rider flips its switch;
/// * offers (promotional) and WhatsApp are never pre-ticked: the switch shows
///   what the API says, and the API's default for both is off;
/// * ride and account updates in the app and by push are shown fixed on, with
///   a disabled switch and a one-line reason.
class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({
    super.key,
    this.service,
    this.tokenReader,
  });

  final NotificationPreferencesService? service;
  final Future<String?> Function()? tokenReader;

  @override
  State<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends State<NotificationPreferencesScreen>
    with WidgetsBindingObserver {
  NotificationPrefs? _prefs;
  bool _phoneOff = false;
  bool _loading = true;
  bool _failed = false;
  String? _error;
  final Set<PrefKey> _saving = {};

  NotificationPreferencesService get _service =>
      widget.service ?? NotificationPreferencesService();

  Future<String?> _token() =>
      (widget.tokenReader ?? TokenStore.readAccessToken)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _checkPhone();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Back from Settings: show or hide the "off on this phone" card.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkPhone();
  }

  Future<void> _checkPhone() async {
    bool allows = true;
    try {
      allows = await NotificationPermissionPrompt.osAllows();
    } catch (_) {}
    if (mounted && _phoneOff == allows) setState(() => _phoneOff = !allows);
  }

  Widget _phoneOffCard() {
    final s = sgStrings(context);
    return Card(
      key: const Key('phone_notifications_off'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.phoneNotificationsOff),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('open_notification_settings'),
              onPressed: NotificationPermissionPrompt.openSettings,
              child: Text(s.openSettings),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final token = await _token();
    NotificationPrefs? prefs;
    if (token != null && token.isNotEmpty) {
      prefs = await _service.fetch(token);
    }
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _failed = prefs == null;
      _loading = false;
    });
  }

  /// Optimistic: the switch moves at once, the PUT follows, and a failure puts
  /// the switch back and says so.
  Future<void> _toggle(String channel, String category, bool value) async {
    final before = _prefs;
    if (before == null) return;
    final key = PrefKey(channel, category);
    if (_saving.contains(key)) return;
    setState(() {
      _error = null;
      _saving.add(key);
      _prefs = before.withValue(channel, category, value);
    });
    final token = await _token();
    NotificationPrefs? saved;
    if (token != null && token.isNotEmpty) {
      saved = await _service.save(
        token,
        channel: channel,
        category: category,
        optedIn: value,
      );
    }
    if (!mounted) return;
    setState(() {
      _saving.remove(key);
      if (saved != null) {
        _prefs = saved;
      } else {
        _prefs = _prefs?.withValue(
          channel,
          category,
          before.value(channel, category),
        );
        _error = kPrefsSaveFailed;
      }
    });
  }

  Widget _row({
    required String channel,
    required String category,
    required String title,
    required bool fixed,
    String? subtitle,
  }) {
    final prefs = _prefs!;
    final saving = _saving.contains(PrefKey(channel, category));
    final on = prefs.value(channel, category);
    final l = sgStrings(context);
    return SwitchListTile(
      key: Key('pref_${channel}_$category'),
      title: Text(title),
      // The subtitle says what the switch shows (round 17); only the
      // always-on ride updates keep their own text.
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            subtitle ?? (on ? l.prefOn : l.prefOff),
            key: Key('pref_${channel}_${category}_state'),
          ),
          // What the rider agrees to by switching text offers on.
          if (channel == 'sms' && category == kPromotional)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                kSmsMarketingWording,
                key: const Key('sms_consent_wording'),
                style: TextStyle(fontSize: SgText.sizeSmall),
              ),
            ),
        ],
      ),
      value: on,
      onChanged: fixed || saving ? null : (v) => _toggle(channel, category, v),
    );
  }

  Widget _section(String heading, String? note, List<Widget> rows) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(
              heading,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                note,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: SgText.sizeSmall,
                ),
              ),
            ),
          ...rows,
        ],
      ),
    );
  }

  List<Widget> _body(NotificationPrefs prefs) {
    final transactional = <Widget>[
      for (final channel in const ['in_app', 'push'])
        if (prefs.has(channel, kTransactional))
          _row(
            channel: channel,
            category: kTransactional,
            title: _channelNames[channel]!,
            subtitle: sgStrings(context).alwaysOnRides,
            fixed: true,
          ),
    ];
    final promotional = <Widget>[
      for (final channel in const ['push', 'sms', 'email', 'in_app'])
        if (prefs.has(channel, kPromotional))
          _row(
            channel: channel,
            category: kPromotional,
            title: _channelNames[channel]!,
            fixed: prefs.isLocked(channel, kPromotional),
          ),
    ];
    final whatsapp = <Widget>[
      if (prefs.has('whatsapp', kTransactional))
        _row(
          channel: 'whatsapp',
          category: kTransactional,
          title: sgStrings(context).rideUpdatesWhatsapp,
          fixed: prefs.isLocked('whatsapp', kTransactional),
        ),
      if (prefs.has('whatsapp', kPromotional))
        _row(
          channel: 'whatsapp',
          category: kPromotional,
          title: sgStrings(context).offersWhatsapp,
          fixed: prefs.isLocked('whatsapp', kPromotional),
        ),
    ];
    return [
      if (_error != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Text(
            _error!,
            key: const Key('prefs_error'),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      if (transactional.isNotEmpty)
        _section(sgStringsNow().npRideUpdates, null, transactional),
      if (promotional.isNotEmpty)
        _section(
          sgStringsNow().npOffers,
          sgStringsNow().npOffersNote,
          promotional,
        ),
      if (whatsapp.isNotEmpty) _section('WhatsApp', null, whatsapp),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          sgStringsNow().npTitle,
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: scheme.surface,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _failed
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      sgStringsNow().npLoadFailed,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      key: const Key('prefs_retry'),
                      onPressed: _load,
                      child: Text(sgStrings(context).tryAgain),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              children: [if (_phoneOff) _phoneOffCard(), ..._body(_prefs!)],
            ),
    );
  }
}
