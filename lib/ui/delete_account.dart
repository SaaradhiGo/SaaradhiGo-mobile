import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import 'appearance_settings.dart' show sgStrings;
import 'sg_banner.dart';
import 'sg_text.dart';
import 'sg_tokens.dart';

/// "Delete your account?", then delete, sign out and go to Log in. The Account
/// screen and Privacy and security share it.
Future<void> confirmDeleteAccount(BuildContext context) async {
  final l = sgStrings(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: SgColors.bg100,
      title: Text(l.deleteAccountTitle, style: SgText.title),
      content: Text(l.deleteAccountBody, style: SgText.body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: Text(l.cancel, style: SgText.body),
        ),
        TextButton(
          key: const Key('account_delete_confirm'),
          onPressed: () => Navigator.pop(c, true),
          child: Text(
            l.deleteAccountConfirm,
            style: SgText.body.copyWith(
              color: SgColors.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
  if (yes != true || !context.mounted) return;
  final ok = await ApiService().deleteMyAccount();
  if (!context.mounted) return;
  if (!ok) {
    showSgBanner(context, l.deleteAccountFailed, error: true);
    return;
  }
  await context.read<AuthProvider>().logout();
  if (!context.mounted) return;
  context.go('/login');
}
