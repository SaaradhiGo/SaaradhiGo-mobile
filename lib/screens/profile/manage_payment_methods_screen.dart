import '../home/home_screen.dart' show goHomeTab;
import '../../ui/appearance_settings.dart' show sgStrings;
import '../../ui/trip_widgets.dart' show receiptMoney;
import '../components/market_overlays.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../utils/money.dart' show minusStyle;

import '../../services/card_methods_service.dart';

import '../../providers/wallet_provider.dart';

import '../../ui/sg_tokens.dart';
import '../../ui/sg_text.dart';
import '../../l10n/current_strings.dart';

class ManagePaymentMethodsScreen extends StatefulWidget {
  const ManagePaymentMethodsScreen({super.key, this.cards});

  /// The saved-card calls; replaced in tests.
  final CardMethodsService? cards;

  @override
  State<ManagePaymentMethodsScreen> createState() =>
      _ManagePaymentMethodsScreenState();
}

class _ManagePaymentMethodsScreenState
    extends State<ManagePaymentMethodsScreen> {
  late final CardMethodsService _service = widget.cards ?? CardMethodsService();
  List<SavedCard> _cards = const [];
  bool _loaded = false;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    // US riders have saved cards; India shows the wallet instead.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !marketOf(context, listen: false).hasWallet) {
        _load();
      }
    });
  }

  /// Reads the saved cards. [added] is a card the server just confirmed: it
  /// stays on the list even if the list call comes back a beat before it.
  Future<void> _load({SavedCard? added}) async {
    final r = await _service.list();
    if (!mounted) return;
    setState(() {
      _loaded = true;
      if (r.ok) {
        _cards = [
          ...r.value!,
          if (added != null && !r.value!.any((c) => c.id == added.id)) added,
        ];
      } else if (added != null && !_cards.any((c) => c.id == added.id)) {
        _cards = [..._cards, added];
      }
      _message = r.ok || r.missing ? null : r.message;
    });
  }

  Future<void> _run(Future<CardCall<Object>> Function() call) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    final r = await call();
    if (!mounted) return;
    final value = r.value;
    setState(() {
      _busy = false;
      // A closed sheet has an empty message: nothing to say.
      _message = r.ok || (r.message ?? '').isEmpty ? null : r.message;
      // The new card shows at once; the list call below confirms it.
      if (value is SavedCard && !_cards.any((c) => c.id == value.id)) {
        _cards = [..._cards, value];
      }
    });
    // After every change (add, default, remove) the list is read again.
    if (r.ok || r.missing) {
      await _load(added: value is SavedCard ? value : null);
    }
  }

  Future<void> _confirmRemove(SavedCard card) async {
    final l = sgStrings(context);
    final name = l.pmCardName(cardBrandLabel(card.brand), card.last4);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.pmRemoveTitle),
        content: Text(l.pmRemoveBody(name)),
        actions: [
          TextButton(
            key: const Key('pm_remove_no'),
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          TextButton(
            key: const Key('pm_remove_yes'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.remove),
          ),
        ],
      ),
    );
    if (yes == true) await _run(() => _service.remove(card.id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SgColors.bg200,
      appBar: AppBar(
        backgroundColor: SgColors.bg100.withValues(alpha: 0.80),
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              color: SgColors.bg200,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(Icons.arrow_back, color: SgColors.ink, size: 20),
              onPressed: () => context.pop(),
            ),
          ),
        ),
        title: Text(
          sgStringsNow().ltPaymentMethods,
          style: TextStyle(
            color: SgColors.ink,
            fontSize: SgText.sizeTitle,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: Consumer<WalletProvider>(
        builder: (context, provider, child) {
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                sgStringsNow().ltSavedMethods,
                style: TextStyle(
                  color: SgColors.inkMuted,
                  fontSize: SgText.sizeSmall,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              if (marketOf(context).hasWallet)
                _PaymentTile(
                  title: sgStrings(context).saaradhiWallet,
                  subtitle: sgStringsNow().ltBalance(
                    minusStyle(
                      receiptMoney(
                        provider.balance,
                        marketOf(context).currencyCode,
                      ),
                    ),
                  ),
                  icon: Icons.account_balance_wallet,
                  isWallet: true,
                  onTap: () {
                    goHomeTab(context, 2);
                  },
                ),
              if (!marketOf(context).hasWallet) ..._cardSection(context),
              // 18 Nov (owner): no "Add New Payment Method" button. Riders add a card when they
              // book (it is held for the locked fare); there is nothing saved to add to here.
            ],
          );
        },
      ),
    );
  }

  List<Widget> _cardSection(BuildContext context) {
    final l = sgStrings(context);
    return [
      if (_message != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            _message!,
            key: const Key('pm_message'),
            style: TextStyle(color: SgColors.danger, fontSize: SgText.sizeBody),
          ),
        ),
      if (_loaded && _cards.isEmpty)
        Text(
          key: const Key('pm_no_saved_cards'),
          l.pmNoSavedCards,
          style: TextStyle(color: SgColors.inkMuted, fontSize: SgText.sizeBody),
        ),
      for (final c in _cards) _cardTile(context, c),
      const SizedBox(height: 8),
      OutlinedButton(
        key: const Key('pm_add_card'),
        onPressed: _busy ? null : () => _run(_service.addCard),
        child: Text(l.pmAddCard),
      ),
      const SizedBox(height: 12),
      Text(
        l.pmUpdateHint,
        style: TextStyle(color: SgColors.inkMuted, fontSize: SgText.sizeSmall),
      ),
    ];
  }

  Widget _cardTile(BuildContext context, SavedCard c) {
    final l = sgStrings(context);
    return Container(
      key: Key('pm_card_${c.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SgColors.bg300,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.credit_card, color: SgColors.inkMuted, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l.pmCardName(cardBrandLabel(c.brand), c.last4),
                  style: TextStyle(
                    color: SgColors.ink,
                    fontSize: SgText.sizeBody,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (c.isDefault)
                Text(
                  l.pmDefaultTag,
                  key: Key('pm_default_${c.id}'),
                  style: TextStyle(
                    color: SgColors.goldText,
                    fontSize: SgText.sizeSmall,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l.pmCardExpiry(
              c.expMonth.toString().padLeft(2, '0'),
              c.expYear.toString(),
            ),
            style: TextStyle(
              color: SgColors.inkMuted,
              fontSize: SgText.sizeSmall,
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              if (!c.isDefault)
                TextButton(
                  key: Key('pm_set_default_${c.id}'),
                  onPressed: _busy
                      ? null
                      : () => _run(() => _service.setDefault(c.id)),
                  child: Text(l.pmSetDefault),
                ),
              TextButton(
                key: Key('pm_remove_${c.id}'),
                onPressed: _busy ? null : () => _confirmRemove(c),
                child: Text(l.remove),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.isWallet = false,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool isWallet;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isWallet ? SgColors.goldSoft : SgColors.bg300,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isWallet
                ? SgColors.goldText.withValues(alpha: 0.3)
                : Colors.transparent,
          ),
          boxShadow: [
            BoxShadow(
              color: SgColors.shadow.withValues(alpha: 0.04),
              blurRadius: 30,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isWallet ? SgColors.goldSoft : SgColors.bg200,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isWallet
                    ? SgColors.ink
                    : SgColors
                          .inkMuted, // 18 Nov: ink, not a gold glyph on grey
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: SgColors.ink,
                      fontSize: SgText.sizeBody,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  RichText(
                    text: TextSpan(
                      style: TextStyle(
                        color: SgColors.inkMuted,
                        fontSize: SgText.sizeSmall,
                      ),
                      children: [
                        if (isWallet)
                          TextSpan(text: sgStringsNow().ltBalancePrefix),
                        if (isWallet)
                          TextSpan(
                            text: subtitle.split(': ').last,
                            style: TextStyle(
                              color: SgColors.goldText,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        else
                          TextSpan(text: subtitle),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: SgColors.goldText, size: 20),
          ],
        ),
      ),
    );
  }
}
