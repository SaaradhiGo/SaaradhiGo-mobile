import 'core/cancel_notice.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'ui/sg_appearance.dart';
import 'ui/sg_text.dart';
import 'ui/sg_tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'dart:async';
import 'core/app_config.dart';
import 'core/market/app_http_client.dart';
import 'core/market/booking_refusal.dart';
import 'core/market/market_config_store.dart';
import 'core/market/market_hosts.dart';
import 'package:http/http.dart' as http;
import 'screens/components/market_overlays.dart';
import 'screens/components/misconfigured_build_screen.dart';

import 'providers/auth_provider.dart';
import 'providers/map_provider.dart';
import 'providers/history_provider.dart';
import 'providers/unpaid_trips_provider.dart';
import 'providers/wallet_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/remote_config_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' as riverpod;
import 'navigation/ride_navigation_handler.dart';
import 'state/lifecycle_observer.dart';
import 'navigation/notification_routes.dart';
import 'screens/home/trip_detail_screen.dart';
import 'state/ride_notifier.dart';
import 'state/ride_state.dart';

import 'screens/splash/splash_screen.dart';
import 'services/api_service.dart';
import 'navigation/session_end.dart';
import 'navigation/auth_gate.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/otp_verification_screen.dart';
import 'screens/auth/sign_up_details_screen.dart';
import 'screens/profile/about_screen.dart';
import 'screens/profile/profile_setup_screen.dart';
import 'screens/profile/referral_screen.dart';
import 'screens/profile/notification_preferences_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/home/rider_flow_screens.dart';
import 'screens/home/wallet_screen.dart';
import 'screens/home/payment_status_screen.dart';
import 'screens/home/notification_screen.dart';
import 'screens/home/route_map_screen.dart';
import 'screens/home/precise_pickup_screen.dart';
import 'screens/profile/privacy_security_screen.dart';
import 'screens/profile/edit_personal_information_screen.dart';
import 'screens/profile/help_support_screen.dart';
import 'screens/profile/manage_payment_methods_screen.dart';
import 'screens/profile/saved_places_screen.dart';
import 'screens/profile/trusted_contacts_screen.dart';
import 'screens/home/add_money_screen.dart';
import 'screens/home/payment_success_screen.dart';

import 'screens/components/sync_overlay.dart';
import 'screens/components/cancelled_overlay.dart';
import 'screens/components/payment_pending_banner.dart';

import 'services/push_notification_service.dart';
import 'services/ongoing_ride_notification_service.dart';
import 'services/ride_foreground_link.dart';
import 'core/maps/map_style.dart';
import 'l10n/current_strings.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint("Firebase background init error: $e");
  }
}

void main() {
  // ONE interceptor for every API call: http.runWithClient makes both the top-level
  // http.get(...) calls and every http.Client() use AppHttpClient, which adds the
  // X-App-* headers and watches for 426 APP_UPDATE_REQUIRED. The binding and
  // runApp must share this zone.
  AppHttpClient.tokenRefresher = () => ApiService().refreshAccessToken();
  http.runWithClient(_main, () => AppHttpClient());
}

Future<void> _main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = riverpod.ProviderContainer();

  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    await PushNotificationService.initialize(container);
    await OngoingRideNotificationService.initialize();
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
  }
  // Optional. `assets/.env` is gitignored and no longer declared in pubspec, so a
  // release build has no such file and must not die looking for one -- its
  // configuration comes from --dart-define. Local development can still drop a
  // .env in place and it will be picked up.
  try {
    await dotenv.load(fileName: 'assets/.env');
  } on Object catch (e) {
    debugPrint(
      'No assets/.env loaded (${e.runtimeType}); '
      'using --dart-define configuration.',
    );
  }

  // Refuse to run a release build that was compiled without its environment, or
  // one pointed at a dev/staging host. A store build silently talking to QA would
  // let riders book rides that do not exist.
  final misconfiguration = AppConfig.misconfiguration;
  if (misconfiguration != null) {
    runApp(MisconfiguredBuildScreen(reason: misconfiguration));
    return;
  }
  // Market config: the cached copy is read before the first frame (local, fast);
  // the fresh fetch is NOT awaited, so a slow or failed fetch never delays
  // start-up. Built-in defaults equal today's India behaviour.
  await MarketHosts.instance.restore();
  unawaited(MarketHosts.instance.fetch());
  await MarketConfigStore.instance.restoreCached();
  final prefs = await SharedPreferences.getInstance();
  // A signed-in rider's own country, before the first area check (not the cache's).
  if ((prefs.getString('access_token') ?? '').isNotEmpty) {
    await MarketConfigStore.instance.alignToSession(
      prefs.getString('profile_country_code'),
    );
  }
  unawaited(MarketConfigStore.instance.refresh());
  // Theme and language before the first frame, so nothing flashes. The
  // languages offered follow the market (India te/hi/en, US en/es), and
  // re-follow it whenever it changes (the country on sign-in, the account's).
  await SgAppearance.instance.restore(
    prefs,
    null,
    MarketConfigStore.instance.current.countryCode,
  );
  MarketConfigStore.instance.addListener(
    () => SgAppearance.instance.setMarket(
      MarketConfigStore.instance.current.countryCode,
    ),
  );
  // Spanish month and weekday names for trip dates (MarketDates).
  try {
    await initializeDateFormatting('es');
  } catch (_) {}
  SgAppearance.onLanguagePicked = (code) {
    final token = prefs.getString('access_token');
    if (token == null || token.isEmpty) return;
    unawaited(ApiService().patchPreferredLanguage(code));
  };
  SgAppearance.onThemePicked = (wire) {
    final token = prefs.getString('access_token');
    if (token == null || token.isEmpty) return;
    unawaited(ApiService().patchPreferredTheme(wire));
  };
  // The light basemap, before the first map is drawn.
  await loadLightMapStyle();
  final isFirstLaunch = prefs.getBool('isFirstLaunch') ?? true;
  final token = prefs.getString('access_token');
  final isLoggedIn = token != null && token.isNotEmpty;
  final initialLocation = launchLocation(
    firstLaunch: isFirstLaunch,
    token: token,
    fullName: prefs.getString('profile_full_name'),
  );

  runApp(
    // Wrapped so a non-production build is identifiable in the hand.
    EnvironmentBadge(
      child: riverpod.UncontrolledProviderScope(
        container: container,
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider<MarketConfigStore>.value(
              value: MarketConfigStore.instance,
            ),
            ChangeNotifierProvider(
              create: (_) => AuthProvider(market: MarketConfigStore.instance),
            ),
            ChangeNotifierProvider(
              create: (_) => MapProvider(container: container),
            ),
            ChangeNotifierProvider(create: (_) => HistoryProvider()),
            ChangeNotifierProvider(
              create: (_) => UnpaidTripsProvider(refreshOnResume: true),
            ),
            ChangeNotifierProvider(create: (_) => WalletProvider()),
            ChangeNotifierProvider(create: (_) => NotificationProvider()),
            // Pulls server-controlled feature flags (e.g. whether wallet
            // top-ups are enabled). Fires off the fetch immediately so
            // the wallet screen has the right posture by the time the
            // user navigates to it; safe defaults are used until the
            // response lands.
            ChangeNotifierProvider(
              create: (_) => RemoteConfigProvider()..fetch(),
            ),
          ],
          child: SaaradhiGoApp(
            isFirstLaunch: isFirstLaunch,
            isLoggedIn: isLoggedIn,
            initialLocation: initialLocation,
          ),
        ),
      ),
    ),
  );
}

class SaaradhiGoApp extends StatefulWidget {
  final bool isFirstLaunch;
  final bool isLoggedIn;

  /// From [launchLocation]; null works it out from the two flags above.
  final String? initialLocation;

  const SaaradhiGoApp({
    super.key,
    required this.isFirstLaunch,
    required this.isLoggedIn,
    this.initialLocation,
  });

  @override
  State<SaaradhiGoApp> createState() => _SaaradhiGoAppState();
}

class _SaaradhiGoAppState extends State<SaaradhiGoApp> {
  // Built once: a theme or language change rebuilds the app and must not
  // reset where the rider is.
  late final GoRouter router = _buildRouter();

  StreamSubscription<void>? _sessionSub;

  @override
  void initState() {
    super.initState();
    // A refused session ends here: forget the profile and go to Log in with
    // the reason, instead of leaving screens waiting on calls that fail.
    _sessionSub = goToLoginOnSessionEnd(
      router,
      beforeGo: () async {
        if (mounted) await context.read<AuthProvider>().logout();
      },
    );
  }

  @override
  void dispose() {
    _sessionSub?.cancel();
    super.dispose();
  }

  bool get isFirstLaunch => widget.isFirstLaunch;
  bool get isLoggedIn => widget.isLoggedIn;

  GoRouter _buildRouter() {
    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation:
          widget.initialLocation ??
          (isFirstLaunch ? '/splash' : (isLoggedIn ? '/home' : '/login')),
      // A guest opening a screen that needs an account goes to sign-in.
      redirect: (context, state) => guestRedirect(state.uri),
      routes: <RouteBase>[
        GoRoute(
          path: '/splash',
          builder: (BuildContext context, GoRouterState state) =>
              const SplashScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (BuildContext context, GoRouterState state) => LoginScreen(
            sessionExpired: state.uri.queryParameters['expired'] == '1',
            accountDeleted: state.uri.queryParameters['deleted'] == '1',
            returnReason: SignInReason.values
                .where((r) => r.name == state.uri.queryParameters['return'])
                .firstOrNull,
            next: state.uri.queryParameters['next'],
            startInEmail: state.uri.queryParameters['mode'] == 'email',
          ),
        ),
        GoRoute(
          path: '/otp',
          builder: (BuildContext context, GoRouterState state) {
            final args = OtpArgs.from(state.extra);
            return OtpVerificationScreen(
              phoneNumber: args.phone,
              signUp: args.signUp,
            );
          },
        ),
        GoRoute(
          path: '/sign-up-details',
          builder: (BuildContext context, GoRouterState state) {
            final args = state.extra;
            if (args is! SignUpArgs) return const LoginScreen();
            return SignUpDetailsScreen(
              phone: args.phone,
              phoneProof: args.phoneProof,
              noAccountUnderSignIn: args.noAccountUnderSignIn,
            );
          },
        ),
        GoRoute(
          path: '/profile-setup',
          builder: (BuildContext context, GoRouterState state) =>
              const ProfileSetupScreen(),
        ),
        GoRoute(
          path: '/home',
          builder: (BuildContext context, GoRouterState state) =>
              buildHomeRoute(state),
        ),
        GoRoute(
          path: '/notifications',
          builder: (BuildContext context, GoRouterState state) =>
              const NotificationScreen(),
        ),
        GoRoute(
          path: '/trip/:id',
          builder: (BuildContext context, GoRouterState state) =>
              TripDetailScreen(
                tripId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
              ),
        ),
        GoRoute(
          path: '/chat/:id',
          builder: (BuildContext context, GoRouterState state) => TripChatRoute(
            tripId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
          ),
        ),
        GoRoute(
          path: '/privacy-security',
          builder: (BuildContext context, GoRouterState state) =>
              const PrivacySecurityScreen(),
        ),
        GoRoute(
          path: '/notification-preferences',
          builder: (BuildContext context, GoRouterState state) =>
              const NotificationPreferencesScreen(),
        ),
        GoRoute(
          path: '/personal-info',
          builder: (BuildContext context, GoRouterState state) =>
              const EditPersonalInformationScreen(),
        ),
        GoRoute(
          path: '/refer',
          builder: (BuildContext context, GoRouterState state) =>
              const ReferralScreen(),
        ),
        GoRoute(
          path: '/about',
          builder: (BuildContext context, GoRouterState state) =>
              const AboutScreen(),
        ),
        GoRoute(
          path: '/help-support',
          builder: (BuildContext context, GoRouterState state) =>
              const HelpSupportScreen(),
        ),
        GoRoute(
          path: '/saved-places',
          builder: (BuildContext context, GoRouterState state) {
            final map = context.read<MapProvider>();
            return SavedPlacesScreen(
              service: map.placesService,
              onChanged: map.setSavedPlaces,
              near: map.pickupLocation?.latLng,
            );
          },
        ),
        GoRoute(
          path: '/trusted-contacts',
          builder: (BuildContext context, GoRouterState state) =>
              const TrustedContactsScreen(pickContact: pickNativeContact),
        ),
        GoRoute(
          path: '/payment-methods',
          builder: (BuildContext context, GoRouterState state) =>
              const ManagePaymentMethodsScreen(),
        ),
        GoRoute(
          path: '/set-destination',
          builder: (BuildContext context, GoRouterState state) =>
              const SetDestinationScreen(),
        ),
        GoRoute(
          path: '/route-map',
          builder: (BuildContext context, GoRouterState state) =>
              const RouteMapScreen(),
        ),
        GoRoute(
          path: '/precise-pickup',
          builder: (BuildContext context, GoRouterState state) =>
              const PrecisePickupScreen(),
        ),
        GoRoute(
          path: '/searching-driver',
          builder: (BuildContext context, GoRouterState state) =>
              const SearchingDriverScreen(),
        ),
        GoRoute(
          path: '/driver-found',
          builder: (BuildContext context, GoRouterState state) =>
              const DriverFoundScreen(),
        ),
        GoRoute(
          path: '/tracking',
          builder: (BuildContext context, GoRouterState state) =>
              const FullMapTrackingScreen(),
        ),
        GoRoute(
          path: '/ride-summary',
          builder: (BuildContext context, GoRouterState state) =>
              const RidePaymentSummaryScreen(),
        ),
        GoRoute(
          path: '/rate-driver',
          builder: (BuildContext context, GoRouterState state) {
            final extra = state.extra is Map ? state.extra as Map : const {};
            return RateReviewDriverScreen(
              tripId: extra['trip_id']?.toString(),
              driverName: extra['driver_name']?.toString(),
              vehicleLine: extra['vehicle_line']?.toString(),
              fareText: extra['fare_text']?.toString(),
              method: extra['method']?.toString(),
              paid: extra['paid'] != false,
              detail: extra['detail']?.toString() ?? '',
            );
          },
        ),
        GoRoute(
          path: '/add-money',
          builder: (BuildContext context, GoRouterState state) =>
              const AddMoneyScreen(),
        ),
        GoRoute(
          path: '/wallet',
          builder: (BuildContext context, GoRouterState state) =>
              const WalletScreen(),
        ),
        GoRoute(
          path: '/payment-status',
          builder: (BuildContext context, GoRouterState state) {
            final extra = state.extra as Map<String, dynamic>? ?? {};
            final amountVal = extra['amount'];
            final newBalanceVal = extra['new_balance'];
            return PaymentStatusScreen(
              status: extra['status'] ?? 'success',
              amount: amountVal is double
                  ? amountVal
                  : (amountVal is num
                        ? amountVal.toDouble()
                        : double.tryParse(amountVal?.toString() ?? '')),
              transactionId: extra['transaction_id']?.toString(),
              newBalance: newBalanceVal is double
                  ? newBalanceVal
                  : (newBalanceVal is num
                        ? newBalanceVal.toDouble()
                        : double.tryParse(newBalanceVal?.toString() ?? '')),
              errorMessage: extra['error_message']?.toString(),
            );
          },
        ),
        GoRoute(
          path: '/payment-success',
          builder: (BuildContext context, GoRouterState state) =>
              const PaymentSuccessScreen(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SgAppearanceScope(
      builder: (context, appearance) => RideNavigationHandler(
        router: router,
        child: LifecycleObserver(
          child: MaterialApp.router(
            // The name shown in the Android task switcher. Was 'VahanGo'
            // while the launcher label said SaaradhiGo.
            title: 'SaaradhiGo',
            debugShowCheckedModeBanner: false,
            builder: (context, child) {
              // The type scale's size class, from the window (Tier 1).
              return AnnotatedRegion<SystemUiOverlayStyle>(
                // Status-bar icons follow the theme app-wide (dark on light
                // pages, light on dark); the home map sets its own inside.
                value: sgOverlayStyle(
                  Theme.of(context).brightness == Brightness.dark,
                ),
                child: SgSizeScope(
                  child: MarketOverlays(
                    // Paid the trip that refused the booking: send it again.
                    onRebook: () async {
                      final problem = await rebookAfterPaying(
                        context.read<MapProvider>(),
                        (location) => router.push(location),
                      );
                      if (problem != null) {
                        BookingRefusalState.instance.reportMessage(
                          kUnpaidLastTrip,
                          problem,
                        );
                      }
                    },
                    child: riverpod.Consumer(
                      builder: (context, ref, _) {
                        // Wire the foreground-service notification into ride
                        // lifecycle. Listener is attached once per Consumer
                        // build and persists for the app's lifetime — without
                        // it the rider's app gets killed mid-trip on Xiaomi /
                        // Vivo / Oppo / Realme.
                        wireRideForegroundService(ref);

                        final rideState = ref.watch(rideNotifierProvider);
                        final pending =
                            rideState.status == RideStatus.paymentPending;
                        // A past trip still to pay, at any age (17 Dec), never
                        // over the live trip's own banner.
                        final unpaid = context.watch<UnpaidTripsProvider>();
                        final owed = owedBannerTrip(rideState.status, unpaid);
                        return Stack(
                          children: [
                            if (child != null)
                              // The payment banner takes its own room above the
                              // screen instead of covering its header (it hid
                              // the home header's theme and language buttons).
                              // Not on the receipt itself, which says the same.
                              ListenableBuilder(
                                listenable: Listenable.merge([
                                  router.routerDelegate,
                                  CancelNoticeState.instance,
                                ]),
                                // One shape always (a Column), so the router's
                                // navigator never moves in the tree.
                                builder: (context, _) {
                                  final show = pending && !_onReceipt(router);
                                  final showOwed = !show && owed != null;
                                  final cancel =
                                      CancelNoticeState.instance.value;
                                  return Column(
                                    children: [
                                      if (cancel != null)
                                        CancelNoticeBanner(cancel),
                                      if (show)
                                        PaymentPendingBanner(
                                          onOpen: () =>
                                              router.go('/ride-summary'),
                                        ),
                                      if (showOwed)
                                        PaymentPendingBanner(
                                          key: const Key('unpaid_trip_banner'),
                                          message:
                                              sgStringsNow().ltPastRideWaiting,
                                          actionLabel: owed.payLabel,
                                          onOpen: unpaid.payingTripId != null
                                              ? null
                                              : () => payUnpaidTrip(
                                                  context,
                                                  unpaid,
                                                  owed.tripId,
                                                ),
                                        ),
                                      Expanded(
                                        child: MediaQuery.removePadding(
                                          context: context,
                                          removeTop:
                                              show ||
                                              showOwed ||
                                              cancel != null,
                                          child: child,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            if (rideState.isSyncing) const SyncOverlay(),
                            if (rideState.showCancelledOverlay)
                              const CancelledOverlay(),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              );
            },
            theme: sgTheme(SgPalette.light),
            darkTheme: sgTheme(SgPalette.dark),
            themeMode: appearance.themeMode,
            locale: appearance.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            routerConfig: router,
            scrollBehavior: const MaterialScrollBehavior().copyWith(
              dragDevices: {
                PointerDeviceKind.mouse,
                PointerDeviceKind.touch,
                PointerDeviceKind.stylus,
                PointerDeviceKind.unknown,
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// True while the receipt is the screen on top (pushed or gone to).
bool _onReceipt(GoRouter router) {
  final c = router.routerDelegate.currentConfiguration;
  return c.isNotEmpty && c.last.matchedLocation == '/ride-summary';
}
