import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_te.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('en', 'US'),
    Locale('es'),
    Locale('hi'),
    Locale('te'),
  ];

  /// Home header sun/moon button, shown in the light theme
  ///
  /// In en, this message translates to:
  /// **'Switch to dark theme'**
  String get themeSwitchToDark;

  /// Home header sun/moon button, shown in the dark theme
  ///
  /// In en, this message translates to:
  /// **'Switch to light theme'**
  String get themeSwitchToLight;

  /// Account row and sheet title: choose the colour theme.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// Theme option: dark.
  ///
  /// In en, this message translates to:
  /// **'Dark (black and gold)'**
  String get themeDark;

  /// Theme option: light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// Theme option: follow the device setting.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get themeAutomatic;

  /// Subtitle under the Automatic theme option.
  ///
  /// In en, this message translates to:
  /// **'Follows your phone'**
  String get themeAutomaticHint;

  /// Account row and sheet title: choose the app language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Language option, shown in its own script.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Language option, shown in its own script.
  ///
  /// In en, this message translates to:
  /// **'తెలుగు'**
  String get languageTelugu;

  /// Language option, shown in its own script.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get languageHindi;

  /// Sign-in: heading above the three language tiles.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get langChooseTitle;

  /// Sign-in: heading above the phone field.
  ///
  /// In en, this message translates to:
  /// **'Your mobile number'**
  String get phoneTitle;

  /// Sign-in: hint in the empty phone field.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get phoneHint;

  /// Sign-in: primary button that asks for an SMS code.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCode;

  /// Sign-in: label above the country choice (India or United States).
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get signInCountry;

  /// Sign-in: country option, India (+91).
  ///
  /// In en, this message translates to:
  /// **'India'**
  String get countryIndia;

  /// Sign-in: country option, USA (+1).
  ///
  /// In en, this message translates to:
  /// **'United States'**
  String get countryUnitedStates;

  /// Sign-in: heading above the one number field.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number'**
  String get signInHeading;

  /// Sign-in: primary button that asks for the code (phone) or signs in (email).
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get signInContinue;

  /// Sign-in: label of the globe button that opens the language sheet.
  ///
  /// In en, this message translates to:
  /// **'Change language'**
  String get changeLanguage;

  /// Sign-in: label of the +91 prefix button that opens the country sheet.
  ///
  /// In en, this message translates to:
  /// **'Change country code'**
  String get changeCountry;

  /// Sign-in: switch to email and password.
  ///
  /// In en, this message translates to:
  /// **'Use email instead'**
  String get useEmail;

  /// Sign-in: switch back to the phone number.
  ///
  /// In en, this message translates to:
  /// **'Use mobile number instead'**
  String get useMobile;

  /// Sign-in: small print under the button.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to the Terms of Service and Privacy Policy.'**
  String get termsLine;

  /// Sign-in, phone mode: SMS consent line above the terms line.
  ///
  /// In en, this message translates to:
  /// **'Msg & data rates may apply.'**
  String get smsConsentLine;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'PAID BY CASH'**
  String get paidByCash;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'PAID FROM WALLET'**
  String get paidFromWallet;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'PAID BY CARD'**
  String get paidByCard;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'PAID BY UPI'**
  String get paidByUpi;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'PAID BY NETBANKING'**
  String get paidByNetbanking;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'PAID ONLINE'**
  String get paidOnline;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'FARE BY CASH'**
  String get fareByCash;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'FARE FROM WALLET'**
  String get fareFromWallet;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'FARE BY CARD'**
  String get fareByCard;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'FARE BY UPI'**
  String get fareByUpi;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'FARE BY NETBANKING'**
  String get fareByNetbanking;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'FARE ONLINE'**
  String get fareOnline;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'FARE'**
  String get fareLabel;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paidBadge;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'Higher demand right now'**
  String get higherDemand;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'Why are you cancelling?'**
  String get cancelWhyTitle;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'Keep my ride'**
  String get keepMyRide;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'Pay by'**
  String get payByTitle;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get okButton;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'POLICIES AND INFORMATION'**
  String get policiesHeading;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'Error: Invalid Trip ID format.'**
  String get invalidTripId;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'Error: No active trip ID found. Please refresh.'**
  String get noActiveTripId;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'The receipt is not ready yet.'**
  String get receiptNotReady;

  /// Shown on proof screens; moved out of code.
  ///
  /// In en, this message translates to:
  /// **'Failed to pick image. Please check permissions.'**
  String get pickImageFailed;

  /// Sign-in: link to the terms of service.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get termsLink;

  /// Sign-in: link to the privacy policy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyLink;

  /// Sign-in, email mode: section title.
  ///
  /// In en, this message translates to:
  /// **'Your email'**
  String get signInEmailTitle;

  /// Sign-in, phone mode: eyebrow label.
  ///
  /// In en, this message translates to:
  /// **'PHONE NUMBER'**
  String get phoneNumberLabel;

  /// Sign-in, email mode: eyebrow label.
  ///
  /// In en, this message translates to:
  /// **'EMAIL'**
  String get emailLabel;

  /// Sign-in, email mode: submit button.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInButton;

  /// Sign-in: operator two-step code hint.
  ///
  /// In en, this message translates to:
  /// **'6-digit authenticator code'**
  String get mfaCodeHint;

  /// Sign-in: generic failure.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in'**
  String get signInFailed;

  /// Sign-in: password reset confirmation.
  ///
  /// In en, this message translates to:
  /// **'If that address belongs to an account, we have sent a reset link.'**
  String get resetLinkSent;

  /// Sign-in: code request failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to request OTP. Please try again.'**
  String get otpRequestFailed;

  /// Verify code: heading.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get verifyTitle;

  /// Verify code: where the SMS went.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {phone}'**
  String verifySentTo(String phone);

  /// Verify code: resend countdown, e.g. 0:42.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {time}'**
  String verifyResendIn(String time);

  /// Verify code: resend button.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get verifyResend;

  /// Verify code: primary button.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyButton;

  /// Verify code: go back and edit the phone number.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get changeNumber;

  /// Home headline with the rider's first name.
  ///
  /// In en, this message translates to:
  /// **'Where are you going, {name}?'**
  String homeHeadlineNamed(String name);

  /// Home headline when the name is unknown.
  ///
  /// In en, this message translates to:
  /// **'Where are you going?'**
  String get homeHeadline;

  /// Home: tag on the pickup row when it is the current location.
  ///
  /// In en, this message translates to:
  /// **'You are here'**
  String get youAreHere;

  /// Home: hint in the empty pickup field.
  ///
  /// In en, this message translates to:
  /// **'Enter pickup point'**
  String get pickupHint;

  /// Home: hint in the destination field.
  ///
  /// In en, this message translates to:
  /// **'Search destination'**
  String get searchDestination;

  /// Home: section eyebrow above the fare cards.
  ///
  /// In en, this message translates to:
  /// **'Fares from here, right now'**
  String get faresFromHere;

  /// Home: the lock-icon promise line.
  ///
  /// In en, this message translates to:
  /// **'Locked when you book. It changes only if your trip changes.'**
  String get fareLockLine;

  /// Home: fare card when quoting failed.
  ///
  /// In en, this message translates to:
  /// **'Tap to see fares'**
  String get tapToSeeFares;

  /// Bottom tab: home / book a ride.
  ///
  /// In en, this message translates to:
  /// **'Ride'**
  String get tabRide;

  /// Bottom tab: ride history.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get tabTrips;

  /// Bottom tab: profile and settings.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get tabAccount;

  /// Account row: open the wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get wallet;

  /// Every fare: heading with the number of classes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 way to get there} other{{count} ways to get there}}'**
  String waysToGo(int count);

  /// Every fare: tag on the lowest fare.
  ///
  /// In en, this message translates to:
  /// **'Cheapest'**
  String get tagCheapest;

  /// Every fare: tag on the lowest pickup time.
  ///
  /// In en, this message translates to:
  /// **'Fastest'**
  String get tagFastest;

  /// Every fare: primary button.
  ///
  /// In en, this message translates to:
  /// **'Book {name} · {fare}'**
  String bookClass(String name, String fare);

  /// Every fare: button before a class is chosen.
  ///
  /// In en, this message translates to:
  /// **'Select a ride'**
  String get selectRide;

  /// Change action (payment method).
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// Payment method: cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get payCash;

  /// Payment method: wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get payWallet;

  /// Payment method: online.
  ///
  /// In en, this message translates to:
  /// **'UPI / card'**
  String get payOnline;

  /// Fare ticket: eyebrow.
  ///
  /// In en, this message translates to:
  /// **'Your fare ticket'**
  String get fareTicket;

  /// Fare ticket: the lock promise.
  ///
  /// In en, this message translates to:
  /// **'Locked when you book. It changes only if your trip changes.'**
  String get fareLocked;

  /// Fare ticket: pickup row label.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get pickupLabel;

  /// Fare ticket: drop row label.
  ///
  /// In en, this message translates to:
  /// **'Drop'**
  String get dropLabel;

  /// Fare ticket: edit the pickup.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// Fare ticket: hint after Edit.
  ///
  /// In en, this message translates to:
  /// **'Drag the map to move your pickup'**
  String get dragToMove;

  /// Fare ticket: opens the breakdown.
  ///
  /// In en, this message translates to:
  /// **'See how {fare} is worked out'**
  String seeHowWorkedOut(String fare);

  /// Fare ticket: primary button.
  ///
  /// In en, this message translates to:
  /// **'Confirm pickup and book'**
  String get confirmAndBook;

  /// Finding: heading.
  ///
  /// In en, this message translates to:
  /// **'Finding your {name}'**
  String findingClass(String name);

  /// Finding: checklist line.
  ///
  /// In en, this message translates to:
  /// **'Fare locked at {fare}'**
  String fareLockedAt(String fare);

  /// Finding: current checklist line.
  ///
  /// In en, this message translates to:
  /// **'Waiting for one to accept'**
  String get waitingAccept;

  /// Finding: note.
  ///
  /// In en, this message translates to:
  /// **'You can close the app; we will notify you.'**
  String get closeAppNote;

  /// Note under a cancel action when cancelling costs nothing.
  ///
  /// In en, this message translates to:
  /// **'Free to cancel'**
  String get freeToCancel;

  /// Finding: secondary button.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get cancelRequest;

  /// A number of minutes, e.g. the pickup ETA.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String minutesShort(int n);

  /// Arriving: under the ETA, or alone without one.
  ///
  /// In en, this message translates to:
  /// **'{name} is on the way'**
  String driverOnWay(String name);

  /// Arriving: the driver is at the pickup.
  ///
  /// In en, this message translates to:
  /// **'{name} has arrived'**
  String driverArrived(String name);

  /// Stand-in when the driver's name is unknown.
  ///
  /// In en, this message translates to:
  /// **'Your driver'**
  String get yourDriver;

  /// Arriving: label on the PIN panel.
  ///
  /// In en, this message translates to:
  /// **'Ride PIN'**
  String get ridePin;

  /// Arriving: under the PIN label.
  ///
  /// In en, this message translates to:
  /// **'Tell it to your driver in the car'**
  String get ridePinHint;

  /// Call the driver.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get call;

  /// Message the driver.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get message;

  /// Open the safety sheet.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get safety;

  /// Arriving: cancel link.
  ///
  /// In en, this message translates to:
  /// **'Cancel ride'**
  String get cancelRide;

  /// On trip: arrival estimate; the word about is required.
  ///
  /// In en, this message translates to:
  /// **'Arriving about {time}'**
  String arrivingAbout(String time);

  /// On trip: past the estimate.
  ///
  /// In en, this message translates to:
  /// **'Arriving soon'**
  String get arrivingSoon;

  /// On trip: minutes left.
  ///
  /// In en, this message translates to:
  /// **'{n} min left'**
  String minutesLeft(int n);

  /// On trip: when no estimate exists.
  ///
  /// In en, this message translates to:
  /// **'On the way to {place}'**
  String onTheWayTo(String place);

  /// On trip: the fare is locked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get locked;

  /// On trip: after the trip ends.
  ///
  /// In en, this message translates to:
  /// **'View summary'**
  String get viewSummary;

  /// Receipt: left tile.
  ///
  /// In en, this message translates to:
  /// **'Your ticket said'**
  String get ticketSaid;

  /// Receipt: right tile.
  ///
  /// In en, this message translates to:
  /// **'Trip cost'**
  String get tripCost;

  /// Receipt: when the two match.
  ///
  /// In en, this message translates to:
  /// **'Exactly what you were quoted'**
  String get exactlyQuoted;

  /// Receipt: promo difference line.
  ///
  /// In en, this message translates to:
  /// **'Promotion'**
  String get promotion;

  /// Receipt: a difference the API does not explain.
  ///
  /// In en, this message translates to:
  /// **'Difference {amount}: the reason is not available yet'**
  String differenceUnexplained(String amount);

  /// Receipt: expandable breakdown.
  ///
  /// In en, this message translates to:
  /// **'How it adds up'**
  String get howItAddsUp;

  /// Receipt: primary button.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} by {method}'**
  String payBy(String amount, String method);

  /// Receipt: cash note.
  ///
  /// In en, this message translates to:
  /// **'Paying cash? Give {amount} to {name}'**
  String payingCash(String amount, String name);

  /// Rating heading.
  ///
  /// In en, this message translates to:
  /// **'Rate {name}'**
  String rateDriver(String name);

  /// Safety: emergency block heading.
  ///
  /// In en, this message translates to:
  /// **'In danger?'**
  String get inDanger;

  /// Safety: emergency block line.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 seconds for SOS. Our team is alerted at once.'**
  String get holdForSos;

  /// Safety: call the emergency number from config.
  ///
  /// In en, this message translates to:
  /// **'Call {number}'**
  String callEmergency(String number);

  /// Safety: opens support.
  ///
  /// In en, this message translates to:
  /// **'Report something'**
  String get reportSomething;

  /// Safety: support phone row.
  ///
  /// In en, this message translates to:
  /// **'Call SaaradhiGo support'**
  String get callSupport;

  /// No driver found: heading.
  ///
  /// In en, this message translates to:
  /// **'No {name} free near you'**
  String noClassFree(String name);

  /// No driver found: reassurance.
  ///
  /// In en, this message translates to:
  /// **'You have not been charged'**
  String get notCharged;

  /// No description provided for @noDriversNearbyNow.
  ///
  /// In en, this message translates to:
  /// **'No drivers nearby right now'**
  String get noDriversNearbyNow;

  /// No driver found: retry the search.
  ///
  /// In en, this message translates to:
  /// **'Keep looking'**
  String get keepLooking;

  /// No driver found: alternatives heading.
  ///
  /// In en, this message translates to:
  /// **'Or try another ride'**
  String get tryAnotherRide;

  /// No driver found: back to every fare.
  ///
  /// In en, this message translates to:
  /// **'Change ride'**
  String get changeRide;

  /// Payment failed: banner heading.
  ///
  /// In en, this message translates to:
  /// **'Payment did not go through'**
  String get paymentFailed;

  /// Payment failed: refund reassurance.
  ///
  /// In en, this message translates to:
  /// **'If money left your account, it will come back to you.'**
  String get moneyComesBack;

  /// Payment failed: refund time from config.
  ///
  /// In en, this message translates to:
  /// **'It comes back within {days} working days.'**
  String refundWithin(int days);

  /// Payment failed: amount label.
  ///
  /// In en, this message translates to:
  /// **'Still to pay'**
  String get stillToPay;

  /// Payment failed: primary, back to the payment choices.
  ///
  /// In en, this message translates to:
  /// **'Try again or pay another way'**
  String get tryAnotherWay;

  /// Payment failed: support row.
  ///
  /// In en, this message translates to:
  /// **'Talk to support about this payment'**
  String get talkSupportPayment;

  /// Go to the home screen.
  ///
  /// In en, this message translates to:
  /// **'Go home'**
  String get goHome;

  /// Every fare: a class with no driver near.
  ///
  /// In en, this message translates to:
  /// **'No drivers nearby'**
  String get noDriversNearby;

  /// Every fare: seats in the class.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 seat} other{{n} seats}}'**
  String seatsCount(int n);

  /// Fare ticket: the server's quote expired before booking; this is the fresh fare. Confirm again books it.
  ///
  /// In en, this message translates to:
  /// **'Fare updated to {fare} because time passed'**
  String fareUpdatedTimePassed(String fare);

  /// Fare ticket: the pickup, drop or class changed after the quote; this is the fresh fare.
  ///
  /// In en, this message translates to:
  /// **'Fare updated to {fare} because the pickup changed'**
  String fareUpdatedPickupChanged(String fare);

  /// Fare ticket: re-quoting after the rider moved the pickup pin.
  ///
  /// In en, this message translates to:
  /// **'Updating your fare'**
  String get fareUpdating;

  /// Finding: how many drivers the search has offered the ride to so far (dispatch_progress drivers_notified, summed over waves). Shown only when above zero.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Asked 1 driver nearby} other{Asked {n} drivers nearby}}'**
  String askedDriversNearby(int n);

  /// Rider screen text, moved from code: Your rides
  ///
  /// In en, this message translates to:
  /// **'Your rides'**
  String get yourRides;

  /// Rider screen text, moved from code: Payment methods
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get paymentMethods;

  /// Rider screen text, moved from code: Notifications
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// Rider screen text, moved from code: Refer a friend
  ///
  /// In en, this message translates to:
  /// **'Refer a friend'**
  String get referFriend;

  /// Rider screen text, moved from code: Profile
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// Rider screen text, moved from code: Help and support
  ///
  /// In en, this message translates to:
  /// **'Help and support'**
  String get helpSupport;

  /// Rider screen text, moved from code: Personal information
  ///
  /// In en, this message translates to:
  /// **'Personal information'**
  String get personalInfo;

  /// Rider screen text, moved from code: Privacy and security
  ///
  /// In en, this message translates to:
  /// **'Privacy and security'**
  String get privacySecurity;

  /// Rider screen text, moved from code: Log out
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logOut;

  /// Rider screen text, moved from code: Current Location
  ///
  /// In en, this message translates to:
  /// **'Current Location'**
  String get currentLocation;

  /// Rider screen text, moved from code: Use my location
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get useMyLocation;

  /// Rider screen text, moved from code: Please select pickup location first
  ///
  /// In en, this message translates to:
  /// **'Please select pickup location first'**
  String get selectPickupFirst;

  /// Rider screen text, moved from code: Location services are disabled. Please enable them in settings.
  ///
  /// In en, this message translates to:
  /// **'Location services are disabled. Please enable them in settings.'**
  String get locationServicesOff;

  /// Rider screen text, moved from code: Location permissions are denied.
  ///
  /// In en, this message translates to:
  /// **'Location permissions are denied.'**
  String get locationDenied;

  /// No description provided for @phoneNotificationsOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for SaaradhiGo on this phone, so ride updates won\'t ring.'**
  String get phoneNotificationsOff;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// Rider screen text, moved from code: Location permissions are permanently denied, we cannot request permissions.
  ///
  /// In en, this message translates to:
  /// **'Location is off for SaaradhiGo. Turn it on in Settings.'**
  String get locationDeniedForever;

  /// Rider screen text, moved from code: We couldn't find your location. Enter your pickup point.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find your location. Enter your pickup point.'**
  String get locationNotFound;

  /// Rider screen text, moved from code: Resuming your active ride...
  ///
  /// In en, this message translates to:
  /// **'Resuming your active ride...'**
  String get resumingRide;

  /// Rider screen text, moved from code: Active Ride
  ///
  /// In en, this message translates to:
  /// **'Active ride'**
  String get activeRideTitle;

  /// Rider screen text, moved from code: You already have an active ride request or trip. Would you like to view it?
  ///
  /// In en, this message translates to:
  /// **'You already have an active ride request or trip. Would you like to view it?'**
  String get activeRideBody;

  /// Rider screen text, moved from code: Dismiss
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// Rider screen text, moved from code: Where to?
  ///
  /// In en, this message translates to:
  /// **'Where to?'**
  String get whereTo;

  /// Rider screen text, moved from code: Places you ride to will appear here.
  ///
  /// In en, this message translates to:
  /// **'Places you ride to will appear here.'**
  String get placesAppearHere;

  /// Rider screen text, moved from code: Back
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// Rider screen text, moved from code: Finding your Saaradhi
  ///
  /// In en, this message translates to:
  /// **'Finding your Saaradhi'**
  String get findingSaaradhi;

  /// Rider screen text, moved from code: No Saaradhi nearby right now
  ///
  /// In en, this message translates to:
  /// **'No Saaradhi nearby right now'**
  String get noSaaradhiNearby;

  /// Rider screen text, moved from code: Cancel the search?
  ///
  /// In en, this message translates to:
  /// **'Cancel the search?'**
  String get cancelSearchTitle;

  /// Rider screen text, moved from code: Are you sure you want to cancel your ride request?
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel your ride request?'**
  String get cancelSearchBody;

  /// Rider screen text, moved from code: Wait
  ///
  /// In en, this message translates to:
  /// **'Wait'**
  String get wait;

  /// Rider screen text, moved from code: Cancel anyway
  ///
  /// In en, this message translates to:
  /// **'Cancel anyway'**
  String get cancelAnyway;

  /// Rider screen text, moved from code: Ongoing Ride
  ///
  /// In en, this message translates to:
  /// **'Ongoing ride'**
  String get ongoingRideTitle;

  /// Rider screen text, moved from code: You have an active ride request. Are you sure you want to cancel?
  ///
  /// In en, this message translates to:
  /// **'You have an active ride request. Are you sure you want to cancel?'**
  String get cancelActiveRequestBody;

  /// Rider screen text, moved from code: Are you sure you want to cancel your ongoing ride?
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel your ongoing ride?'**
  String get cancelOngoingRideBody;

  /// Rider screen text, moved from code: Continue Ride
  ///
  /// In en, this message translates to:
  /// **'Continue ride'**
  String get continueRide;

  /// Rider screen text, moved from code: Driver phone unavailable. Use in-app chat instead.
  ///
  /// In en, this message translates to:
  /// **'Driver phone unavailable. Use in-app chat instead.'**
  String get driverPhoneUnavailable;

  /// Rider screen text, moved from code: Could not open dialer on this device.
  ///
  /// In en, this message translates to:
  /// **'Could not open dialer on this device.'**
  String get dialerUnavailable;

  /// Rider screen text, moved from code: Could not start a call.
  ///
  /// In en, this message translates to:
  /// **'Could not start a call.'**
  String get callFailed;

  /// Rider screen text, moved from code: Pay with Cash
  ///
  /// In en, this message translates to:
  /// **'Pay with Cash'**
  String get payWithCashTitle;

  /// Rider screen text, moved from code: Hand it to your driver
  ///
  /// In en, this message translates to:
  /// **'Hand it to your driver'**
  String get handToDriver;

  /// Rider screen text, moved from code: Pay from Wallet
  ///
  /// In en, this message translates to:
  /// **'Pay from Wallet'**
  String get payFromWallet;

  /// Rider screen text, moved from code: Not enough balance
  ///
  /// In en, this message translates to:
  /// **'Not enough balance'**
  String get notEnoughBalance;

  /// Rider screen text, moved from code: Pay via UPI/Card
  ///
  /// In en, this message translates to:
  /// **'Pay via UPI/Card'**
  String get payViaUpiCard;

  /// Rider screen text, moved from code: Pay with Cash instead?
  ///
  /// In en, this message translates to:
  /// **'Pay with Cash instead?'**
  String get payCashInstead;

  /// Rider screen text, moved from code: Thanks for rating your trip.
  ///
  /// In en, this message translates to:
  /// **'Thanks for rating your trip.'**
  String get thanksForRating;

  /// Rider screen text, moved from code: Insufficient Balance
  ///
  /// In en, this message translates to:
  /// **'Insufficient Balance'**
  String get insufficientBalance;

  /// Rider screen text, moved from code: Would you like to:
  ///
  /// In en, this message translates to:
  /// **'Would you like to:'**
  String get wouldYouLike;

  /// Rider screen text, moved from code: Add Money
  ///
  /// In en, this message translates to:
  /// **'Add Money'**
  String get addMoney;

  /// Rider screen text, moved from code: Pay with UPI/Card
  ///
  /// In en, this message translates to:
  /// **'Pay with UPI/Card'**
  String get payUpiCard;

  /// Rider screen text, moved from code: Cash payment received. Thank you.
  ///
  /// In en, this message translates to:
  /// **'Cash payment received. Thank you.'**
  String get cashReceived;

  /// Rider screen text, moved from code: Please sign in again to pay for this trip.
  ///
  /// In en, this message translates to:
  /// **'Please sign in again to pay for this trip.'**
  String get signInToPay;

  /// Rider screen text, moved from code: No active trip found. Please refresh and try again.
  ///
  /// In en, this message translates to:
  /// **'No active trip found. Please refresh and try again.'**
  String get noActiveTrip;

  /// Rider screen text, moved from code: Search for help
  ///
  /// In en, this message translates to:
  /// **'Search for help'**
  String get searchForHelp;

  /// Rider screen text, moved from code: How was your ride?
  ///
  /// In en, this message translates to:
  /// **'How was your ride?'**
  String get howWasRide;

  /// Rider screen text, moved from code: Done
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// Rider screen text, moved from code: Could not save your rating.
  ///
  /// In en, this message translates to:
  /// **'Could not save your rating.'**
  String get couldNotSaveRating;

  /// Rider screen text, moved from code: Message your driver
  ///
  /// In en, this message translates to:
  /// **'Message your driver'**
  String get messageDriverHint;

  /// Rider screen text, moved from code: No rides yet
  ///
  /// In en, this message translates to:
  /// **'No rides yet'**
  String get noRidesYet;

  /// Rider screen text, moved from code: Rides you take will show here.
  ///
  /// In en, this message translates to:
  /// **'Rides you take will show here.'**
  String get ridesShowHere;

  /// Rider screen text, moved from code: Set your pickup on the home screen first.
  ///
  /// In en, this message translates to:
  /// **'Set your pickup on the home screen first.'**
  String get setPickupFirst;

  /// Rider screen text, moved from code: Ride here again
  ///
  /// In en, this message translates to:
  /// **'Ride here again'**
  String get rideHereAgain;

  /// Rider screen text, moved from code: Map unavailable
  ///
  /// In en, this message translates to:
  /// **'Map unavailable'**
  String get mapUnavailable;

  /// Rider screen text, moved from code: Please check your connection
  ///
  /// In en, this message translates to:
  /// **'Please check your connection'**
  String get checkConnection;

  /// Rider screen text, moved from code: Retry
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Rider screen text, moved from code: Unable to load fare estimates
  ///
  /// In en, this message translates to:
  /// **'Unable to load fare estimates'**
  String get faresUnavailable;

  /// Rider screen text, moved from code: Please check your connection and try again
  ///
  /// In en, this message translates to:
  /// **'Please check your connection and try again'**
  String get checkConnectionRetry;

  /// Rider screen text, moved from code: Are you sure you want to cancel and go back?
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel and go back?'**
  String get cancelGoBack;

  /// Rider screen text, moved from code: Password
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordHint;

  /// Rider screen text, moved from code: Forgot password?
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// Rider screen text, moved from code: Enter your email address
  ///
  /// In en, this message translates to:
  /// **'Enter your email address'**
  String get enterEmail;

  /// Rider screen text, moved from code: Enter your password
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get enterPassword;

  /// Rider screen text, moved from code: Please enter a valid phone number
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid phone number'**
  String get validPhone;

  /// Rider screen text, moved from code: OTP sent. Check your messages.
  ///
  /// In en, this message translates to:
  /// **'OTP sent. Check your messages.'**
  String get otpSent;

  /// Rider screen text, moved from code: Try again
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// Rider screen text, moved from code: Searching for a driver
  ///
  /// In en, this message translates to:
  /// **'Searching for a driver'**
  String get searchingForDriver;

  /// Rider screen text, moved from code: Confirm pickup
  ///
  /// In en, this message translates to:
  /// **'Confirm pickup'**
  String get confirmPickup;

  /// Rider screen text, moved from code: Share only in the car
  ///
  /// In en, this message translates to:
  /// **'Share only in the car'**
  String get shareOnlyInCar;

  /// Rider screen text, moved from code: You have arrived
  ///
  /// In en, this message translates to:
  /// **'You have arrived'**
  String get youHaveArrived;

  /// Rider screen text, moved from code: All
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// Rider screen text, moved from code: Payments
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get filterPayments;

  /// Rider screen text, moved from code: Trip details copied — paste to share
  ///
  /// In en, this message translates to:
  /// **'Trip details copied — paste to share'**
  String get tripDetailsCopied;

  /// Rider screen text, moved from code: Hold to send alert
  ///
  /// In en, this message translates to:
  /// **'Hold to send alert'**
  String get holdToSendAlert;

  /// Rider screen text, moved from code: Anything you want us to know? (optional)
  ///
  /// In en, this message translates to:
  /// **'Anything you want us to know? (optional)'**
  String get ratingCommentHint;

  /// Rider screen text, moved from code: Submit rating
  ///
  /// In en, this message translates to:
  /// **'Submit rating'**
  String get submitRating;

  /// Rider screen text, moved from code: Remove
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// Rider screen text, moved from code: Promo code
  ///
  /// In en, this message translates to:
  /// **'Promo code'**
  String get promoCodeHint;

  /// Rider screen text, moved from code: You pay
  ///
  /// In en, this message translates to:
  /// **'You pay'**
  String get youPay;

  /// Rider screen text, moved from code: Cancel
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Rider screen text, moved from code: Enter your email address first, then tap again
  ///
  /// In en, this message translates to:
  /// **'Enter your email address first, then tap again'**
  String get enterEmailFirst;

  /// Rider screen text, moved from code: Update
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// Rider screen text, moved from code: Home
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// Rider screen text, moved from code: History
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// Rider screen text, moved from code: Ride Issues
  ///
  /// In en, this message translates to:
  /// **'Ride issues'**
  String get helpRideIssues;

  /// Rider screen text, moved from code: Payment & Wallet
  ///
  /// In en, this message translates to:
  /// **'Payment & Wallet'**
  String get helpPaymentWallet;

  /// Rider screen text, moved from code: Account & App
  ///
  /// In en, this message translates to:
  /// **'Account & App'**
  String get helpAccountApp;

  /// Rider screen text, moved from code: Report a problem
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get reportProblem;

  /// Rider screen text, moved from code: Support replies in the app
  ///
  /// In en, this message translates to:
  /// **'Support replies in the app'**
  String get supportRepliesInApp;

  /// Rider screen text, moved from code: Email Support
  ///
  /// In en, this message translates to:
  /// **'Email Support'**
  String get emailSupport;

  /// Rider screen text, moved from code: Search for issues...
  ///
  /// In en, this message translates to:
  /// **'Search for issues...'**
  String get searchIssues;

  /// Rider screen text, moved from code: Two-Factor Authentication
  ///
  /// In en, this message translates to:
  /// **'Two-Factor Authentication'**
  String get twoFactor;

  /// Rider screen text, moved from code: Change Password
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// Rider screen text, moved from code: Location Permissions
  ///
  /// In en, this message translates to:
  /// **'Location Permissions'**
  String get locationPermissions;

  /// Rider screen text, moved from code: Notification Preferences
  ///
  /// In en, this message translates to:
  /// **'Notification Preferences'**
  String get notificationPreferences;

  /// Rider screen text, moved from code: Manage My Data
  ///
  /// In en, this message translates to:
  /// **'Manage My Data'**
  String get manageMyData;

  /// Rider screen text, moved from code: Always on. Needed for your rides and your safety.
  ///
  /// In en, this message translates to:
  /// **'Always on. Needed for your rides and your safety.'**
  String get alwaysOnRides;

  /// Rider screen text, moved from code: Off unless you turn it on.
  ///
  /// In en, this message translates to:
  /// **'Off unless you turn it on.'**
  String get offUnlessOn;

  /// Notification settings: subtitle under a switch that is on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get prefOn;

  /// Notification settings: subtitle under a switch that is off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get prefOff;

  /// Rider screen text, moved from code: Ride updates on WhatsApp
  ///
  /// In en, this message translates to:
  /// **'Ride updates on WhatsApp'**
  String get rideUpdatesWhatsapp;

  /// Rider screen text, moved from code: Offers on WhatsApp
  ///
  /// In en, this message translates to:
  /// **'Offers on WhatsApp'**
  String get offersWhatsapp;

  /// Rider screen text, moved from code: Copied. Paste it into any chat.
  ///
  /// In en, this message translates to:
  /// **'Copied. Paste it into any chat.'**
  String get copiedPasteChat;

  /// Rider screen text, moved from code: Referral code copied
  ///
  /// In en, this message translates to:
  /// **'Referral code copied'**
  String get referralCopied;

  /// Rider screen text, moved from code: Copy
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// Rider screen text, moved from code: Share
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// Rider screen text, moved from code: Camera
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get camera;

  /// Rider screen text, moved from code: Gallery
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get gallery;

  /// Rider screen text, moved from code: Emergency phone number
  ///
  /// In en, this message translates to:
  /// **'Emergency phone number'**
  String get emergencyPhoneHint;

  /// Rider screen text, moved from code: Type of problem
  ///
  /// In en, this message translates to:
  /// **'Type of problem'**
  String get problemType;

  /// Rider screen text, moved from code: Describe the problem
  ///
  /// In en, this message translates to:
  /// **'Describe the problem'**
  String get describeProblem;

  /// Rider screen text, moved from code: Submit
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// Rider screen text, moved from code: SaaradhiGo Wallet
  ///
  /// In en, this message translates to:
  /// **'SaaradhiGo Wallet'**
  String get saaradhiWallet;

  /// Rider screen text, moved from code: Add New Payment Method
  ///
  /// In en, this message translates to:
  /// **'Add New Payment Method'**
  String get addPaymentMethod;

  /// Home sheet: the destination field's hint
  ///
  /// In en, this message translates to:
  /// **'Search a destination'**
  String get searchADestination;

  /// Account row
  ///
  /// In en, this message translates to:
  /// **'Your trips'**
  String get accountYourTrips;

  /// Account row subtitle under Your trips
  ///
  /// In en, this message translates to:
  /// **'Receipts match the locked fare'**
  String get accountTripsHint;

  /// Account row
  ///
  /// In en, this message translates to:
  /// **'Saved places'**
  String get accountSavedPlaces;

  /// Saved places sheet when the list is empty
  ///
  /// In en, this message translates to:
  /// **'No saved places yet'**
  String get accountNoSavedPlaces;

  /// Account row
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get accountPayment;

  /// Account row
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get accountTheme;

  /// Account row
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get accountHelp;

  /// Account: sign out
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// Account: delete account link
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDelete;

  /// Delete account dialog title
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// Delete account dialog body
  ///
  /// In en, this message translates to:
  /// **'Your account and personal details will be removed. This cannot be undone.'**
  String get deleteAccountBody;

  /// Delete account dialog: confirm button
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAccountConfirm;

  /// Delete account failed
  ///
  /// In en, this message translates to:
  /// **'Could not delete your account. Try again.'**
  String get deleteAccountFailed;

  /// Home: the menu button over the map
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// Choose a ride sheet title
  ///
  /// In en, this message translates to:
  /// **'Choose a ride'**
  String get chooseARide;

  /// Choose a ride: how long the quoted fare is held (from quote_expires_at)
  ///
  /// In en, this message translates to:
  /// **'Fare held {n} min'**
  String fareHeldMin(int n);

  /// Driver arriving: title with the pickup ETA
  ///
  /// In en, this message translates to:
  /// **'Arriving in {n} min'**
  String arrivingInMin(int n);

  /// Driver arriving: status pill
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get statusOnTheWay;

  /// Driver arriving: status pill once the driver is at the pickup
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get statusArrived;

  /// Driver arriving: ride code panel label
  ///
  /// In en, this message translates to:
  /// **'Your ride code'**
  String get yourRideCode;

  /// Driver arriving: ride code panel hint
  ///
  /// In en, this message translates to:
  /// **'Tell the driver in person'**
  String get tellDriverInPerson;

  /// Ride code panel: reveal the code
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get showCode;

  /// Ride code panel: hide the code
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hideCode;

  /// Label of a saved place the server marks as work
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get savedWork;

  /// Error state of the wallet balance
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your wallet.'**
  String get loadErrWallet;

  /// Error state of the ride history
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your trips.'**
  String get loadErrTrips;

  /// Error state of recent places on Home
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your places.'**
  String get loadErrPlaces;

  /// Shown on Log in after the session ended
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please log in again.'**
  String get authSessionExpired;

  /// Home sheet chip and Saved places row when no Home is saved
  ///
  /// In en, this message translates to:
  /// **'Set home'**
  String get placeSetHome;

  /// Home sheet chip and Saved places row when no Work is saved
  ///
  /// In en, this message translates to:
  /// **'Set work'**
  String get placeSetWork;

  /// Chip and button that open the add-a-place sheet
  ///
  /// In en, this message translates to:
  /// **'Add a place'**
  String get placeAdd;

  /// Title of the place sheet when editing a saved place
  ///
  /// In en, this message translates to:
  /// **'Edit place'**
  String get placeEdit;

  /// Long-press action on a recent destination
  ///
  /// In en, this message translates to:
  /// **'Save this place'**
  String get placeSaveThis;

  /// Place sheet: save button
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get placeSave;

  /// Place sheet: address search field
  ///
  /// In en, this message translates to:
  /// **'Search for an address'**
  String get placeSearchHint;

  /// Place sheet: hint under the small map
  ///
  /// In en, this message translates to:
  /// **'Move the map to put the pin on the spot'**
  String get placeDragHint;

  /// Place sheet: heading over Home / Work / Other
  ///
  /// In en, this message translates to:
  /// **'Save as'**
  String get placeLabel;

  /// Place sheet: the Other label choice
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get placeOther;

  /// Place sheet: name field for an Other place
  ///
  /// In en, this message translates to:
  /// **'Name, like Gym'**
  String get placeNameHint;

  /// Place sheet: an Other place has no name
  ///
  /// In en, this message translates to:
  /// **'Give this place a name'**
  String get placeNameRequired;

  /// Saved places: delete confirmation title
  ///
  /// In en, this message translates to:
  /// **'Delete this place?'**
  String get placeDeleteTitle;

  /// Saved places: delete confirmation body
  ///
  /// In en, this message translates to:
  /// **'{name} will be removed from your saved places.'**
  String placeDeleteBody(String name);

  /// Saved places: delete action
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get placeDelete;

  /// Place sheet: save failed
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save this place. Try again.'**
  String get placeSaveFailed;

  /// Saved places: delete failed
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t delete this place. Try again.'**
  String get placeDeleteFailed;

  /// Place sheet: server refused a second Home (PLACE_LIMIT)
  ///
  /// In en, this message translates to:
  /// **'You already have a Home. Edit it instead.'**
  String get placeLimitHome;

  /// Place sheet: server refused a second Work (PLACE_LIMIT)
  ///
  /// In en, this message translates to:
  /// **'You already have a Work. Edit it instead.'**
  String get placeLimitWork;

  /// Place sheet: server refused one more Other place (PLACE_LIMIT)
  ///
  /// In en, this message translates to:
  /// **'You can save up to {count} other places.'**
  String placeLimitOther(int count);

  /// Saved places: the server's notice for a place outside the service area
  ///
  /// In en, this message translates to:
  /// **'Outside our service area for now'**
  String get placeOutsideArea;

  /// Place sheet: the address search found nothing
  ///
  /// In en, this message translates to:
  /// **'No places found'**
  String get placeNoResults;

  /// Account > Safety: screen title and row
  ///
  /// In en, this message translates to:
  /// **'Trusted contacts'**
  String get trustedContacts;

  /// Account: Safety row subtitle
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 trusted contact} other{{count} trusted contacts}}'**
  String trustedContactsCount(int count);

  /// Trusted contacts: empty list
  ///
  /// In en, this message translates to:
  /// **'No trusted contacts yet'**
  String get trustedContactsNone;

  /// Trusted contacts: add button and sheet title
  ///
  /// In en, this message translates to:
  /// **'Add a contact'**
  String get contactAdd;

  /// Add a contact: name field
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get contactName;

  /// Add a contact: open the phone's contact picker
  ///
  /// In en, this message translates to:
  /// **'Pick from contacts'**
  String get contactPick;

  /// Trusted contacts: remove confirmation title
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String contactRemoveTitle(String name);

  /// Trusted contacts: remove confirmation body
  ///
  /// In en, this message translates to:
  /// **'They won\'t get links to your trips any more.'**
  String get contactRemoveBody;

  /// Trusted contacts: the contact replied STOP
  ///
  /// In en, this message translates to:
  /// **'Stopped getting messages'**
  String get contactOptedOut;

  /// Trusted contacts: load failed
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your trusted contacts.'**
  String get contactsLoadErr;

  /// Add a contact: save failed
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t add this contact. Try again.'**
  String get contactSaveFailed;

  /// Trusted contacts: remove failed
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t remove this contact. Try again.'**
  String get contactRemoveFailed;

  /// Trip screens and Safety sheet: share the live trip link
  ///
  /// In en, this message translates to:
  /// **'Share trip'**
  String get shareTrip;

  /// Text handed to the share sheet with the trip link
  ///
  /// In en, this message translates to:
  /// **'Follow my SaaradhiGo trip: {url}'**
  String shareTripText(String url);

  /// Share: the trip is already shared
  ///
  /// In en, this message translates to:
  /// **'Share the link again'**
  String get shareLinkAgain;

  /// Share: end the live trip link
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get stopSharing;

  /// Share: the link was stopped
  ///
  /// In en, this message translates to:
  /// **'Sharing stopped'**
  String get sharingStopped;

  /// Share: failed
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t share this trip. Try again.'**
  String get shareFailed;

  /// Share: no share sheet, so the link was copied
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// Fare sheet: the pickup or drop is outside every service zone
  ///
  /// In en, this message translates to:
  /// **'This place is outside our service area'**
  String get placeOutsideServiceArea;

  /// Fare sheet: outside the zone, naming the area, e.g. Treasure Valley
  ///
  /// In en, this message translates to:
  /// **'This place is outside our service area ({area})'**
  String placeOutsideServiceAreaNamed(String area);

  /// Fare sheet: under the outside-area line
  ///
  /// In en, this message translates to:
  /// **'Choose a place inside the area to see fares.'**
  String get chooseAnotherDrop;

  /// Choose a ride: under a class, the tolls and airport/venue fees inside its locked fare
  ///
  /// In en, this message translates to:
  /// **'Includes {amount} tolls & fees'**
  String includesTollsFees(String amount);

  /// Choose a ride: opens the selected class's full fare breakdown
  ///
  /// In en, this message translates to:
  /// **'Price details'**
  String get priceDetails;

  /// Ride receipt: create-order said no gateway is configured for this market (503); cash is allowed here
  ///
  /// In en, this message translates to:
  /// **'Online payment isn\'t available for this trip. Please pay your driver in cash.'**
  String get onlinePayUnavailableCash;

  /// Ride receipt: no gateway is configured for this market (503) and the market does not allow cash
  ///
  /// In en, this message translates to:
  /// **'Online payment isn\'t available for this trip right now. Please contact support.'**
  String get onlinePayUnavailable;

  /// Pay by sheet: booking options say online payment is not configured at this pickup
  ///
  /// In en, this message translates to:
  /// **'Online payment isn\'t available here yet. You can pay in cash.'**
  String get onlinePayUnavailableBooking;

  /// US card booking: under the fare ticket, before Stripe's sheet saves the card (18 Dec, owner)
  ///
  /// In en, this message translates to:
  /// **'Your saved card may be charged for completed trips, including if a payment at trip end doesn\'t go through.'**
  String get savedCardMayBeCharged;

  /// Unpaid ride refusal (US): opens Stripe's sheet to pay with a new card (18 Dec)
  ///
  /// In en, this message translates to:
  /// **'Use another card'**
  String get useAnotherCard;

  /// Unpaid ride refusal (US): the saved card was refused outright (lost, stolen)
  ///
  /// In en, this message translates to:
  /// **'Your saved card can\'t be used. Pay with another card.'**
  String get savedCardCantBeUsed;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Searching for a driver…'**
  String get notifSearchingTitle;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Driver assigned'**
  String get notifDriverAssigned;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Driver has arrived'**
  String get notifDriverArrived;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Ride in progress'**
  String get notifRideInProgress;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Finding the nearest driver to take you to {dest}'**
  String notifFindingDriverTo(String dest);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Finding the nearest driver'**
  String get notifFindingDriver;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Your driver is on the way to pick you up'**
  String get notifDriverOnWay;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Your driver is at the pickup point'**
  String get notifDriverAtPickup;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'On the way to {dest}'**
  String notifOnTheWayTo(String dest);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get notifOnTheWay;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Tap to open SaaradhiGo'**
  String get notifTapOpen;

  /// Round 21: the ongoing-ride notification; events come as their own push
  ///
  /// In en, this message translates to:
  /// **'Your ride'**
  String get notifYourRide;

  /// Round 21: the ongoing-ride notification; events come as their own push
  ///
  /// In en, this message translates to:
  /// **'To {dest}'**
  String notifRideToDest(String dest);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Set Destination'**
  String get setDestinationTitle;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Confirm Location'**
  String get confirmLocation;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Emergency services'**
  String get emergencyServices;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get vehicleAuto;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Mini'**
  String get vehicleMini;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Sedan'**
  String get vehicleSedan;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'SUV'**
  String get vehicleSuv;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Bike'**
  String get vehicleBike;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Ride'**
  String get vehicleRide;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Personal information'**
  String get pfPersonalInfo;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Set profile photo'**
  String get pfSetPhoto;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get pfFullName;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Enter your full name'**
  String get pfEnterFullName;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get pfEmail;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get pfPhone;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get pfPhoneHint;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get pfGender;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get pfGenderMale;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get pfGenderFemale;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get pfGenderOther;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Prefer not to say'**
  String get pfGenderNoSay;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get pfDob;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'YYYY-MM-DD'**
  String get pfDateHint;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Emergency contact'**
  String get pfEmergencyContact;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Used only in case of emergencies during your ride.'**
  String get pfEmergencyNote;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Residential address'**
  String get pfResidential;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'House / apt'**
  String get pfHouseApt;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Street name'**
  String get pfStreet;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get pfCity;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Your city'**
  String get pfCityHint;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Select your city'**
  String get pfSelectCity;

  /// Round 7: gender dropdown placeholder until the rider picks
  ///
  /// In en, this message translates to:
  /// **'Select gender'**
  String get pfSelectGender;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get pfSaveChanges;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Full name, email, and gender are required.'**
  String get pfRequiredFields;

  /// Round 7: gender is optional on Personal information
  ///
  /// In en, this message translates to:
  /// **'Full name and email are required.'**
  String get pfRequiredNameEmail;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Profile updated successfully!'**
  String get pfUpdated;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Failed to update profile.'**
  String get pfUpdateFailed;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Choose image from'**
  String get pfChooseImageFrom;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get pfCamera;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get pfGallery;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Referral code added'**
  String get pfReferralAdded;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Complete Profile'**
  String get pfCompleteProfile;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Safety First'**
  String get pfSafetyFirst;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'View ride'**
  String get pfViewRide;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get pfWallet;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Ongoing ride'**
  String get pfOngoingRide;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get pfLive;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We could not get your location.'**
  String get locationError;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Pickup location outside our service area'**
  String get pickupOutsideArea;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Payment could not be started.'**
  String get paymentStartFailed;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneButton;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Nothing else to pay. Your receipt is below and in your email.'**
  String get cardNothingToPay;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Press and hold for {n} seconds to send'**
  String holdToSendHint(String n);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Version {v}'**
  String versionLabel(String v);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Choose between 1 and 5 stars.'**
  String get ratingChooseStars;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Your rating was not saved.'**
  String get ratingNotSaved;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'This trip cannot be paid in cash. Please contact support.'**
  String get cashSwitchRefused;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'You are signed out. Please sign in again, or call {number} directly.'**
  String sosSignedOut(String number);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We could not alert our team (error {code}). Please call {number}.'**
  String sosAlertFailedCode(String code, String number);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'No response from our team. Please call {number} now.'**
  String sosNoResponse(String number);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We could not reach our team. Please call {number} now.'**
  String sosUnreachable(String number);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We could not alert our team. Please call {number}.'**
  String sosCouldNotAlert(String number);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Call {number} now'**
  String sosCallNow(String number);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Cash isn\'t available for this ride. Please choose another payment method.'**
  String get msgCashNotAvailable;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Cash isn\'t available for this ride right now. Please contact support if you need help.'**
  String get msgCashNotAvailableBooking;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Pay for your last trip to book again.'**
  String get msgUnpaidFallback;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Failed to initiate payment. Please try again.'**
  String get msgPaymentUnavailable;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Not charged'**
  String get msgNotCharged;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Payment received, confirming...'**
  String get msgPaymentConfirming;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Your payment was received and is still being confirmed. We\'ll update you shortly; you do not need to pay again.'**
  String get msgPaymentStillConfirming;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Paid. You can book now.'**
  String get msgUnpaidPaid;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t take the payment. Please try again.'**
  String get msgUnpaidFailed;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'No driver accepted your request. Please try again.'**
  String get msgNoDriver;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t reach SaaradhiGo. Check your connection and try again.'**
  String get msgSearchUnreachable;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t book your ride. Please try again.'**
  String get msgBookingFailed;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Paid. Thank you.'**
  String get msgPaidThanks;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Paid. Choose your ride again to book.'**
  String get msgPaidChooseAgain;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Paid. {left} more to pay.'**
  String msgPaidMoreToPay(String left);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Cash is not available for this trip. Please contact support.'**
  String get msgCashNotAvailableTrip;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Card payment is not available right now. Please try again.'**
  String get msgCardUnavailable;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Waiting: the first {free} min are free, then {rate}/min. Waiting goes to your driver.'**
  String waitingTerms(String free, String rate);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Use UPI/Card'**
  String get useUpiCard;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Wallet Top-up'**
  String get walletTopUp;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Ride payment'**
  String get ridePayment;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'{n} km'**
  String distanceKm(String n);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'{n} mi'**
  String distanceMi(String n);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'{h} h {m} min'**
  String durationHoursMin(String h, String m);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get payUpiName;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get payCardName;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Ride was cancelled by driver.'**
  String get msgRideCancelledByDriver;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Ride was cancelled.'**
  String get msgRideCancelled;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'You were not charged for this trip.'**
  String get msgNotChargedTrip;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} to your driver in cash. They will confirm it once collected.'**
  String msgPayCashToDriver(String amount);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Earned from refunds, promos, and customer support credits. Apply at checkout on your next ride.'**
  String get msgWalletCreditsNote;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Your wallet has been topped up. Continue to complete your ride payment.'**
  String get msgWalletToppedUpContinue;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Your wallet balance has been updated successfully.'**
  String get msgWalletUpdated;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Please update the app to continue.'**
  String get msgUpdateApp;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Payment verification failed.'**
  String get msgPaymentVerifyFailed;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Privacy & Security'**
  String get psTitle;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Account Security'**
  String get psAccountSecurity;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Add an extra layer of security to your account.'**
  String get psTwoFactorSub;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Update your password regularly to keep your account safe.'**
  String get psPasswordSub;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Data Privacy'**
  String get psDataPrivacy;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Control when SaaradhiGo can access your location.'**
  String get psLocationSub;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Choose how you want to receive offers and updates.'**
  String get psNotificationsSub;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Download or delete your account data securely.'**
  String get psDataSub;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Thanks — we have it'**
  String get rpThanks;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Your reference is #{id}. Support will reply in the app.'**
  String rpReference(String id);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Support will reply in the app.'**
  String get rpReplyInApp;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'What went wrong?'**
  String get rpWhatWentWrong;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Include what happened and when, if you can.'**
  String get rpHelper;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Please describe the problem.'**
  String get rpDescribe;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'A sentence or two helps support act on it.'**
  String get rpTooShort;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'This will be attached to trip #{id}.'**
  String rpAttachedTrip(String id);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save that change. Your setting has not changed.'**
  String get npSaveFailed;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'In the app'**
  String get npChannelInApp;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Push notifications'**
  String get npChannelPush;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get npChannelSms;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get npChannelEmail;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Ride and account updates'**
  String get npRideUpdates;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Offers and news'**
  String get npOffers;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Choose where you would like to hear about offers. You can change this at any time.'**
  String get npOffersNote;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Notification preferences'**
  String get npTitle;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your notification preferences.'**
  String get npLoadFailed;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Refer & Earn'**
  String get rfTitle;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your referral details.'**
  String get rfLoadFailed;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Your referral code'**
  String get rfYourCode;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'There is no referral offer running right now. Your code stays the same and will work when one starts.'**
  String get rfNoOffer;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Your invites'**
  String get rfYourInvites;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get rfInvited;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Completed rides'**
  String get rfCompletedRides;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get rfPendingReview;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Rewards earned: {amount}'**
  String rfRewardsEarned(String amount);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'No rewards earned yet'**
  String get rfNoRewards;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Pending review: {amount}'**
  String rfPendingAmount(String amount);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Nobody has used your code yet. Share it to get started.'**
  String get rfNobodyYet;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Join me on SaaradhiGo. Use my referral code {code} when you sign up.'**
  String rfShareText(String code);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'When a friend you invite {rides}, you get {mine} and they get {theirs}.'**
  String rfOfferBoth(String rides, String mine, String theirs);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'When a friend you invite {rides}, you get {mine}.'**
  String rfOfferMine(String rides, String mine);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'When a friend you invite {rides}, they get {theirs}.'**
  String rfOfferTheirs(String rides, String theirs);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Invite friends to SaaradhiGo with your code.'**
  String get rfOfferNone;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{completes 1 ride} other{completes {n} rides}}'**
  String rfCompletesRides(int n);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'takes their first rides'**
  String get rfFirstRides;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'You joined with a referral code. Your reward is pending review.'**
  String get rfJoinedPending;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'You joined with a referral code: {done} of {total} {n, plural, =1{ride} other{rides}} done.'**
  String rfJoinedProgress(String done, String total, int n);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'You joined with a referral code.'**
  String get rfJoined;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Reward earned: {amount}'**
  String rfRowRewardEarned(String amount);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get rfRowCompleted;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Reward on its way'**
  String get rfRowOnItsWay;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} {n, plural, =1{ride} other{rides}}'**
  String rfRowProgress(String done, String total, int n);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get rfRowJoined;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'That\'s your own code. Ask a friend for theirs.'**
  String get rfRefuseSelf;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'A referral code has already been used on this account.'**
  String get rfRefuseAlready;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find that referral code. Please check it and try again.'**
  String get rfRefuseNotFound;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'A referral code has already been used on this phone.'**
  String get rfRefuseDevice;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'There is no referral offer running right now.'**
  String get rfRefuseNoCampaign;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'A referral code can only be added before your first ride.'**
  String get rfRefuseTooLate;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Referral codes aren\'t available for this account.'**
  String get rfRefuseNotEligible;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t add that referral code. You can still use the app and add it later from Refer & Earn.'**
  String get rfRefuseDefault;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t valid.'**
  String get promoNotFound;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t active yet.'**
  String get promoNotYetValid;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'That code has expired.'**
  String get promoExpired;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t available for this pickup area.'**
  String get promoWrongZone;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'This ride doesn\'t meet the minimum fare for that code.'**
  String get promoMinFare;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'You\'ve already used that code.'**
  String get promoUserLimit;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'That code has been fully claimed.'**
  String get promoLimitReached;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'That offer has ended.'**
  String get promoBudgetExhausted;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'That code is for first-time riders only.'**
  String get promoNewRidersOnly;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'That code couldn\'t be applied.'**
  String get promoInvalid;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'{message} Please check the fare and book again.'**
  String promoCheckFare(String message);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Could not reach SaaradhiGo. Check your connection.'**
  String get errNoConnection;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'That code was not accepted.'**
  String get errCodeNotAccepted;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password.'**
  String get errInvalidLogin;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Failed to request OTP. Please check your number.'**
  String get errOtpRequest;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Invalid OTP. Please try again.'**
  String get errOtpInvalid;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Failed to fetch profile.'**
  String get errProfileFetch;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Failed to clear session.'**
  String get errSessionClear;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check your connection.'**
  String get errNotifNoServer;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Could not load notifications (error {status}).'**
  String errNotifLoadStatus(String status);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Could not load notifications.'**
  String get errNotifLoad;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t start the driver search. Please try again.'**
  String get msgDispatchFailed;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Changed my plans'**
  String get cancelReasonChangedPlans;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Booked by mistake'**
  String get cancelReasonMistake;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'The wait is too long'**
  String get cancelReasonTooLong;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get cancelReasonOther;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'The driver did not arrive'**
  String get cancelReasonNoShow;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'The pickup point is wrong'**
  String get cancelReasonWrongLocation;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'I feel unsafe'**
  String get cancelReasonUnsafe;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'You pay the locked fare online at the end of the trip. If it fails, you can try again or pay cash.'**
  String get payOnlineNote;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'A past ride is waiting for payment'**
  String get ltPastRideWaiting;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'New OTP sent. Check your messages.'**
  String get ltOtpResent;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Please enter the complete 6-digit OTP'**
  String get ltOtpIncomplete;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'OTP verified successfully'**
  String get ltOtpVerified;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Ride cancelled'**
  String get ltRideCancelledTitle;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Returning to home...'**
  String get ltReturningHome;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'We\'re coming soon to your area!'**
  String get ltComingSoonTitle;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Our services are currently available only in {areas}.\nWe\'ll expand to your location soon!'**
  String ltComingSoonBody(String areas);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get ltUpdateRequired;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Thanks. We\'ll tell you when we launch.'**
  String get ltLaunchThanks;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Book now'**
  String get ltBookNow;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Add Money'**
  String get ltAddMoney;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Current Balance'**
  String get ltCurrentBalance;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Top up amount'**
  String get ltTopUpAmount;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Proceed to Pay'**
  String get ltProceedToPay;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Minimum amount is {amount}'**
  String ltMinAmount(String amount);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Maximum amount is {amount}'**
  String ltMaxAmount(String amount);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get ltNotifications;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get ltMarkAllRead;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Could not load notifications'**
  String get ltNotifLoadFail;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get ltNoNotifications;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Transaction ID: {id}'**
  String ltTransactionId(String id);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'New Balance: {amount}'**
  String ltNewBalance(String amount);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Go Home'**
  String get ltGoHome;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get ltRetry;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Payment Successful'**
  String get ltPaymentSuccessful;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Cancel ride?'**
  String get ltCancelRideQ;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Cancel ride'**
  String get ltCancelRideBtn;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Your wallet balance ({balance}) is less than the fare ({fare}).'**
  String ltWalletShort(String balance, String fare);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'View receipt'**
  String get ltViewReceipt;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Cancel trip?'**
  String get ltCancelTripQ;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Keep Going'**
  String get ltKeepGoing;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Trip chat'**
  String get ltTripChat;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get ltShowMore;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Pending review: {amount} (not spendable yet)'**
  String ltPendingNotSpendable(String amount);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get ltNoTransactions;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get ltHelpSupport;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get ltPaymentMethods;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Saved methods'**
  String get ltSavedMethods;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Balance: {amount}'**
  String ltBalance(String amount);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Balance: '**
  String get ltBalancePrefix;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'{label} will be available soon.'**
  String ltSoonAvailable(String label);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Save & Continue'**
  String get ltSaveContinue;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Initiating secure payment...'**
  String get ltInitiatingPayment;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Cancel this trip?'**
  String get ltCancelThisTrip;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Keep trip'**
  String get ltKeepTrip;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Cancel trip'**
  String get ltCancelTrip;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 star} other{{n} stars}}'**
  String ltStarsTooltip(int n);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Charged to your card: {amount}'**
  String ltChargedToCard(String amount);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Fare details'**
  String get ltFareDetails;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'{code} applied'**
  String ltPromoApplied(String code);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Discount −{amount}'**
  String ltPromoDiscount(String amount);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'You pay {amount}'**
  String ltYouPay(String amount);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get ltApply;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get ltNotNow;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Ride ended by SaaradhiGo support'**
  String get ltEndedBySupport;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Distance driven: {distance}'**
  String ltDistanceDriven(String distance);

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Covered by your promo'**
  String get ltCoveredPromo;

  /// Moved out of code (adaptive sweep)
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get ltContinue;

  /// Language option, shown in its own script.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// Sign-in (first screen and opened by Book): full-width outlined button under Continue; carry on as a guest.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get skipForNow;

  /// Sign-in: text before the create-account link.
  ///
  /// In en, this message translates to:
  /// **'New to SaaradhiGo?'**
  String get signUpPrompt;

  /// Sign-in: link that switches to creating an account.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccountLink;

  /// Create account: heading above the number field.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get createAccountHeading;

  /// Create account: text before the sign-in link.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get haveAccountPrompt;

  /// Create account: link back to signing in.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInLink;

  /// Sign-in opened by Book as a guest: why we ask.
  ///
  /// In en, this message translates to:
  /// **'Sign in or create an account to book this ride. Your trip stays as you set it.'**
  String get signInToBook;

  /// Sign-in opened by a menu item as a guest: why we ask.
  ///
  /// In en, this message translates to:
  /// **'Sign in or create an account to continue.'**
  String get signInToContinue;

  /// Menu header for a guest: opens sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sign in or create account'**
  String get guestMenuSignIn;

  /// Code accepted under Sign in, but the number has no account: we go on to create one.
  ///
  /// In en, this message translates to:
  /// **'No account for this number yet. Let\'s create one.'**
  String get noAccountYet;

  /// Create account, after the code: heading above the details form.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get signUpNameTitle;

  /// Create account: first name field label (required).
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get signUpFirstName;

  /// Create account: last name field label (required).
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get signUpLastName;

  /// Create account: email field label (required).
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get signUpEmail;

  /// Create account: why the email is required.
  ///
  /// In en, this message translates to:
  /// **'We send receipts here and use it to recover your account.'**
  String get signUpEmailWhy;

  /// Create account: optional password field label.
  ///
  /// In en, this message translates to:
  /// **'Create a password to also sign in with email (optional)'**
  String get signUpPasswordOptional;

  /// Create account: first name left empty.
  ///
  /// In en, this message translates to:
  /// **'Enter your first name.'**
  String get signUpFirstNameRequired;

  /// Create account: last name left empty.
  ///
  /// In en, this message translates to:
  /// **'Enter your last name.'**
  String get signUpLastNameRequired;

  /// Create account: email left empty.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address.'**
  String get signUpEmailRequired;

  /// Create account: email not a valid address.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get signUpEmailInvalid;

  /// Create account: optional password shorter than 10 characters.
  ///
  /// In en, this message translates to:
  /// **'Use at least 10 characters, or leave the password empty.'**
  String get signUpPasswordShort;

  /// Create account: Back pressed after the account exists but before details are saved.
  ///
  /// In en, this message translates to:
  /// **'Finish your details to continue.'**
  String get signUpFinishDetails;

  /// Create account: shown after sign-up; the verification email was sent.
  ///
  /// In en, this message translates to:
  /// **'We sent a link to verify your email. Check your inbox.'**
  String get signUpVerifySent;

  /// Create account: password field hint (server needs 10+ characters).
  ///
  /// In en, this message translates to:
  /// **'Password (10+ characters)'**
  String get signUpPasswordHint;

  /// Create account: the final button.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get signUpCreate;

  /// Create account: the email belongs to another account.
  ///
  /// In en, this message translates to:
  /// **'That email already has an account. Use another.'**
  String get signUpEmailInUse;

  /// Create account: any other failure.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t create your account. Try again.'**
  String get signUpFailed;

  /// Create account: the number's verification expired or was used.
  ///
  /// In en, this message translates to:
  /// **'Your number\'s verification expired. Enter the number again.'**
  String get signUpVerifyAgain;

  /// Sign-in: the number belongs to a driver account (HTTP 409 AUTH_ROLE_MISMATCH).
  ///
  /// In en, this message translates to:
  /// **'This number is registered for a driver account.'**
  String get roleMismatchDriver;

  /// Sign-up: the password was set but the automatic sign-in failed.
  ///
  /// In en, this message translates to:
  /// **'Your password is set. Sign in with your email and new password.'**
  String get passwordSetSignIn;

  /// Round 5
  ///
  /// In en, this message translates to:
  /// **'Chat has closed. This message was not sent.'**
  String get chatClosedNote;

  /// Round 5
  ///
  /// In en, this message translates to:
  /// **'Not sent. Tap to try again.'**
  String get chatNotSentNote;

  /// Round 5
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get chatSending;

  /// Round 5
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errSomethingWrong;

  /// Round 7: Payment methods, US riders have no wallet.
  ///
  /// In en, this message translates to:
  /// **'No saved cards yet. You add a card when you book.'**
  String get pmNoSavedCards;

  /// Round 7 US card setup
  ///
  /// In en, this message translates to:
  /// **'You won\'t be charged now. We charge the accepted fare to this card when your ride ends.'**
  String get cardSetupNotCharged;

  /// Round 7 US card setup
  ///
  /// In en, this message translates to:
  /// **'Save card'**
  String get cardSetupButton;

  /// Round 7 US card setup
  ///
  /// In en, this message translates to:
  /// **'Add card'**
  String get pmAddCard;

  /// Round 7 US card setup
  ///
  /// In en, this message translates to:
  /// **'Set as default'**
  String get pmSetDefault;

  /// Round 7 US card setup
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get pmDefaultTag;

  /// Round 7 US card setup
  ///
  /// In en, this message translates to:
  /// **'{brand} ·· {last4}'**
  String pmCardName(String brand, String last4);

  /// Round 7 US card setup
  ///
  /// In en, this message translates to:
  /// **'Expires {month}/{year}'**
  String pmCardExpiry(String month, String year);

  /// Round 7 US card setup
  ///
  /// In en, this message translates to:
  /// **'Remove this card?'**
  String get pmRemoveTitle;

  /// Round 7 US card setup
  ///
  /// In en, this message translates to:
  /// **'{card} will be removed from your account.'**
  String pmRemoveBody(String card);

  /// Round 7 US card setup
  ///
  /// In en, this message translates to:
  /// **'Card added'**
  String get pmCardAdded;

  /// Round 7 US card setup
  ///
  /// In en, this message translates to:
  /// **'Card removed'**
  String get pmCardRemoved;

  /// Round 7 US card setup
  ///
  /// In en, this message translates to:
  /// **'To update a card, add the new one, then remove the old one.'**
  String get pmUpdateHint;

  /// Round 7: Indian English; en_US overrides with Canceled.
  ///
  /// In en, this message translates to:
  /// **'Payment cancelled.'**
  String get paymentCanceled;

  /// Round 7: shown when support cancels a ride; en_US spells Canceled.
  ///
  /// In en, this message translates to:
  /// **'SaaradhiGo support cancelled this ride. You have not been charged.'**
  String get opsCancelledNotice;

  /// Day header in the notifications list
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get notifToday;

  /// Day header in the notifications list
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get notifYesterday;

  /// Under No notifications yet
  ///
  /// In en, this message translates to:
  /// **'Trip updates, receipts and safety alerts will show up here.'**
  String get notifEmptyHint;

  /// Sign-out confirmation (profile setup)
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutConfirmTitle;

  /// Sign-out confirmation (profile setup)
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again to carry on.'**
  String get signOutConfirmBody;

  /// Cancel confirm: no fee applies. US spelling in app_en_US.
  ///
  /// In en, this message translates to:
  /// **'Cancelling now is free.'**
  String get cancelFreeNow;

  /// Cancel confirm: the fee, already formatted with currency.
  ///
  /// In en, this message translates to:
  /// **'A cancellation fee of {amount} applies.'**
  String cancelFeeApplies(String amount);

  /// Receipt viewer.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receiptTitle;

  /// Receipt viewer.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get receiptDownload;

  /// Receipt viewer.
  ///
  /// In en, this message translates to:
  /// **'Receipt saved.'**
  String get receiptSaved;

  /// Receipt viewer.
  ///
  /// In en, this message translates to:
  /// **'Could not save the receipt.'**
  String get receiptSaveFailed;

  /// Your rides: label on a cancelled ride (India spelling)
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get tripCancelled;

  /// Your rides: fee charged on a cancelled ride
  ///
  /// In en, this message translates to:
  /// **'Cancellation fee {amount}'**
  String tripCancellationFee(String amount);

  /// Round 19 rider strings.
  ///
  /// In en, this message translates to:
  /// **'Who\'s riding?'**
  String get whosRiding;

  /// Round 19 rider strings.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get ridingMe;

  /// Round 19 rider strings.
  ///
  /// In en, this message translates to:
  /// **'Someone else'**
  String get ridingSomeoneElse;

  /// Round 19 rider strings.
  ///
  /// In en, this message translates to:
  /// **'Their name'**
  String get passengerNameLabel;

  /// Round 19 rider strings.
  ///
  /// In en, this message translates to:
  /// **'Their mobile number'**
  String get passengerPhoneLabel;

  /// Round 19 rider strings.
  ///
  /// In en, this message translates to:
  /// **'Enter their name.'**
  String get passengerNameRequired;

  /// Round 19 rider strings.
  ///
  /// In en, this message translates to:
  /// **'Enter a 10-digit mobile number.'**
  String get passengerPhoneInvalid;

  /// Round 19 rider strings.
  ///
  /// In en, this message translates to:
  /// **'Riding: {name}'**
  String ridingName(String name);

  /// Round 19 rider strings.
  ///
  /// In en, this message translates to:
  /// **'New message from your driver'**
  String get chatNewMessage;

  /// Round 19 rider strings.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get chatOpenAction;

  /// Round 19 rider strings.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get tripChatHistory;

  /// Round 19 rider strings.
  ///
  /// In en, this message translates to:
  /// **'This trip has ended. You can read the chat.'**
  String get chatReadOnlyNote;

  /// Round 19: title of one trip's page.
  ///
  /// In en, this message translates to:
  /// **'Trip details'**
  String get tripDetailsTitle;

  /// Driver arriving: free pickup waiting countdown
  ///
  /// In en, this message translates to:
  /// **'Free waiting: {time} left'**
  String waitingFreeLeft(String time);

  /// Driver arriving: the waiting charge is now running
  ///
  /// In en, this message translates to:
  /// **'Waiting charge has started: {rate}/min'**
  String waitingChargeStarted(String rate);

  /// Receipt: pickup waiting charge line
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get waitingLine;

  /// Rider notice after a driver cancel
  ///
  /// In en, this message translates to:
  /// **'Your driver cancelled. We\'re not charging you.'**
  String get cancelledByDriverNotice;

  /// Rider notice after a driver cancel for a vehicle problem
  ///
  /// In en, this message translates to:
  /// **'Your driver cancelled because of a problem with the car. We\'re not charging you.'**
  String get cancelledByDriverVehicle;

  /// Rider notice after a driver cancel for a personal reason
  ///
  /// In en, this message translates to:
  /// **'Your driver cancelled for a personal reason. We\'re not charging you.'**
  String get cancelledByDriverPersonal;

  /// Rider notice after a no-show with no fee
  ///
  /// In en, this message translates to:
  /// **'The driver marked you as a no-show. We\'re not charging you.'**
  String get cancelledNoShowNotice;

  /// Rider notice after a no-show with a fee
  ///
  /// In en, this message translates to:
  /// **'The driver marked you as a no-show. A {fee} fee applies.'**
  String cancelledNoShowFee(String fee);

  /// No description provided for @earlierCancelFee.
  ///
  /// In en, this message translates to:
  /// **'Plus {amount} cancellation fee from an earlier trip'**
  String earlierCancelFee(String amount);

  /// Round 22
  ///
  /// In en, this message translates to:
  /// **'How was your ride with {name}?'**
  String howWasRideWith(String name);

  /// Round 22
  ///
  /// In en, this message translates to:
  /// **'Add a tip for {name}? 100% goes to your driver.'**
  String tipPrompt(String name);

  /// Round 22
  ///
  /// In en, this message translates to:
  /// **'Thanks! Your {percent}% tip goes to {name}.'**
  String tipThanks(String name, int percent);

  /// Round 22
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get mapClose;

  /// Round 22
  ///
  /// In en, this message translates to:
  /// **'Confirm your email address before signing in. We sent you a link when you registered.'**
  String get errEmailUnverified;

  /// Round 22
  ///
  /// In en, this message translates to:
  /// **'Delete your account and personal data.'**
  String get psDataSubDelete;

  /// Round 22
  ///
  /// In en, this message translates to:
  /// **'Your account has been deleted'**
  String get accountDeleted;

  /// Round 22
  ///
  /// In en, this message translates to:
  /// **'Your driver will be told the trip is cancelled.'**
  String get cancelDriverTold;

  /// Round 22
  ///
  /// In en, this message translates to:
  /// **'Collected on behalf of {name}. SaaradhiGo pays it.'**
  String onBehalfPermit(String name);

  /// Round 22
  ///
  /// In en, this message translates to:
  /// **'Collected on behalf of the toll operator. Your driver pays it at the plaza.'**
  String get onBehalfToll;

  /// Round 22
  ///
  /// In en, this message translates to:
  /// **'Collected on behalf of the venue. Your driver pays it at the gate.'**
  String get onBehalfVenue;

  /// Round 22
  ///
  /// In en, this message translates to:
  /// **'Collected on behalf of the airport. Your driver pays it at the gate.'**
  String get onBehalfAirport;

  /// Round 22
  ///
  /// In en, this message translates to:
  /// **'Netbanking'**
  String get payNetbanking;

  /// Receipt label (round 22)
  ///
  /// In en, this message translates to:
  /// **'Taxable value'**
  String get invTaxableValue;

  /// Receipt label (round 22)
  ///
  /// In en, this message translates to:
  /// **'{label} (included)'**
  String invIncluded(String label);

  /// Receipt label (round 22)
  ///
  /// In en, this message translates to:
  /// **'Ride total'**
  String get invRideTotal;

  /// Receipt label (round 22)
  ///
  /// In en, this message translates to:
  /// **'Tip'**
  String get invTip;

  /// Receipt label (round 22)
  ///
  /// In en, this message translates to:
  /// **'Total charged'**
  String get invTotalCharged;

  /// Receipt label (round 22)
  ///
  /// In en, this message translates to:
  /// **'Net charged'**
  String get invNetCharged;

  /// Receipt label (round 22)
  ///
  /// In en, this message translates to:
  /// **'Cancellation fee from an earlier trip'**
  String get receiptCarriedFee;

  /// Round 23 rider strings.
  ///
  /// In en, this message translates to:
  /// **'That is your own number. Choose Me.'**
  String get passengerOwnNumber;

  /// Round 23 rider strings.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String passengerRemove(String name);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'hi', 'te'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'en':
      {
        switch (locale.countryCode) {
          case 'US':
            return AppLocalizationsEnUs();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'hi':
      return AppLocalizationsHi();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
