// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get themeSwitchToDark => 'Switch to dark theme';

  @override
  String get themeSwitchToLight => 'Switch to light theme';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeDark => 'Dark (black and gold)';

  @override
  String get themeLight => 'Light';

  @override
  String get themeAutomatic => 'Automatic';

  @override
  String get themeAutomaticHint => 'Follows your phone';

  @override
  String get language => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTelugu => 'తెలుగు';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get langChooseTitle => 'Choose your language';

  @override
  String get phoneTitle => 'Your mobile number';

  @override
  String get phoneHint => 'Mobile number';

  @override
  String get sendCode => 'Send code';

  @override
  String get signInCountry => 'Country';

  @override
  String get countryIndia => 'India';

  @override
  String get countryUnitedStates => 'United States';

  @override
  String get signInHeading => 'Enter your mobile number';

  @override
  String get signInContinue => 'Continue';

  @override
  String get changeLanguage => 'Change language';

  @override
  String get changeCountry => 'Change country code';

  @override
  String get useEmail => 'Use email instead';

  @override
  String get useMobile => 'Use mobile number instead';

  @override
  String get termsLine =>
      'By continuing you agree to the Terms of Service and Privacy Policy.';

  @override
  String get smsConsentLine => 'Msg & data rates may apply.';

  @override
  String get paidByCash => 'PAID BY CASH';

  @override
  String get paidFromWallet => 'PAID FROM WALLET';

  @override
  String get paidByCard => 'PAID BY CARD';

  @override
  String get paidByUpi => 'PAID BY UPI';

  @override
  String get paidByNetbanking => 'PAID BY NETBANKING';

  @override
  String get paidOnline => 'PAID ONLINE';

  @override
  String get fareByCash => 'FARE BY CASH';

  @override
  String get fareFromWallet => 'FARE FROM WALLET';

  @override
  String get fareByCard => 'FARE BY CARD';

  @override
  String get fareByUpi => 'FARE BY UPI';

  @override
  String get fareByNetbanking => 'FARE BY NETBANKING';

  @override
  String get fareOnline => 'FARE ONLINE';

  @override
  String get fareLabel => 'FARE';

  @override
  String get paidBadge => 'Paid';

  @override
  String get higherDemand => 'Higher demand right now';

  @override
  String get cancelWhyTitle => 'Why are you cancelling?';

  @override
  String get keepMyRide => 'Keep my ride';

  @override
  String get payByTitle => 'Pay by';

  @override
  String get okButton => 'OK';

  @override
  String get aboutTitle => 'About';

  @override
  String get policiesHeading => 'POLICIES AND INFORMATION';

  @override
  String get invalidTripId => 'Error: Invalid Trip ID format.';

  @override
  String get noActiveTripId =>
      'Error: No active trip ID found. Please refresh.';

  @override
  String get receiptNotReady => 'The receipt is not ready yet.';

  @override
  String get pickImageFailed =>
      'Failed to pick image. Please check permissions.';

  @override
  String get termsLink => 'Terms of service';

  @override
  String get privacyLink => 'Privacy policy';

  @override
  String get signInEmailTitle => 'Your email';

  @override
  String get phoneNumberLabel => 'PHONE NUMBER';

  @override
  String get emailLabel => 'EMAIL';

  @override
  String get signInButton => 'Sign in';

  @override
  String get mfaCodeHint => '6-digit authenticator code';

  @override
  String get signInFailed => 'Could not sign in';

  @override
  String get resetLinkSent =>
      'If that address belongs to an account, we have sent a reset link.';

  @override
  String get otpRequestFailed => 'Failed to request OTP. Please try again.';

  @override
  String get verifyTitle => 'Enter the code';

  @override
  String verifySentTo(String phone) {
    return 'We sent a 6-digit code to $phone';
  }

  @override
  String verifyResendIn(String time) {
    return 'Resend code in $time';
  }

  @override
  String get verifyResend => 'Resend code';

  @override
  String get verifyButton => 'Verify';

  @override
  String get changeNumber => 'Change number';

  @override
  String homeHeadlineNamed(String name) {
    return 'Where are you going, $name?';
  }

  @override
  String get homeHeadline => 'Where are you going?';

  @override
  String get youAreHere => 'You are here';

  @override
  String get pickupHint => 'Enter pickup point';

  @override
  String get searchDestination => 'Search destination';

  @override
  String get faresFromHere => 'Fares from here, right now';

  @override
  String get fareLockLine =>
      'Locked when you book. It changes only if your trip changes.';

  @override
  String get tapToSeeFares => 'Tap to see fares';

  @override
  String get tabRide => 'Ride';

  @override
  String get tabTrips => 'Trips';

  @override
  String get tabAccount => 'Account';

  @override
  String get wallet => 'Wallet';

  @override
  String waysToGo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ways to get there',
      one: '1 way to get there',
    );
    return '$_temp0';
  }

  @override
  String get tagCheapest => 'Cheapest';

  @override
  String get tagFastest => 'Fastest';

  @override
  String bookClass(String name, String fare) {
    return 'Book $name · $fare';
  }

  @override
  String get selectRide => 'Select a ride';

  @override
  String get change => 'Change';

  @override
  String get payCash => 'Cash';

  @override
  String get payWallet => 'Wallet';

  @override
  String get payOnline => 'UPI / card';

  @override
  String get fareTicket => 'Your fare ticket';

  @override
  String get fareLocked =>
      'Locked when you book. It changes only if your trip changes.';

  @override
  String get pickupLabel => 'Pickup';

  @override
  String get dropLabel => 'Drop';

  @override
  String get edit => 'Edit';

  @override
  String get dragToMove => 'Drag the map to move your pickup';

  @override
  String seeHowWorkedOut(String fare) {
    return 'See how $fare is worked out';
  }

  @override
  String get confirmAndBook => 'Confirm pickup and book';

  @override
  String findingClass(String name) {
    return 'Finding your $name';
  }

  @override
  String fareLockedAt(String fare) {
    return 'Fare locked at $fare';
  }

  @override
  String get waitingAccept => 'Waiting for one to accept';

  @override
  String get closeAppNote => 'You can close the app; we will notify you.';

  @override
  String get freeToCancel => 'Free to cancel';

  @override
  String get cancelRequest => 'Cancel request';

  @override
  String minutesShort(int n) {
    return '$n min';
  }

  @override
  String driverOnWay(String name) {
    return '$name is on the way';
  }

  @override
  String driverArrived(String name) {
    return '$name has arrived';
  }

  @override
  String get yourDriver => 'Your driver';

  @override
  String get ridePin => 'Ride PIN';

  @override
  String get ridePinHint => 'Tell it to your driver in the car';

  @override
  String get call => 'Call';

  @override
  String get message => 'Message';

  @override
  String get safety => 'Safety';

  @override
  String get cancelRide => 'Cancel ride';

  @override
  String arrivingAbout(String time) {
    return 'Arriving about $time';
  }

  @override
  String get arrivingSoon => 'Arriving soon';

  @override
  String minutesLeft(int n) {
    return '$n min left';
  }

  @override
  String onTheWayTo(String place) {
    return 'On the way to $place';
  }

  @override
  String get locked => 'Locked';

  @override
  String get viewSummary => 'View summary';

  @override
  String get ticketSaid => 'Your ticket said';

  @override
  String get tripCost => 'Trip cost';

  @override
  String get exactlyQuoted => 'Exactly what you were quoted';

  @override
  String get promotion => 'Promotion';

  @override
  String differenceUnexplained(String amount) {
    return 'Difference $amount: the reason is not available yet';
  }

  @override
  String get howItAddsUp => 'How it adds up';

  @override
  String payBy(String amount, String method) {
    return 'Pay $amount by $method';
  }

  @override
  String payingCash(String amount, String name) {
    return 'Paying cash? Give $amount to $name';
  }

  @override
  String rateDriver(String name) {
    return 'Rate $name';
  }

  @override
  String get inDanger => 'In danger?';

  @override
  String get holdForSos =>
      'Hold 2 seconds for SOS. Our team is alerted at once.';

  @override
  String callEmergency(String number) {
    return 'Call $number';
  }

  @override
  String get reportSomething => 'Report something';

  @override
  String get callSupport => 'Call SaaradhiGo support';

  @override
  String noClassFree(String name) {
    return 'No $name free near you';
  }

  @override
  String get notCharged => 'You have not been charged';

  @override
  String get noDriversNearbyNow => 'No drivers nearby right now';

  @override
  String get keepLooking => 'Keep looking';

  @override
  String get tryAnotherRide => 'Or try another ride';

  @override
  String get changeRide => 'Change ride';

  @override
  String get paymentFailed => 'Payment did not go through';

  @override
  String get moneyComesBack =>
      'If money left your account, it will come back to you.';

  @override
  String refundWithin(int days) {
    return 'It comes back within $days working days.';
  }

  @override
  String get stillToPay => 'Still to pay';

  @override
  String get tryAnotherWay => 'Try again or pay another way';

  @override
  String get talkSupportPayment => 'Talk to support about this payment';

  @override
  String get goHome => 'Go home';

  @override
  String get noDriversNearby => 'No drivers nearby';

  @override
  String seatsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n seats',
      one: '1 seat',
    );
    return '$_temp0';
  }

  @override
  String fareUpdatedTimePassed(String fare) {
    return 'Fare updated to $fare because time passed';
  }

  @override
  String fareUpdatedPickupChanged(String fare) {
    return 'Fare updated to $fare because the pickup changed';
  }

  @override
  String get fareUpdating => 'Updating your fare';

  @override
  String askedDriversNearby(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Asked $n drivers nearby',
      one: 'Asked 1 driver nearby',
    );
    return '$_temp0';
  }

  @override
  String get yourRides => 'Your rides';

  @override
  String get paymentMethods => 'Payment methods';

  @override
  String get notifications => 'Notifications';

  @override
  String get referFriend => 'Refer a friend';

  @override
  String get profile => 'Profile';

  @override
  String get helpSupport => 'Help and support';

  @override
  String get personalInfo => 'Personal information';

  @override
  String get privacySecurity => 'Privacy and security';

  @override
  String get logOut => 'Log out';

  @override
  String get currentLocation => 'Current Location';

  @override
  String get useMyLocation => 'Use my location';

  @override
  String get selectPickupFirst => 'Please select pickup location first';

  @override
  String get locationServicesOff =>
      'Location services are disabled. Please enable them in settings.';

  @override
  String get locationDenied => 'Location permissions are denied.';

  @override
  String get phoneNotificationsOff =>
      'Notifications are off for SaaradhiGo on this phone, so ride updates won\'t ring.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get locationDeniedForever =>
      'Location is off for SaaradhiGo. Turn it on in Settings.';

  @override
  String get locationNotFound =>
      'We couldn\'t find your location. Enter your pickup point.';

  @override
  String get resumingRide => 'Resuming your active ride...';

  @override
  String get activeRideTitle => 'Active ride';

  @override
  String get activeRideBody =>
      'You already have an active ride request or trip. Would you like to view it?';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get whereTo => 'Where to?';

  @override
  String get placesAppearHere => 'Places you ride to will appear here.';

  @override
  String get back => 'Back';

  @override
  String get findingSaaradhi => 'Finding your Saaradhi';

  @override
  String get noSaaradhiNearby => 'No Saaradhi nearby right now';

  @override
  String get cancelSearchTitle => 'Cancel the search?';

  @override
  String get cancelSearchBody =>
      'Are you sure you want to cancel your ride request?';

  @override
  String get wait => 'Wait';

  @override
  String get cancelAnyway => 'Cancel anyway';

  @override
  String get ongoingRideTitle => 'Ongoing ride';

  @override
  String get cancelActiveRequestBody =>
      'You have an active ride request. Are you sure you want to cancel?';

  @override
  String get cancelOngoingRideBody =>
      'Are you sure you want to cancel your ongoing ride?';

  @override
  String get continueRide => 'Continue ride';

  @override
  String get driverPhoneUnavailable =>
      'Driver phone unavailable. Use in-app chat instead.';

  @override
  String get dialerUnavailable => 'Could not open dialer on this device.';

  @override
  String get callFailed => 'Could not start a call.';

  @override
  String get payWithCashTitle => 'Pay with Cash';

  @override
  String get handToDriver => 'Hand it to your driver';

  @override
  String get payFromWallet => 'Pay from Wallet';

  @override
  String get notEnoughBalance => 'Not enough balance';

  @override
  String get payViaUpiCard => 'Pay via UPI/Card';

  @override
  String get payCashInstead => 'Pay with Cash instead?';

  @override
  String get thanksForRating => 'Thanks for rating your trip.';

  @override
  String get insufficientBalance => 'Insufficient Balance';

  @override
  String get wouldYouLike => 'Would you like to:';

  @override
  String get addMoney => 'Add Money';

  @override
  String get payUpiCard => 'Pay with UPI/Card';

  @override
  String get cashReceived => 'Cash payment received. Thank you.';

  @override
  String get signInToPay => 'Please sign in again to pay for this trip.';

  @override
  String get noActiveTrip =>
      'No active trip found. Please refresh and try again.';

  @override
  String get searchForHelp => 'Search for help';

  @override
  String get howWasRide => 'How was your ride?';

  @override
  String get done => 'Done';

  @override
  String get couldNotSaveRating => 'Could not save your rating.';

  @override
  String get messageDriverHint => 'Message your driver';

  @override
  String get noRidesYet => 'No rides yet';

  @override
  String get ridesShowHere => 'Rides you take will show here.';

  @override
  String get setPickupFirst => 'Set your pickup on the home screen first.';

  @override
  String get rideHereAgain => 'Ride here again';

  @override
  String get mapUnavailable => 'Map unavailable';

  @override
  String get checkConnection => 'Please check your connection';

  @override
  String get retry => 'Retry';

  @override
  String get faresUnavailable => 'Unable to load fare estimates';

  @override
  String get checkConnectionRetry =>
      'Please check your connection and try again';

  @override
  String get cancelGoBack => 'Are you sure you want to cancel and go back?';

  @override
  String get passwordHint => 'Password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get enterEmail => 'Enter your email address';

  @override
  String get enterPassword => 'Enter your password';

  @override
  String get validPhone => 'Please enter a valid phone number';

  @override
  String get otpSent => 'OTP sent. Check your messages.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get searchingForDriver => 'Searching for a driver';

  @override
  String get confirmPickup => 'Confirm pickup';

  @override
  String get shareOnlyInCar => 'Share only in the car';

  @override
  String get youHaveArrived => 'You have arrived';

  @override
  String get filterAll => 'All';

  @override
  String get filterPayments => 'Payments';

  @override
  String get tripDetailsCopied => 'Trip details copied — paste to share';

  @override
  String get holdToSendAlert => 'Hold to send alert';

  @override
  String get ratingCommentHint => 'Anything you want us to know? (optional)';

  @override
  String get submitRating => 'Submit rating';

  @override
  String get remove => 'Remove';

  @override
  String get promoCodeHint => 'Promo code';

  @override
  String get youPay => 'You pay';

  @override
  String get cancel => 'Cancel';

  @override
  String get enterEmailFirst =>
      'Enter your email address first, then tap again';

  @override
  String get update => 'Update';

  @override
  String get navHome => 'Home';

  @override
  String get navHistory => 'History';

  @override
  String get helpRideIssues => 'Ride issues';

  @override
  String get helpPaymentWallet => 'Payment & Wallet';

  @override
  String get helpAccountApp => 'Account & App';

  @override
  String get reportProblem => 'Report a problem';

  @override
  String get supportRepliesInApp => 'Support replies in the app';

  @override
  String get emailSupport => 'Email Support';

  @override
  String get searchIssues => 'Search for issues...';

  @override
  String get twoFactor => 'Two-Factor Authentication';

  @override
  String get changePassword => 'Change Password';

  @override
  String get locationPermissions => 'Location Permissions';

  @override
  String get notificationPreferences => 'Notification Preferences';

  @override
  String get manageMyData => 'Manage My Data';

  @override
  String get alwaysOnRides =>
      'Always on. Needed for your rides and your safety.';

  @override
  String get offUnlessOn => 'Off unless you turn it on.';

  @override
  String get prefOn => 'On';

  @override
  String get prefOff => 'Off';

  @override
  String get rideUpdatesWhatsapp => 'Ride updates on WhatsApp';

  @override
  String get offersWhatsapp => 'Offers on WhatsApp';

  @override
  String get copiedPasteChat => 'Copied. Paste it into any chat.';

  @override
  String get referralCopied => 'Referral code copied';

  @override
  String get copy => 'Copy';

  @override
  String get share => 'Share';

  @override
  String get camera => 'Camera';

  @override
  String get gallery => 'Gallery';

  @override
  String get emergencyPhoneHint => 'Emergency phone number';

  @override
  String get problemType => 'Type of problem';

  @override
  String get describeProblem => 'Describe the problem';

  @override
  String get submit => 'Submit';

  @override
  String get saaradhiWallet => 'SaaradhiGo Wallet';

  @override
  String get addPaymentMethod => 'Add New Payment Method';

  @override
  String get searchADestination => 'Search a destination';

  @override
  String get accountYourTrips => 'Your trips';

  @override
  String get accountTripsHint => 'Receipts match the locked fare';

  @override
  String get accountSavedPlaces => 'Saved places';

  @override
  String get accountNoSavedPlaces => 'No saved places yet';

  @override
  String get accountPayment => 'Payment';

  @override
  String get accountTheme => 'Theme';

  @override
  String get accountHelp => 'Help';

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get accountDelete => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'Your account and personal details will be removed. This cannot be undone.';

  @override
  String get deleteAccountConfirm => 'Delete';

  @override
  String get deleteAccountFailed => 'Could not delete your account. Try again.';

  @override
  String get menu => 'Menu';

  @override
  String get chooseARide => 'Choose a ride';

  @override
  String fareHeldMin(int n) {
    return 'Fare held $n min';
  }

  @override
  String arrivingInMin(int n) {
    return 'Arriving in $n min';
  }

  @override
  String get statusOnTheWay => 'On the way';

  @override
  String get statusArrived => 'Arrived';

  @override
  String get yourRideCode => 'Your ride code';

  @override
  String get tellDriverInPerson => 'Tell the driver in person';

  @override
  String get showCode => 'Show';

  @override
  String get hideCode => 'Hide';

  @override
  String get savedWork => 'Work';

  @override
  String get loadErrWallet => 'We couldn\'t load your wallet.';

  @override
  String get loadErrTrips => 'We couldn\'t load your trips.';

  @override
  String get loadErrPlaces => 'We couldn\'t load your places.';

  @override
  String get authSessionExpired =>
      'Your session has expired. Please log in again.';

  @override
  String get placeSetHome => 'Set home';

  @override
  String get placeSetWork => 'Set work';

  @override
  String get placeAdd => 'Add a place';

  @override
  String get placeEdit => 'Edit place';

  @override
  String get placeSaveThis => 'Save this place';

  @override
  String get placeSave => 'Save';

  @override
  String get placeSearchHint => 'Search for an address';

  @override
  String get placeDragHint => 'Move the map to put the pin on the spot';

  @override
  String get placeLabel => 'Save as';

  @override
  String get placeOther => 'Other';

  @override
  String get placeNameHint => 'Name, like Gym';

  @override
  String get placeNameRequired => 'Give this place a name';

  @override
  String get placeDeleteTitle => 'Delete this place?';

  @override
  String placeDeleteBody(String name) {
    return '$name will be removed from your saved places.';
  }

  @override
  String get placeDelete => 'Delete';

  @override
  String get placeSaveFailed => 'We couldn\'t save this place. Try again.';

  @override
  String get placeDeleteFailed => 'We couldn\'t delete this place. Try again.';

  @override
  String get placeLimitHome => 'You already have a Home. Edit it instead.';

  @override
  String get placeLimitWork => 'You already have a Work. Edit it instead.';

  @override
  String placeLimitOther(int count) {
    return 'You can save up to $count other places.';
  }

  @override
  String get placeOutsideArea => 'Outside our service area for now';

  @override
  String get placeNoResults => 'No places found';

  @override
  String get trustedContacts => 'Trusted contacts';

  @override
  String trustedContactsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trusted contacts',
      one: '1 trusted contact',
    );
    return '$_temp0';
  }

  @override
  String get trustedContactsNone => 'No trusted contacts yet';

  @override
  String get contactAdd => 'Add a contact';

  @override
  String get contactName => 'Name';

  @override
  String get contactPick => 'Pick from contacts';

  @override
  String contactRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get contactRemoveBody =>
      'They won\'t get links to your trips any more.';

  @override
  String get contactOptedOut => 'Stopped getting messages';

  @override
  String get contactsLoadErr => 'We couldn\'t load your trusted contacts.';

  @override
  String get contactSaveFailed => 'We couldn\'t add this contact. Try again.';

  @override
  String get contactRemoveFailed =>
      'We couldn\'t remove this contact. Try again.';

  @override
  String get shareTrip => 'Share trip';

  @override
  String shareTripText(String url) {
    return 'Follow my SaaradhiGo trip: $url';
  }

  @override
  String get shareLinkAgain => 'Share the link again';

  @override
  String get stopSharing => 'Stop sharing';

  @override
  String get sharingStopped => 'Sharing stopped';

  @override
  String get shareFailed => 'We couldn\'t share this trip. Try again.';

  @override
  String get linkCopied => 'Link copied';

  @override
  String get placeOutsideServiceArea =>
      'This place is outside our service area';

  @override
  String placeOutsideServiceAreaNamed(String area) {
    return 'This place is outside our service area ($area)';
  }

  @override
  String get chooseAnotherDrop =>
      'Choose a place inside the area to see fares.';

  @override
  String includesTollsFees(String amount) {
    return 'Includes $amount tolls & fees';
  }

  @override
  String get priceDetails => 'Price details';

  @override
  String get onlinePayUnavailableCash =>
      'Online payment isn\'t available for this trip. Please pay your driver in cash.';

  @override
  String get onlinePayUnavailable =>
      'Online payment isn\'t available for this trip right now. Please contact support.';

  @override
  String get onlinePayUnavailableBooking =>
      'Online payment isn\'t available here yet. You can pay in cash.';

  @override
  String get savedCardMayBeCharged =>
      'Your saved card may be charged for completed trips, including if a payment at trip end doesn\'t go through.';

  @override
  String get useAnotherCard => 'Use another card';

  @override
  String get savedCardCantBeUsed =>
      'Your saved card can\'t be used. Pay with another card.';

  @override
  String get notifSearchingTitle => 'Searching for a driver…';

  @override
  String get notifDriverAssigned => 'Driver assigned';

  @override
  String get notifDriverArrived => 'Driver has arrived';

  @override
  String get notifRideInProgress => 'Ride in progress';

  @override
  String notifFindingDriverTo(String dest) {
    return 'Finding the nearest driver to take you to $dest';
  }

  @override
  String get notifFindingDriver => 'Finding the nearest driver';

  @override
  String get notifDriverOnWay => 'Your driver is on the way to pick you up';

  @override
  String get notifDriverAtPickup => 'Your driver is at the pickup point';

  @override
  String notifOnTheWayTo(String dest) {
    return 'On the way to $dest';
  }

  @override
  String get notifOnTheWay => 'On the way';

  @override
  String get notifTapOpen => 'Tap to open SaaradhiGo';

  @override
  String get notifYourRide => 'Your ride';

  @override
  String notifRideToDest(String dest) {
    return 'To $dest';
  }

  @override
  String get setDestinationTitle => 'Set Destination';

  @override
  String get confirmLocation => 'Confirm Location';

  @override
  String get emergencyServices => 'Emergency services';

  @override
  String get vehicleAuto => 'Auto';

  @override
  String get vehicleMini => 'Mini';

  @override
  String get vehicleSedan => 'Sedan';

  @override
  String get vehicleSuv => 'SUV';

  @override
  String get vehicleBike => 'Bike';

  @override
  String get vehicleRide => 'Ride';

  @override
  String get pfPersonalInfo => 'Personal information';

  @override
  String get pfSetPhoto => 'Set profile photo';

  @override
  String get pfFullName => 'Full name';

  @override
  String get pfEnterFullName => 'Enter your full name';

  @override
  String get pfEmail => 'Email address';

  @override
  String get pfPhone => 'Phone number';

  @override
  String get pfPhoneHint => 'Phone number';

  @override
  String get pfGender => 'Gender';

  @override
  String get pfGenderMale => 'Male';

  @override
  String get pfGenderFemale => 'Female';

  @override
  String get pfGenderOther => 'Other';

  @override
  String get pfGenderNoSay => 'Prefer not to say';

  @override
  String get pfDob => 'Date of birth';

  @override
  String get pfDateHint => 'YYYY-MM-DD';

  @override
  String get pfEmergencyContact => 'Emergency contact';

  @override
  String get pfEmergencyNote =>
      'Used only in case of emergencies during your ride.';

  @override
  String get pfResidential => 'Residential address';

  @override
  String get pfHouseApt => 'House / apt';

  @override
  String get pfStreet => 'Street name';

  @override
  String get pfCity => 'City';

  @override
  String get pfCityHint => 'Your city';

  @override
  String get pfSelectCity => 'Select your city';

  @override
  String get pfSelectGender => 'Select gender';

  @override
  String get pfSaveChanges => 'Save changes';

  @override
  String get pfRequiredFields => 'Full name, email, and gender are required.';

  @override
  String get pfRequiredNameEmail => 'Full name and email are required.';

  @override
  String get pfUpdated => 'Profile updated successfully!';

  @override
  String get pfUpdateFailed => 'Failed to update profile.';

  @override
  String get pfChooseImageFrom => 'Choose image from';

  @override
  String get pfCamera => 'Camera';

  @override
  String get pfGallery => 'Gallery';

  @override
  String get pfReferralAdded => 'Referral code added';

  @override
  String get pfCompleteProfile => 'Complete Profile';

  @override
  String get pfSafetyFirst => 'Safety First';

  @override
  String get pfViewRide => 'View ride';

  @override
  String get pfWallet => 'Wallet';

  @override
  String get pfOngoingRide => 'Ongoing ride';

  @override
  String get pfLive => 'Live';

  @override
  String get locationError => 'We could not get your location.';

  @override
  String get pickupOutsideArea => 'Pickup location outside our service area';

  @override
  String get paymentStartFailed => 'Payment could not be started.';

  @override
  String get doneButton => 'Done';

  @override
  String get cardNothingToPay =>
      'Nothing else to pay. Your receipt is below and in your email.';

  @override
  String holdToSendHint(String n) {
    return 'Press and hold for $n seconds to send';
  }

  @override
  String versionLabel(String v) {
    return 'Version $v';
  }

  @override
  String get ratingChooseStars => 'Choose between 1 and 5 stars.';

  @override
  String get ratingNotSaved =>
      'Could not reach the server. Your rating was not saved.';

  @override
  String get cashSwitchRefused =>
      'This trip cannot be paid in cash. Please contact support.';

  @override
  String sosSignedOut(String number) {
    return 'You are signed out. Please sign in again, or call $number directly.';
  }

  @override
  String sosAlertFailedCode(String code, String number) {
    return 'We could not alert our team (error $code). Please call $number.';
  }

  @override
  String sosNoResponse(String number) {
    return 'No response from our team. Please call $number now.';
  }

  @override
  String sosUnreachable(String number) {
    return 'We could not reach our team. Please call $number now.';
  }

  @override
  String sosCouldNotAlert(String number) {
    return 'We could not alert our team. Please call $number.';
  }

  @override
  String sosCallNow(String number) {
    return 'Call $number now';
  }

  @override
  String get msgCashNotAvailable =>
      'Cash isn\'t available for this ride. Please choose another payment method.';

  @override
  String get msgCashNotAvailableBooking =>
      'Cash isn\'t available for this ride right now. Please contact support if you need help.';

  @override
  String get msgUnpaidFallback => 'Pay for your last trip to book again.';

  @override
  String get msgPaymentUnavailable =>
      'Failed to initiate payment. Please try again.';

  @override
  String get msgNotCharged => 'Not charged';

  @override
  String get msgPaymentConfirming => 'Payment received, confirming...';

  @override
  String get msgPaymentStillConfirming =>
      'Your payment was received and is still being confirmed. We\'ll update you shortly; you do not need to pay again.';

  @override
  String get msgUnpaidPaid => 'Paid. You can book now.';

  @override
  String get msgUnpaidFailed =>
      'We couldn\'t take the payment. Please try again.';

  @override
  String get msgNoDriver =>
      'No driver accepted your request. Please try again.';

  @override
  String get msgSearchUnreachable =>
      'We couldn\'t reach SaaradhiGo. Check your connection and try again.';

  @override
  String get msgBookingFailed =>
      'We couldn\'t book your ride. Please try again.';

  @override
  String get msgPaidThanks => 'Paid. Thank you.';

  @override
  String get msgPaidChooseAgain => 'Paid. Choose your ride again to book.';

  @override
  String msgPaidMoreToPay(String left) {
    return 'Paid. $left more to pay.';
  }

  @override
  String get msgCashNotAvailableTrip =>
      'Cash is not available for this trip. Please contact support.';

  @override
  String get msgCardUnavailable =>
      'Card payment is not available right now. Please try again.';

  @override
  String waitingTerms(String free, String rate) {
    return 'Waiting: the first $free min are free, then $rate/min. Waiting goes to your driver.';
  }

  @override
  String get useUpiCard => 'Use UPI/Card';

  @override
  String get walletTopUp => 'Wallet Top-up';

  @override
  String get ridePayment => 'Ride payment';

  @override
  String distanceKm(String n) {
    return '$n km';
  }

  @override
  String distanceMi(String n) {
    return '$n mi';
  }

  @override
  String durationHoursMin(String h, String m) {
    return '$h h $m min';
  }

  @override
  String get payUpiName => 'UPI';

  @override
  String get payCardName => 'Card';

  @override
  String get msgRideCancelledByDriver => 'Ride was cancelled by driver.';

  @override
  String get msgRideCancelled => 'Ride was cancelled.';

  @override
  String get msgNotChargedTrip => 'You were not charged for this trip.';

  @override
  String msgPayCashToDriver(String amount) {
    return 'Pay $amount to your driver in cash. They will confirm it once collected.';
  }

  @override
  String get msgWalletCreditsNote =>
      'Earned from refunds, promos, and customer support credits. Apply at checkout on your next ride.';

  @override
  String get msgWalletToppedUpContinue =>
      'Your wallet has been topped up. Continue to complete your ride payment.';

  @override
  String get msgWalletUpdated =>
      'Your wallet balance has been updated successfully.';

  @override
  String get msgUpdateApp => 'Please update the app to continue.';

  @override
  String get msgPaymentVerifyFailed => 'Payment verification failed.';

  @override
  String get psTitle => 'Privacy & Security';

  @override
  String get psAccountSecurity => 'Account Security';

  @override
  String get psTwoFactorSub =>
      'Add an extra layer of security to your account.';

  @override
  String get psPasswordSub =>
      'Update your password regularly to keep your account safe.';

  @override
  String get psDataPrivacy => 'Data Privacy';

  @override
  String get psLocationSub =>
      'Control when SaaradhiGo can access your location.';

  @override
  String get psNotificationsSub =>
      'Choose how you want to receive offers and updates.';

  @override
  String get psDataSub => 'Download or delete your account data securely.';

  @override
  String get rpThanks => 'Thanks — we have it';

  @override
  String rpReference(String id) {
    return 'Your reference is #$id. Support will reply in the app.';
  }

  @override
  String get rpReplyInApp => 'Support will reply in the app.';

  @override
  String get rpWhatWentWrong => 'What went wrong?';

  @override
  String get rpHelper => 'Include what happened and when, if you can.';

  @override
  String get rpDescribe => 'Please describe the problem.';

  @override
  String get rpTooShort => 'A sentence or two helps support act on it.';

  @override
  String rpAttachedTrip(String id) {
    return 'This will be attached to trip #$id.';
  }

  @override
  String get npSaveFailed =>
      'We couldn\'t save that change. Your setting has not changed.';

  @override
  String get npChannelInApp => 'In the app';

  @override
  String get npChannelPush => 'Push notifications';

  @override
  String get npChannelSms => 'SMS';

  @override
  String get npChannelEmail => 'Email';

  @override
  String get npRideUpdates => 'Ride and account updates';

  @override
  String get npOffers => 'Offers and news';

  @override
  String get npOffersNote =>
      'Choose where you would like to hear about offers. You can change this at any time.';

  @override
  String get npTitle => 'Notification preferences';

  @override
  String get npLoadFailed => 'We couldn\'t load your notification preferences.';

  @override
  String get rfTitle => 'Refer & Earn';

  @override
  String get rfLoadFailed => 'We couldn\'t load your referral details.';

  @override
  String get rfYourCode => 'Your referral code';

  @override
  String get rfNoOffer =>
      'There is no referral offer running right now. Your code stays the same and will work when one starts.';

  @override
  String get rfYourInvites => 'Your invites';

  @override
  String get rfInvited => 'Invited';

  @override
  String get rfCompletedRides => 'Completed rides';

  @override
  String get rfPendingReview => 'Pending review';

  @override
  String rfRewardsEarned(String amount) {
    return 'Rewards earned: $amount';
  }

  @override
  String get rfNoRewards => 'No rewards earned yet';

  @override
  String rfPendingAmount(String amount) {
    return 'Pending review: $amount';
  }

  @override
  String get rfNobodyYet =>
      'Nobody has used your code yet. Share it to get started.';

  @override
  String rfShareText(String code) {
    return 'Join me on SaaradhiGo. Use my referral code $code when you sign up.';
  }

  @override
  String rfOfferBoth(String rides, String mine, String theirs) {
    return 'When a friend you invite $rides, you get $mine and they get $theirs.';
  }

  @override
  String rfOfferMine(String rides, String mine) {
    return 'When a friend you invite $rides, you get $mine.';
  }

  @override
  String rfOfferTheirs(String rides, String theirs) {
    return 'When a friend you invite $rides, they get $theirs.';
  }

  @override
  String get rfOfferNone => 'Invite friends to SaaradhiGo with your code.';

  @override
  String rfCompletesRides(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'completes $n rides',
      one: 'completes 1 ride',
    );
    return '$_temp0';
  }

  @override
  String get rfFirstRides => 'takes their first rides';

  @override
  String get rfJoinedPending =>
      'You joined with a referral code. Your reward is pending review.';

  @override
  String rfJoinedProgress(String done, String total, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'rides',
      one: 'ride',
    );
    return 'You joined with a referral code: $done of $total $_temp0 done.';
  }

  @override
  String get rfJoined => 'You joined with a referral code.';

  @override
  String rfRowRewardEarned(String amount) {
    return 'Reward earned: $amount';
  }

  @override
  String get rfRowCompleted => 'Completed';

  @override
  String get rfRowOnItsWay => 'Reward on its way';

  @override
  String rfRowProgress(String done, String total, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'rides',
      one: 'ride',
    );
    return '$done of $total $_temp0';
  }

  @override
  String get rfRowJoined => 'Joined';

  @override
  String get rfRefuseSelf => 'That\'s your own code. Ask a friend for theirs.';

  @override
  String get rfRefuseAlready =>
      'A referral code has already been used on this account.';

  @override
  String get rfRefuseNotFound =>
      'We couldn\'t find that referral code. Please check it and try again.';

  @override
  String get rfRefuseDevice =>
      'A referral code has already been used on this phone.';

  @override
  String get rfRefuseNoCampaign =>
      'There is no referral offer running right now.';

  @override
  String get rfRefuseTooLate =>
      'A referral code can only be added before your first ride.';

  @override
  String get rfRefuseNotEligible =>
      'Referral codes aren\'t available for this account.';

  @override
  String get rfRefuseDefault =>
      'We couldn\'t add that referral code. You can still use the app and add it later from Refer & Earn.';

  @override
  String get promoNotFound => 'That code isn\'t valid.';

  @override
  String get promoNotYetValid => 'That code isn\'t active yet.';

  @override
  String get promoExpired => 'That code has expired.';

  @override
  String get promoWrongZone =>
      'That code isn\'t available for this pickup area.';

  @override
  String get promoMinFare =>
      'This ride doesn\'t meet the minimum fare for that code.';

  @override
  String get promoUserLimit => 'You\'ve already used that code.';

  @override
  String get promoLimitReached => 'That code has been fully claimed.';

  @override
  String get promoBudgetExhausted => 'That offer has ended.';

  @override
  String get promoNewRidersOnly => 'That code is for first-time riders only.';

  @override
  String get promoInvalid => 'That code couldn\'t be applied.';

  @override
  String promoCheckFare(String message) {
    return '$message Please check the fare and book again.';
  }

  @override
  String get errNoConnection =>
      'Could not reach SaaradhiGo. Check your connection.';

  @override
  String get errCodeNotAccepted => 'That code was not accepted.';

  @override
  String get errInvalidLogin => 'Invalid email or password.';

  @override
  String get errOtpRequest =>
      'Failed to request OTP. Please check your number.';

  @override
  String get errOtpInvalid => 'Invalid OTP. Please try again.';

  @override
  String get errProfileFetch => 'Failed to fetch profile.';

  @override
  String get errSessionClear => 'Failed to clear session.';

  @override
  String get errNotifNoServer =>
      'Could not reach the server. Check your connection.';

  @override
  String errNotifLoadStatus(String status) {
    return 'Could not load notifications (error $status).';
  }

  @override
  String get errNotifLoad => 'Could not load notifications.';

  @override
  String get msgDispatchFailed =>
      'We couldn\'t start the driver search. Please try again.';

  @override
  String get cancelReasonChangedPlans => 'Changed my plans';

  @override
  String get cancelReasonMistake => 'Booked by mistake';

  @override
  String get cancelReasonTooLong => 'The wait is too long';

  @override
  String get cancelReasonOther => 'Something else';

  @override
  String get cancelReasonNoShow => 'The driver did not arrive';

  @override
  String get cancelReasonWrongLocation => 'The pickup point is wrong';

  @override
  String get cancelReasonUnsafe => 'I feel unsafe';

  @override
  String get payOnlineNote =>
      'You pay the locked fare online at the end of the trip. If it fails, you can try again or pay cash.';

  @override
  String get ltPastRideWaiting => 'A past ride is waiting for payment';

  @override
  String get ltOtpResent => 'New OTP sent. Check your messages.';

  @override
  String get ltOtpIncomplete => 'Please enter the complete 6-digit OTP';

  @override
  String get ltOtpVerified => 'OTP verified successfully';

  @override
  String get ltRideCancelledTitle => 'Ride cancelled';

  @override
  String get ltReturningHome => 'Returning to home...';

  @override
  String get ltComingSoonTitle => 'We\'re coming soon to your area!';

  @override
  String ltComingSoonBody(String areas) {
    return 'Our services are currently available only in $areas.\nWe\'ll expand to your location soon!';
  }

  @override
  String get ltUpdateRequired => 'Update required';

  @override
  String get ltLaunchThanks => 'Thanks. We\'ll tell you when we launch.';

  @override
  String get ltBookNow => 'Book now';

  @override
  String get ltAddMoney => 'Add Money';

  @override
  String get ltCurrentBalance => 'Current Balance';

  @override
  String get ltTopUpAmount => 'Top up amount';

  @override
  String get ltProceedToPay => 'Proceed to Pay';

  @override
  String ltMinAmount(String amount) {
    return 'Minimum amount is $amount';
  }

  @override
  String ltMaxAmount(String amount) {
    return 'Maximum amount is $amount';
  }

  @override
  String get ltNotifications => 'Notifications';

  @override
  String get ltMarkAllRead => 'Mark all as read';

  @override
  String get ltNotifLoadFail => 'Could not load notifications';

  @override
  String get ltNoNotifications => 'No notifications yet';

  @override
  String ltTransactionId(String id) {
    return 'Transaction ID: $id';
  }

  @override
  String ltNewBalance(String amount) {
    return 'New Balance: $amount';
  }

  @override
  String get ltGoHome => 'Go Home';

  @override
  String get ltRetry => 'Retry';

  @override
  String get ltPaymentSuccessful => 'Payment Successful';

  @override
  String get ltCancelRideQ => 'Cancel ride?';

  @override
  String get ltCancelRideBtn => 'Cancel ride';

  @override
  String ltWalletShort(String balance, String fare) {
    return 'Your wallet balance ($balance) is less than the fare ($fare).';
  }

  @override
  String get ltViewReceipt => 'View receipt';

  @override
  String get ltCancelTripQ => 'Cancel trip?';

  @override
  String get ltKeepGoing => 'Keep Going';

  @override
  String get ltTripChat => 'Trip chat';

  @override
  String get ltShowMore => 'Show more';

  @override
  String ltPendingNotSpendable(String amount) {
    return 'Pending review: $amount (not spendable yet)';
  }

  @override
  String get ltNoTransactions => 'No transactions yet';

  @override
  String get ltHelpSupport => 'Help & Support';

  @override
  String get ltPaymentMethods => 'Payment methods';

  @override
  String get ltSavedMethods => 'Saved methods';

  @override
  String ltBalance(String amount) {
    return 'Balance: $amount';
  }

  @override
  String get ltBalancePrefix => 'Balance: ';

  @override
  String ltSoonAvailable(String label) {
    return '$label will be available soon.';
  }

  @override
  String get ltSaveContinue => 'Save & Continue';

  @override
  String get ltInitiatingPayment => 'Initiating secure payment...';

  @override
  String get ltCancelThisTrip => 'Cancel this trip?';

  @override
  String get ltKeepTrip => 'Keep trip';

  @override
  String get ltCancelTrip => 'Cancel trip';

  @override
  String ltStarsTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String ltChargedToCard(String amount) {
    return 'Charged to your card: $amount';
  }

  @override
  String get ltFareDetails => 'Fare details';

  @override
  String ltPromoApplied(String code) {
    return '$code applied';
  }

  @override
  String ltPromoDiscount(String amount) {
    return 'Discount −$amount';
  }

  @override
  String ltYouPay(String amount) {
    return 'You pay $amount';
  }

  @override
  String get ltApply => 'Apply';

  @override
  String get ltNotNow => 'Not now';

  @override
  String get ltEndedBySupport => 'Ride ended by SaaradhiGo support';

  @override
  String ltDistanceDriven(String distance) {
    return 'Distance driven: $distance';
  }

  @override
  String get ltCoveredPromo => 'Covered by your promo';

  @override
  String get ltContinue => 'Continue';

  @override
  String get languageSpanish => 'Español';

  @override
  String get skipForNow => 'Skip for now';

  @override
  String get signUpPrompt => 'New to SaaradhiGo?';

  @override
  String get createAccountLink => 'Create account';

  @override
  String get createAccountHeading => 'Create your account';

  @override
  String get haveAccountPrompt => 'Already have an account?';

  @override
  String get signInLink => 'Sign in';

  @override
  String get signInToBook =>
      'Sign in or create an account to book this ride. Your trip stays as you set it.';

  @override
  String get signInToContinue => 'Sign in or create an account to continue.';

  @override
  String get guestMenuSignIn => 'Sign in or create account';

  @override
  String get noAccountYet =>
      'No account for this number yet. Let\'s create one.';

  @override
  String get signUpNameTitle => 'Your details';

  @override
  String get signUpFirstName => 'First name';

  @override
  String get signUpLastName => 'Last name';

  @override
  String get signUpEmail => 'Email';

  @override
  String get signUpEmailWhy =>
      'We send receipts here and use it to recover your account.';

  @override
  String get signUpPasswordOptional =>
      'Create a password to also sign in with email (optional)';

  @override
  String get signUpFirstNameRequired => 'Enter your first name.';

  @override
  String get signUpLastNameRequired => 'Enter your last name.';

  @override
  String get signUpEmailRequired => 'Enter your email address.';

  @override
  String get signUpEmailInvalid => 'Enter a valid email address.';

  @override
  String get signUpPasswordShort =>
      'Use at least 10 characters, or leave the password empty.';

  @override
  String get signUpFinishDetails => 'Finish your details to continue.';

  @override
  String get signUpVerifySent =>
      'We sent a link to verify your email. Check your inbox.';

  @override
  String get signUpPasswordHint => 'Password (10+ characters)';

  @override
  String get signUpCreate => 'Create account';

  @override
  String get signUpEmailInUse =>
      'That email already has an account. Use another.';

  @override
  String get signUpFailed => 'We couldn\'t create your account. Try again.';

  @override
  String get signUpVerifyAgain =>
      'Your number\'s verification expired. Enter the number again.';

  @override
  String get roleMismatchDriver =>
      'This number is registered for a driver account.';

  @override
  String get passwordSetSignIn =>
      'Your password is set. Sign in with your email and new password.';

  @override
  String get chatClosedNote => 'Chat has closed. This message was not sent.';

  @override
  String get chatNotSentNote => 'Not sent. Tap to try again.';

  @override
  String get chatSending => 'Sending...';

  @override
  String get errSomethingWrong => 'Something went wrong. Please try again.';

  @override
  String get pmNoSavedCards =>
      'No saved cards yet. You add a card when you book.';

  @override
  String get cardSetupNotCharged =>
      'You won\'t be charged now. We charge the accepted fare to this card when your ride ends.';

  @override
  String get cardSetupButton => 'Save card';

  @override
  String get pmAddCard => 'Add card';

  @override
  String get pmSetDefault => 'Set as default';

  @override
  String get pmDefaultTag => 'Default';

  @override
  String pmCardName(String brand, String last4) {
    return '$brand ·· $last4';
  }

  @override
  String pmCardExpiry(String month, String year) {
    return 'Expires $month/$year';
  }

  @override
  String get pmRemoveTitle => 'Remove this card?';

  @override
  String pmRemoveBody(String card) {
    return '$card will be removed from your account.';
  }

  @override
  String get pmCardAdded => 'Card added';

  @override
  String get pmCardRemoved => 'Card removed';

  @override
  String get pmUpdateHint =>
      'To update a card, add the new one, then remove the old one.';

  @override
  String get paymentCanceled => 'Payment cancelled.';

  @override
  String get opsCancelledNotice =>
      'SaaradhiGo support cancelled this ride. You have not been charged.';

  @override
  String get notifToday => 'Today';

  @override
  String get notifYesterday => 'Yesterday';

  @override
  String get notifEmptyHint =>
      'Trip updates, receipts and safety alerts will show up here.';

  @override
  String get signOutConfirmTitle => 'Sign out?';

  @override
  String get signOutConfirmBody =>
      'You will need to sign in again to carry on.';

  @override
  String get cancelFreeNow => 'Cancelling now is free.';

  @override
  String cancelFeeApplies(String amount) {
    return 'A cancellation fee of $amount applies.';
  }

  @override
  String get receiptTitle => 'Receipt';

  @override
  String get receiptDownload => 'Download';

  @override
  String get receiptSaved => 'Receipt saved.';

  @override
  String get receiptSaveFailed => 'Could not save the receipt.';

  @override
  String get tripCancelled => 'Cancelled';

  @override
  String tripCancellationFee(String amount) {
    return 'Cancellation fee $amount';
  }

  @override
  String get whosRiding => 'Who\'s riding?';

  @override
  String get ridingMe => 'Me';

  @override
  String get ridingSomeoneElse => 'Someone else';

  @override
  String get passengerNameLabel => 'Their name';

  @override
  String get passengerPhoneLabel => 'Their mobile number';

  @override
  String get passengerNameRequired => 'Enter their name.';

  @override
  String get passengerPhoneInvalid => 'Enter a 10-digit mobile number.';

  @override
  String ridingName(String name) {
    return 'Riding: $name';
  }

  @override
  String get chatNewMessage => 'New message from your driver';

  @override
  String get chatOpenAction => 'Open';

  @override
  String get tripChatHistory => 'Chat';

  @override
  String get chatReadOnlyNote => 'This trip has ended. You can read the chat.';

  @override
  String get tripDetailsTitle => 'Trip details';

  @override
  String waitingFreeLeft(String time) {
    return 'Free waiting: $time left';
  }

  @override
  String waitingChargeStarted(String rate) {
    return 'Waiting charge has started: $rate/min';
  }

  @override
  String get waitingLine => 'Waiting';

  @override
  String get cancelledByDriverNotice =>
      'Your driver cancelled. We\'re not charging you.';

  @override
  String get cancelledByDriverVehicle =>
      'Your driver cancelled because of a problem with the car. We\'re not charging you.';

  @override
  String get cancelledByDriverPersonal =>
      'Your driver cancelled for a personal reason. We\'re not charging you.';

  @override
  String get cancelledNoShowNotice =>
      'The driver marked you as a no-show. We\'re not charging you.';

  @override
  String cancelledNoShowFee(String fee) {
    return 'The driver marked you as a no-show. A $fee fee applies.';
  }

  @override
  String earlierCancelFee(String amount) {
    return 'Plus $amount cancellation fee from an earlier trip';
  }

  @override
  String howWasRideWith(String name) {
    return 'How was your ride with $name?';
  }

  @override
  String tipPrompt(String name) {
    return 'Add a tip for $name? 100% goes to your driver.';
  }

  @override
  String tipThanks(String name, int percent) {
    return 'Thanks! Your $percent% tip goes to $name.';
  }

  @override
  String get mapClose => 'Close';

  @override
  String get errEmailUnverified =>
      'Confirm your email address before signing in. We sent you a link when you registered.';

  @override
  String get psDataSubDelete => 'Delete your account and personal data.';

  @override
  String get accountDeleted => 'Your account has been deleted';

  @override
  String get cancelDriverTold =>
      'Your driver will be told the trip is cancelled.';

  @override
  String onBehalfPermit(String name) {
    return 'Collected on behalf of $name. SaaradhiGo pays it.';
  }

  @override
  String get onBehalfToll =>
      'Collected on behalf of the toll operator. Your driver pays it at the plaza.';

  @override
  String get onBehalfVenue =>
      'Collected on behalf of the venue. Your driver pays it at the gate.';

  @override
  String get onBehalfAirport =>
      'Collected on behalf of the airport. Your driver pays it at the gate.';

  @override
  String get payNetbanking => 'Netbanking';

  @override
  String get invTaxableValue => 'Taxable value';

  @override
  String invIncluded(String label) {
    return '$label (included)';
  }

  @override
  String get invRideTotal => 'Ride total';

  @override
  String get invTip => 'Tip';

  @override
  String get invTotalCharged => 'Total charged';

  @override
  String get invNetCharged => 'Net charged';

  @override
  String get receiptCarriedFee => 'Cancellation fee from an earlier trip';

  @override
  String get passengerOwnNumber => 'That is your own number. Choose Me.';

  @override
  String passengerRemove(String name) {
    return 'Remove $name';
  }
}

/// The translations for English, as used in the United States (`en_US`).
class AppLocalizationsEnUs extends AppLocalizationsEn {
  AppLocalizationsEnUs() : super('en_US');

  @override
  String get cancelWhyTitle => 'Why are you canceling?';

  @override
  String get msgRideCancelledByDriver => 'Ride was canceled by driver.';

  @override
  String get msgRideCancelled => 'Ride was canceled.';

  @override
  String get ltRideCancelledTitle => 'Ride canceled';

  @override
  String get paymentCanceled => 'Payment canceled.';

  @override
  String get opsCancelledNotice =>
      'SaaradhiGo support canceled this ride. You have not been charged.';

  @override
  String get cancelFreeNow => 'Canceling now is free.';

  @override
  String get tripCancelled => 'Canceled';

  @override
  String get cancelledByDriverNotice =>
      'Your driver canceled. We\'re not charging you.';

  @override
  String get cancelledByDriverVehicle =>
      'Your driver canceled because of a problem with the car. We\'re not charging you.';

  @override
  String get cancelledByDriverPersonal =>
      'Your driver canceled for a personal reason. We\'re not charging you.';

  @override
  String get cancelDriverTold =>
      'Your driver will be told the trip is canceled.';
}
