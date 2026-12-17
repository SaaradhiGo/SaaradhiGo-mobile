// The bottom bar on Help & Support, Privacy and Edit profile: History opens the
// rides list, not Home. The Home under the pushed screen used to be reused with
// its old tab.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/providers/history_provider.dart';
import 'package:saaradhigo_rider/providers/remote_config_provider.dart';
import 'package:saaradhigo_rider/providers/wallet_provider.dart';
import 'package:saaradhigo_rider/screens/home/home_screen.dart';
import 'package:saaradhigo_rider/screens/profile/help_support_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/screen_test_harness.dart';

Future<GoRouter> _pump(WidgetTester tester) async {
  usePhoneSurface(tester);
  SharedPreferences.setMockInitialValues({});
  final auth = AuthProvider();
  await auth.initializationFuture;
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(path: '/home', builder: (_, state) => buildHomeRoute(state)),
      GoRoute(path: '/help', builder: (_, _) => const HelpSupportScreen()),
    ],
  );
  await tester.pumpWidget(
    wrapWithRiderProviders(
      auth: auth,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => HistoryProvider()),
          ChangeNotifierProvider(create: (_) => WalletProvider()),
          ChangeNotifierProvider(create: (_) => RemoteConfigProvider()),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    ),
  );
  await _settle(tester);
  return router;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(stubStartupPluginChannels);

  testWidgets('Help: History opens the rides list, then Home opens Home', (
    tester,
  ) async {
    final router = await _pump(tester);
    expect(find.text('Where to?'), findsOneWidget);
    router.push('/help');
    await _settle(tester);
    await tester.tap(find.text('History'));
    await _settle(tester);
    expect(find.text('Where to?'), findsNothing);
    expect(find.text('Your rides'), findsOneWidget);

    // From Help again, Home must show Home even though History was open.
    router.push('/help');
    await _settle(tester);
    await tester.tap(find.text('Home').last);
    await _settle(tester);
    expect(find.text('Where to?'), findsOneWidget);
  });
}
