// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get themeSwitchToDark => 'डार्क थीम पर जाएँ';

  @override
  String get themeSwitchToLight => 'लाइट थीम पर जाएँ';

  @override
  String get appearance => 'रूप';

  @override
  String get themeDark => 'डार्क (काला और सुनहरा)';

  @override
  String get themeLight => 'लाइट';

  @override
  String get themeAutomatic => 'ऑटोमैटिक';

  @override
  String get themeAutomaticHint => 'फ़ोन की सेटिंग के अनुसार';

  @override
  String get language => 'भाषा';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTelugu => 'తెలుగు';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get langChooseTitle => 'अपनी भाषा चुनें';

  @override
  String get phoneTitle => 'आपका मोबाइल नंबर';

  @override
  String get phoneHint => 'मोबाइल नंबर';

  @override
  String get sendCode => 'कोड भेजें';

  @override
  String get signInCountry => 'देश';

  @override
  String get countryIndia => 'भारत';

  @override
  String get countryUnitedStates => 'संयुक्त राज्य अमेरिका';

  @override
  String get signInHeading => 'अपना मोबाइल नंबर दर्ज करें';

  @override
  String get signInContinue => 'जारी रखें';

  @override
  String get changeLanguage => 'भाषा बदलें';

  @override
  String get changeCountry => 'देश कोड बदलें';

  @override
  String get useEmail => 'ईमेल से जारी रखें';

  @override
  String get useMobile => 'मोबाइल नंबर से जारी रखें';

  @override
  String get termsLine =>
      'जारी रखकर आप सेवा की शर्तों और गोपनीयता नीति से सहमत होते हैं।';

  @override
  String get smsConsentLine => 'संदेश और डेटा शुल्क लागू हो सकते हैं।';

  @override
  String get paidByCash => 'नकद से भुगतान किया';

  @override
  String get paidFromWallet => 'वॉलेट से भुगतान किया';

  @override
  String get paidByCard => 'कार्ड से भुगतान किया';

  @override
  String get paidByUpi => 'UPI से भुगतान किया';

  @override
  String get paidByNetbanking => 'नेटबैंकिंग से भुगतान किया';

  @override
  String get paidOnline => 'ऑनलाइन भुगतान किया';

  @override
  String get fareByCash => 'नकद से किराया';

  @override
  String get fareFromWallet => 'वॉलेट से किराया';

  @override
  String get fareByCard => 'कार्ड से किराया';

  @override
  String get fareByUpi => 'UPI से किराया';

  @override
  String get fareByNetbanking => 'नेटबैंकिंग से किराया';

  @override
  String get fareOnline => 'ऑनलाइन किराया';

  @override
  String get fareLabel => 'किराया';

  @override
  String get paidBadge => 'भुगतान हो गया';

  @override
  String get higherDemand => 'अभी मांग ज़्यादा है';

  @override
  String get cancelWhyTitle => 'आप रद्द क्यों कर रहे हैं?';

  @override
  String get keepMyRide => 'मेरी राइड रहने दें';

  @override
  String get payByTitle => 'भुगतान का तरीका';

  @override
  String get okButton => 'ठीक है';

  @override
  String get aboutTitle => 'जानकारी';

  @override
  String get policiesHeading => 'नीतियाँ और जानकारी';

  @override
  String get invalidTripId => 'त्रुटि: ट्रिप ID का प्रारूप गलत है।';

  @override
  String get noActiveTripId =>
      'त्रुटि: कोई सक्रिय ट्रिप नहीं मिली। कृपया रिफ्रेश करें।';

  @override
  String get receiptNotReady => 'रसीद अभी तैयार नहीं है।';

  @override
  String get pickImageFailed => 'फ़ोटो चुनने में विफल। कृपया अनुमतियाँ जाँचें।';

  @override
  String get termsLink => 'सेवा की शर्तें';

  @override
  String get privacyLink => 'गोपनीयता नीति';

  @override
  String get signInEmailTitle => 'आपका ईमेल';

  @override
  String get phoneNumberLabel => 'फ़ोन नंबर';

  @override
  String get emailLabel => 'ईमेल';

  @override
  String get signInButton => 'साइन इन';

  @override
  String get mfaCodeHint => '6 अंकों का ऑथेंटिकेटर कोड';

  @override
  String get signInFailed => 'साइन इन नहीं हो सका';

  @override
  String get resetLinkSent =>
      'यदि वह पता किसी खाते का है, तो हमने रीसेट लिंक भेज दिया है।';

  @override
  String get otpRequestFailed =>
      'कोड का अनुरोध विफल रहा। कृपया फिर से प्रयास करें।';

  @override
  String get verifyTitle => 'कोड डालें';

  @override
  String verifySentTo(String phone) {
    return 'हमने $phone पर 6 अंकों का कोड भेजा है';
  }

  @override
  String verifyResendIn(String time) {
    return '$time में दोबारा भेजें';
  }

  @override
  String get verifyResend => 'कोड दोबारा भेजें';

  @override
  String get verifyButton => 'सत्यापित करें';

  @override
  String get changeNumber => 'नंबर बदलें';

  @override
  String homeHeadlineNamed(String name) {
    return '$name, आप कहाँ जा रहे हैं?';
  }

  @override
  String get homeHeadline => 'आप कहाँ जा रहे हैं?';

  @override
  String get youAreHere => 'आप यहाँ हैं';

  @override
  String get pickupHint => 'पिकअप जगह डालें';

  @override
  String get searchDestination => 'मंज़िल खोजें';

  @override
  String get faresFromHere => 'यहाँ से अभी के किराए';

  @override
  String get fareLockLine =>
      'बुक करते ही तय। यह तभी बदलेगा जब आपकी ट्रिप बदलेगी।';

  @override
  String get tapToSeeFares => 'किराए देखने के लिए टैप करें';

  @override
  String get tabRide => 'राइड';

  @override
  String get tabTrips => 'ट्रिप';

  @override
  String get tabAccount => 'खाता';

  @override
  String get wallet => 'वॉलेट';

  @override
  String waysToGo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'वहाँ जाने के $count तरीके',
      one: 'वहाँ जाने का 1 तरीका',
    );
    return '$_temp0';
  }

  @override
  String get tagCheapest => 'सबसे सस्ता';

  @override
  String get tagFastest => 'सबसे तेज़';

  @override
  String bookClass(String name, String fare) {
    return '$name बुक करें · $fare';
  }

  @override
  String get selectRide => 'राइड चुनें';

  @override
  String get change => 'बदलें';

  @override
  String get payCash => 'नकद';

  @override
  String get payWallet => 'वॉलेट';

  @override
  String get payOnline => 'UPI / कार्ड';

  @override
  String get fareTicket => 'आपका किराया टिकट';

  @override
  String get fareLocked =>
      'बुक करते ही तय। यह तभी बदलेगा जब आपकी ट्रिप बदलेगी।';

  @override
  String get pickupLabel => 'पिकअप';

  @override
  String get dropLabel => 'ड्रॉप';

  @override
  String get edit => 'बदलें';

  @override
  String get dragToMove => 'पिकअप बदलने के लिए नक्शा खिसकाएँ';

  @override
  String seeHowWorkedOut(String fare) {
    return 'देखें $fare कैसे बना';
  }

  @override
  String get confirmAndBook => 'पिकअप पक्का करें और बुक करें';

  @override
  String findingClass(String name) {
    return '$name ड्राइवर ढूँढ रहे हैं';
  }

  @override
  String fareLockedAt(String fare) {
    return 'किराया $fare पर तय';
  }

  @override
  String get waitingAccept => 'किसी के स्वीकार करने का इंतज़ार';

  @override
  String get closeAppNote => 'आप ऐप बंद कर सकते हैं; हम आपको सूचित करेंगे।';

  @override
  String get freeToCancel => 'रद्द करना मुफ़्त है';

  @override
  String get cancelRequest => 'अनुरोध रद्द करें';

  @override
  String minutesShort(int n) {
    return '$n मिनट';
  }

  @override
  String driverOnWay(String name) {
    return '$name आ रहे हैं';
  }

  @override
  String driverArrived(String name) {
    return '$name पहुँच गए हैं';
  }

  @override
  String get yourDriver => 'आपके ड्राइवर';

  @override
  String get ridePin => 'राइड PIN';

  @override
  String get ridePinHint => 'कार में ड्राइवर को बताएँ';

  @override
  String get call => 'कॉल';

  @override
  String get message => 'संदेश';

  @override
  String get safety => 'सुरक्षा';

  @override
  String get cancelRide => 'राइड रद्द करें';

  @override
  String arrivingAbout(String time) {
    return 'लगभग $time पहुँचेंगे';
  }

  @override
  String get arrivingSoon => 'जल्द पहुँचेंगे';

  @override
  String minutesLeft(int n) {
    return '$n मिनट बाकी';
  }

  @override
  String onTheWayTo(String place) {
    return '$place की ओर';
  }

  @override
  String get locked => 'तय';

  @override
  String get viewSummary => 'सारांश देखें';

  @override
  String get ticketSaid => 'आपके टिकट में';

  @override
  String get tripCost => 'ट्रिप का खर्च';

  @override
  String get exactlyQuoted => 'ठीक उतना ही जितना बताया था';

  @override
  String get promotion => 'प्रमोशन';

  @override
  String differenceUnexplained(String amount) {
    return 'अंतर $amount: कारण अभी उपलब्ध नहीं';
  }

  @override
  String get howItAddsUp => 'कैसे जुड़ा';

  @override
  String payBy(String amount, String method) {
    return '$method से $amount चुकाएँ';
  }

  @override
  String payingCash(String amount, String name) {
    return 'नकद? $name को $amount दें';
  }

  @override
  String rateDriver(String name) {
    return '$name को रेट करें';
  }

  @override
  String get inDanger => 'ख़तरे में हैं?';

  @override
  String get holdForSos =>
      'SOS के लिए 2 सेकंड दबाए रखें। हमारी टीम को तुरंत पता चलेगा।';

  @override
  String callEmergency(String number) {
    return '$number पर कॉल करें';
  }

  @override
  String get reportSomething => 'कुछ रिपोर्ट करें';

  @override
  String get callSupport => 'SaaradhiGo सपोर्ट को कॉल करें';

  @override
  String noClassFree(String name) {
    return 'आपके पास कोई $name खाली नहीं';
  }

  @override
  String get notCharged => 'आपसे कोई पैसा नहीं लिया गया';

  @override
  String get noDriversNearbyNow => 'अभी पास में कोई ड्राइवर नहीं है';

  @override
  String get keepLooking => 'ढूँढते रहें';

  @override
  String get tryAnotherRide => 'या कोई और राइड आज़माएँ';

  @override
  String get changeRide => 'राइड बदलें';

  @override
  String get paymentFailed => 'भुगतान नहीं हुआ';

  @override
  String get moneyComesBack =>
      'अगर आपके खाते से पैसे कटे हैं, तो वे वापस आएँगे।';

  @override
  String refundWithin(int days) {
    return 'यह $days कामकाजी दिनों में वापस आएगा।';
  }

  @override
  String get stillToPay => 'अभी चुकाना है';

  @override
  String get tryAnotherWay => 'फिर कोशिश करें या दूसरे तरीके से चुकाएँ';

  @override
  String get talkSupportPayment => 'इस भुगतान के बारे में सपोर्ट से बात करें';

  @override
  String get goHome => 'होम पर जाएँ';

  @override
  String get noDriversNearby => 'पास में कोई ड्राइवर नहीं';

  @override
  String seatsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n सीटें',
      one: '1 सीट',
    );
    return '$_temp0';
  }

  @override
  String fareUpdatedTimePassed(String fare) {
    return 'समय बीत जाने से किराया $fare हो गया';
  }

  @override
  String fareUpdatedPickupChanged(String fare) {
    return 'पिकअप बदलने से किराया $fare हो गया';
  }

  @override
  String get fareUpdating => 'किराया अपडेट हो रहा है';

  @override
  String askedDriversNearby(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'पास के $n ड्राइवरों से पूछा',
      one: 'पास के 1 ड्राइवर से पूछा',
    );
    return '$_temp0';
  }

  @override
  String get yourRides => 'आपकी राइड';

  @override
  String get paymentMethods => 'भुगतान के तरीके';

  @override
  String get notifications => 'सूचनाएँ';

  @override
  String get referFriend => 'दोस्त को बुलाएँ';

  @override
  String get profile => 'प्रोफ़ाइल';

  @override
  String get helpSupport => 'मदद और सहायता';

  @override
  String get personalInfo => 'निजी जानकारी';

  @override
  String get privacySecurity => 'गोपनीयता और सुरक्षा';

  @override
  String get logOut => 'लॉग आउट';

  @override
  String get currentLocation => 'मौजूदा जगह';

  @override
  String get useMyLocation => 'मेरी जगह इस्तेमाल करें';

  @override
  String get selectPickupFirst => 'पहले पिकअप चुनें';

  @override
  String get locationServicesOff => 'लोकेशन बंद है। सेटिंग्स में चालू करें।';

  @override
  String get locationDenied => 'लोकेशन की अनुमति नहीं है।';

  @override
  String get phoneNotificationsOff =>
      'इस फ़ोन पर SaaradhiGo की सूचनाएँ बंद हैं, इसलिए राइड अपडेट नहीं बजेंगे।';

  @override
  String get openSettings => 'सेटिंग्स खोलें';

  @override
  String get locationDeniedForever =>
      'लोकेशन की अनुमति हमेशा के लिए बंद है। सेटिंग्स में दें।';

  @override
  String get locationNotFound => 'आपकी जगह नहीं मिली। पिकअप डालें।';

  @override
  String get resumingRide => 'आपकी राइड फिर खोल रहे हैं...';

  @override
  String get activeRideTitle => 'चालू राइड';

  @override
  String get activeRideBody => 'आपकी एक राइड पहले से चालू है। देखें?';

  @override
  String get dismiss => 'बंद करें';

  @override
  String get whereTo => 'कहाँ जाना है?';

  @override
  String get placesAppearHere => 'आपकी जगहें यहाँ दिखेंगी।';

  @override
  String get back => 'वापस';

  @override
  String get findingSaaradhi => 'आपका सारथी ढूँढ रहे हैं';

  @override
  String get noSaaradhiNearby => 'अभी पास में कोई सारथी नहीं';

  @override
  String get cancelSearchTitle => 'खोज रद्द करें?';

  @override
  String get cancelSearchBody => 'राइड अनुरोध रद्द करें?';

  @override
  String get wait => 'रुकें';

  @override
  String get cancelAnyway => 'फिर भी रद्द करें';

  @override
  String get ongoingRideTitle => 'चालू राइड';

  @override
  String get cancelActiveRequestBody => 'आपका राइड अनुरोध चालू है। रद्द करें?';

  @override
  String get cancelOngoingRideBody => 'चालू राइड रद्द करें?';

  @override
  String get continueRide => 'राइड जारी रखें';

  @override
  String get driverPhoneUnavailable => 'ड्राइवर का फ़ोन नहीं है। चैट करें।';

  @override
  String get dialerUnavailable => 'इस फ़ोन पर डायलर नहीं खुला।';

  @override
  String get callFailed => 'कॉल नहीं हो सकी।';

  @override
  String get payWithCashTitle => 'नकद से भुगतान';

  @override
  String get handToDriver => 'ड्राइवर को दें';

  @override
  String get payFromWallet => 'वॉलेट से भुगतान';

  @override
  String get notEnoughBalance => 'बैलेंस कम है';

  @override
  String get payViaUpiCard => 'UPI/कार्ड से भुगतान';

  @override
  String get payCashInstead => 'इसके बजाय नकद दें?';

  @override
  String get thanksForRating => 'रेटिंग के लिए धन्यवाद।';

  @override
  String get insufficientBalance => 'बैलेंस कम है';

  @override
  String get wouldYouLike => 'आप क्या करना चाहेंगे:';

  @override
  String get addMoney => 'पैसे जोड़ें';

  @override
  String get payUpiCard => 'UPI/कार्ड से भुगतान';

  @override
  String get cashReceived => 'नकद मिल गया। धन्यवाद।';

  @override
  String get signInToPay => 'भुगतान के लिए फिर से साइन इन करें।';

  @override
  String get noActiveTrip =>
      'कोई चालू ट्रिप नहीं। रिफ्रेश करके फिर कोशिश करें।';

  @override
  String get searchForHelp => 'मदद खोजें';

  @override
  String get howWasRide => 'आपकी राइड कैसी रही?';

  @override
  String get done => 'हो गया';

  @override
  String get couldNotSaveRating => 'रेटिंग सेव नहीं हुई।';

  @override
  String get messageDriverHint => 'ड्राइवर को संदेश भेजें';

  @override
  String get noRidesYet => 'अभी कोई राइड नहीं';

  @override
  String get ridesShowHere => 'आपकी राइड यहाँ दिखेंगी।';

  @override
  String get setPickupFirst => 'पहले होम पर पिकअप चुनें।';

  @override
  String get rideHereAgain => 'फिर यहाँ जाएँ';

  @override
  String get mapUnavailable => 'नक्शा उपलब्ध नहीं';

  @override
  String get checkConnection => 'कनेक्शन जाँचें';

  @override
  String get retry => 'फिर कोशिश करें';

  @override
  String get faresUnavailable => 'किराया लोड नहीं हुआ';

  @override
  String get checkConnectionRetry => 'कनेक्शन जाँचकर फिर कोशिश करें';

  @override
  String get cancelGoBack => 'रद्द करके वापस जाएँ?';

  @override
  String get passwordHint => 'पासवर्ड';

  @override
  String get forgotPassword => 'पासवर्ड भूल गए?';

  @override
  String get enterEmail => 'अपना ईमेल डालें';

  @override
  String get enterPassword => 'पासवर्ड डालें';

  @override
  String get validPhone => 'सही फ़ोन नंबर डालें';

  @override
  String get otpSent => 'कोड भेजा गया। संदेश देखें।';

  @override
  String get tryAgain => 'फिर कोशिश करें';

  @override
  String get searchingForDriver => 'ड्राइवर ढूँढ रहे हैं';

  @override
  String get confirmPickup => 'पिकअप पक्का करें';

  @override
  String get shareOnlyInCar => 'सिर्फ़ कार में बताएँ';

  @override
  String get youHaveArrived => 'आप पहुँच गए';

  @override
  String get filterAll => 'सभी';

  @override
  String get filterPayments => 'भुगतान';

  @override
  String get tripDetailsCopied => 'ट्रिप की जानकारी कॉपी हुई। पेस्ट करके भेजें';

  @override
  String get holdToSendAlert => 'अलर्ट के लिए दबाए रखें';

  @override
  String get ratingCommentHint => 'कुछ और बताना है? (वैकल्पिक)';

  @override
  String get submitRating => 'रेटिंग भेजें';

  @override
  String get remove => 'हटाएँ';

  @override
  String get promoCodeHint => 'प्रोमो कोड';

  @override
  String get youPay => 'आप देंगे';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get enterEmailFirst => 'पहले ईमेल डालें, फिर दबाएँ';

  @override
  String get update => 'अपडेट करें';

  @override
  String get navHome => 'होम';

  @override
  String get navHistory => 'इतिहास';

  @override
  String get helpRideIssues => 'राइड की समस्याएँ';

  @override
  String get helpPaymentWallet => 'भुगतान और वॉलेट';

  @override
  String get helpAccountApp => 'खाता और ऐप';

  @override
  String get reportProblem => 'समस्या बताएँ';

  @override
  String get supportRepliesInApp => 'सपोर्ट ऐप में जवाब देगा';

  @override
  String get emailSupport => 'ईमेल सपोर्ट';

  @override
  String get searchIssues => 'समस्याएँ खोजें...';

  @override
  String get twoFactor => 'दो-चरण सत्यापन';

  @override
  String get changePassword => 'पासवर्ड बदलें';

  @override
  String get locationPermissions => 'लोकेशन अनुमतियाँ';

  @override
  String get notificationPreferences => 'सूचना सेटिंग';

  @override
  String get manageMyData => 'मेरा डेटा';

  @override
  String get alwaysOnRides => 'हमेशा चालू। राइड और सुरक्षा के लिए ज़रूरी।';

  @override
  String get offUnlessOn => 'आप चालू करें तभी।';

  @override
  String get prefOn => 'चालू';

  @override
  String get prefOff => 'बंद';

  @override
  String get rideUpdatesWhatsapp => 'WhatsApp पर राइड अपडेट';

  @override
  String get offersWhatsapp => 'WhatsApp पर ऑफ़र';

  @override
  String get copiedPasteChat => 'कॉपी हुआ। किसी भी चैट में पेस्ट करें।';

  @override
  String get referralCopied => 'रेफ़रल कोड कॉपी हुआ';

  @override
  String get copy => 'कॉपी';

  @override
  String get share => 'शेयर करें';

  @override
  String get camera => 'कैमरा';

  @override
  String get gallery => 'गैलरी';

  @override
  String get emergencyPhoneHint => 'आपातकालीन फ़ोन नंबर';

  @override
  String get problemType => 'समस्या का प्रकार';

  @override
  String get describeProblem => 'समस्या बताएँ';

  @override
  String get submit => 'भेजें';

  @override
  String get saaradhiWallet => 'SaaradhiGo वॉलेट';

  @override
  String get addPaymentMethod => 'नया भुगतान तरीका जोड़ें';

  @override
  String get searchADestination => 'मंज़िल खोजें';

  @override
  String get accountYourTrips => 'आपकी यात्राएँ';

  @override
  String get accountTripsHint => 'रसीदें लॉक किए गए किराए से मेल खाती हैं';

  @override
  String get accountSavedPlaces => 'सहेजी गई जगहें';

  @override
  String get accountNoSavedPlaces => 'अभी कोई सहेजी गई जगह नहीं';

  @override
  String get accountPayment => 'भुगतान';

  @override
  String get accountTheme => 'थीम';

  @override
  String get accountHelp => 'मदद';

  @override
  String get accountSignOut => 'साइन आउट';

  @override
  String get accountDelete => 'खाता हटाएँ';

  @override
  String get deleteAccountTitle => 'अपना खाता हटाएँ?';

  @override
  String get deleteAccountBody =>
      'आपका खाता और निजी जानकारी हटा दी जाएगी। इसे वापस नहीं किया जा सकता।';

  @override
  String get deleteAccountConfirm => 'हटाएँ';

  @override
  String get deleteAccountFailed => 'आपका खाता नहीं हट सका। फिर से कोशिश करें।';

  @override
  String get menu => 'मेनू';

  @override
  String get chooseARide => 'राइड चुनें';

  @override
  String fareHeldMin(int n) {
    return 'किराया $n मिनट तक तय';
  }

  @override
  String arrivingInMin(int n) {
    return '$n मिनट में पहुँच रहे हैं';
  }

  @override
  String get statusOnTheWay => 'रास्ते में';

  @override
  String get statusArrived => 'पहुँच गए';

  @override
  String get yourRideCode => 'आपका राइड कोड';

  @override
  String get tellDriverInPerson => 'ड्राइवर को खुद बताएँ';

  @override
  String get showCode => 'दिखाएँ';

  @override
  String get hideCode => 'छिपाएँ';

  @override
  String get savedWork => 'ऑफ़िस';

  @override
  String get loadErrWallet => 'हम आपका वॉलेट लोड नहीं कर सके।';

  @override
  String get loadErrTrips => 'हम आपकी ट्रिप लोड नहीं कर सके।';

  @override
  String get loadErrPlaces => 'हम आपकी जगहें लोड नहीं कर सके।';

  @override
  String get authSessionExpired =>
      'आपका सत्र समाप्त हो गया है। कृपया फिर से लॉग इन करें।';

  @override
  String get placeSetHome => 'घर सेट करें';

  @override
  String get placeSetWork => 'ऑफ़िस सेट करें';

  @override
  String get placeAdd => 'जगह जोड़ें';

  @override
  String get placeEdit => 'जगह बदलें';

  @override
  String get placeSaveThis => 'यह जगह सेव करें';

  @override
  String get placeSave => 'सेव करें';

  @override
  String get placeSearchHint => 'पता खोजें';

  @override
  String get placeDragHint => 'पिन को सही जगह रखने के लिए नक्शा खिसकाएँ';

  @override
  String get placeLabel => 'इस रूप में सेव करें';

  @override
  String get placeOther => 'अन्य';

  @override
  String get placeNameHint => 'नाम, जैसे जिम';

  @override
  String get placeNameRequired => 'इस जगह को एक नाम दें';

  @override
  String get placeDeleteTitle => 'यह जगह हटाएँ?';

  @override
  String placeDeleteBody(String name) {
    return '$name आपकी सेव की गई जगहों से हटा दी जाएगी।';
  }

  @override
  String get placeDelete => 'हटाएँ';

  @override
  String get placeSaveFailed => 'हम यह जगह सेव नहीं कर सके। फिर से कोशिश करें।';

  @override
  String get placeDeleteFailed => 'हम यह जगह हटा नहीं सके। फिर से कोशिश करें।';

  @override
  String get placeLimitHome => 'आपका घर पहले से सेव है। उसे बदलें।';

  @override
  String get placeLimitWork => 'आपका ऑफ़िस पहले से सेव है। उसे बदलें।';

  @override
  String placeLimitOther(int count) {
    return 'आप अधिकतम $count अन्य जगहें सेव कर सकते हैं।';
  }

  @override
  String get placeOutsideArea => 'फ़िलहाल हमारे सेवा क्षेत्र से बाहर';

  @override
  String get placeNoResults => 'कोई जगह नहीं मिली';

  @override
  String get trustedContacts => 'भरोसेमंद संपर्क';

  @override
  String trustedContactsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count भरोसेमंद संपर्क',
      one: '1 भरोसेमंद संपर्क',
    );
    return '$_temp0';
  }

  @override
  String get trustedContactsNone => 'अभी कोई भरोसेमंद संपर्क नहीं';

  @override
  String get contactAdd => 'संपर्क जोड़ें';

  @override
  String get contactName => 'नाम';

  @override
  String get contactPick => 'संपर्कों से चुनें';

  @override
  String contactRemoveTitle(String name) {
    return '$name को हटाएँ?';
  }

  @override
  String get contactRemoveBody => 'उन्हें अब आपकी ट्रिप के लिंक नहीं मिलेंगे।';

  @override
  String get contactOptedOut => 'संदेश लेना बंद कर दिया';

  @override
  String get contactsLoadErr => 'हम आपके भरोसेमंद संपर्क लोड नहीं कर सके।';

  @override
  String get contactSaveFailed =>
      'हम यह संपर्क नहीं जोड़ सके। फिर से कोशिश करें।';

  @override
  String get contactRemoveFailed =>
      'हम यह संपर्क नहीं हटा सके। फिर से कोशिश करें।';

  @override
  String get shareTrip => 'ट्रिप शेयर करें';

  @override
  String shareTripText(String url) {
    return 'मेरी SaaradhiGo ट्रिप यहाँ देखें: $url';
  }

  @override
  String get shareLinkAgain => 'लिंक फिर से शेयर करें';

  @override
  String get stopSharing => 'शेयर करना बंद करें';

  @override
  String get sharingStopped => 'शेयर करना बंद हो गया';

  @override
  String get shareFailed => 'हम यह ट्रिप शेयर नहीं कर सके। फिर से कोशिश करें।';

  @override
  String get linkCopied => 'लिंक कॉपी हो गया';

  @override
  String get placeOutsideServiceArea => 'यह जगह हमारे सेवा क्षेत्र से बाहर है';

  @override
  String placeOutsideServiceAreaNamed(String area) {
    return 'यह जगह हमारे सेवा क्षेत्र ($area) से बाहर है';
  }

  @override
  String get chooseAnotherDrop =>
      'किराया देखने के लिए क्षेत्र के अंदर कोई जगह चुनें।';

  @override
  String includesTollsFees(String amount) {
    return '$amount टोल और शुल्क शामिल';
  }

  @override
  String get priceDetails => 'कीमत का विवरण';

  @override
  String get onlinePayUnavailableCash =>
      'इस यात्रा के लिए ऑनलाइन भुगतान उपलब्ध नहीं है। कृपया ड्राइवर को नकद भुगतान करें।';

  @override
  String get onlinePayUnavailable =>
      'इस यात्रा के लिए अभी ऑनलाइन भुगतान उपलब्ध नहीं है। कृपया सहायता से संपर्क करें।';

  @override
  String get onlinePayUnavailableBooking =>
      'यहाँ अभी ऑनलाइन भुगतान उपलब्ध नहीं है। आप नकद भुगतान कर सकते हैं।';

  @override
  String get savedCardMayBeCharged =>
      'पूरी हुई यात्राओं के लिए आपके सेव किए गए कार्ड से भुगतान लिया जा सकता है, तब भी जब यात्रा के अंत में भुगतान नहीं हो पाता।';

  @override
  String get useAnotherCard => 'दूसरा कार्ड इस्तेमाल करें';

  @override
  String get savedCardCantBeUsed =>
      'आपका सेव किया गया कार्ड इस्तेमाल नहीं हो सकता। किसी दूसरे कार्ड से भुगतान करें।';

  @override
  String get notifSearchingTitle => 'ड्राइवर खोजा जा रहा है…';

  @override
  String get notifDriverAssigned => 'ड्राइवर तय हो गया';

  @override
  String get notifDriverArrived => 'ड्राइवर पहुँच गया है';

  @override
  String get notifRideInProgress => 'राइड जारी है';

  @override
  String notifFindingDriverTo(String dest) {
    return '$dest तक ले जाने के लिए नज़दीकी ड्राइवर खोजा जा रहा है';
  }

  @override
  String get notifFindingDriver => 'नज़दीकी ड्राइवर खोजा जा रहा है';

  @override
  String get notifDriverOnWay => 'आपका ड्राइवर आपको लेने आ रहा है';

  @override
  String get notifDriverAtPickup => 'आपका ड्राइवर पिकअप पॉइंट पर है';

  @override
  String notifOnTheWayTo(String dest) {
    return '$dest की ओर जा रहे हैं';
  }

  @override
  String get notifOnTheWay => 'रास्ते में हैं';

  @override
  String get notifTapOpen => 'SaaradhiGo खोलने के लिए टैप करें';

  @override
  String get notifYourRide => 'आपकी राइड';

  @override
  String notifRideToDest(String dest) {
    return '$dest तक';
  }

  @override
  String get setDestinationTitle => 'गंतव्य सेट करें';

  @override
  String get confirmLocation => 'लोकेशन की पुष्टि करें';

  @override
  String get emergencyServices => 'आपातकालीन सेवाएँ';

  @override
  String get vehicleAuto => 'ऑटो';

  @override
  String get vehicleMini => 'मिनी';

  @override
  String get vehicleSedan => 'सेडान';

  @override
  String get vehicleSuv => 'एसयूवी';

  @override
  String get vehicleBike => 'बाइक';

  @override
  String get vehicleRide => 'राइड';

  @override
  String get pfPersonalInfo => 'व्यक्तिगत जानकारी';

  @override
  String get pfSetPhoto => 'प्रोफ़ाइल फ़ोटो सेट करें';

  @override
  String get pfFullName => 'पूरा नाम';

  @override
  String get pfEnterFullName => 'अपना पूरा नाम दर्ज करें';

  @override
  String get pfEmail => 'ईमेल पता';

  @override
  String get pfPhone => 'फ़ोन नंबर';

  @override
  String get pfPhoneHint => 'फ़ोन नंबर';

  @override
  String get pfGender => 'लिंग';

  @override
  String get pfGenderMale => 'पुरुष';

  @override
  String get pfGenderFemale => 'महिला';

  @override
  String get pfGenderOther => 'अन्य';

  @override
  String get pfGenderNoSay => 'बताना नहीं चाहते';

  @override
  String get pfDob => 'जन्म तिथि';

  @override
  String get pfDateHint => 'वर्ष-माह-तारीख';

  @override
  String get pfEmergencyContact => 'आपातकालीन संपर्क';

  @override
  String get pfEmergencyNote =>
      'केवल राइड के दौरान आपात स्थिति में उपयोग किया जाता है।';

  @override
  String get pfResidential => 'निवास का पता';

  @override
  String get pfHouseApt => 'मकान / अपार्टमेंट';

  @override
  String get pfStreet => 'गली का नाम';

  @override
  String get pfCity => 'शहर';

  @override
  String get pfCityHint => 'आपका शहर';

  @override
  String get pfSelectCity => 'अपना शहर चुनें';

  @override
  String get pfSelectGender => 'लिंग चुनें';

  @override
  String get pfSaveChanges => 'बदलाव सहेजें';

  @override
  String get pfRequiredFields => 'पूरा नाम, ईमेल और लिंग ज़रूरी हैं।';

  @override
  String get pfRequiredNameEmail => 'पूरा नाम और ईमेल ज़रूरी हैं।';

  @override
  String get pfUpdated => 'प्रोफ़ाइल सफलतापूर्वक अपडेट हो गई!';

  @override
  String get pfUpdateFailed => 'प्रोफ़ाइल अपडेट नहीं हो सकी।';

  @override
  String get pfChooseImageFrom => 'फ़ोटो कहाँ से चुनें';

  @override
  String get pfCamera => 'कैमरा';

  @override
  String get pfGallery => 'गैलरी';

  @override
  String get pfReferralAdded => 'रेफ़रल कोड जोड़ दिया गया';

  @override
  String get pfCompleteProfile => 'प्रोफ़ाइल पूरी करें';

  @override
  String get pfSafetyFirst => 'सुरक्षा पहले';

  @override
  String get pfViewRide => 'राइड देखें';

  @override
  String get pfWallet => 'वॉलेट';

  @override
  String get pfOngoingRide => 'जारी राइड';

  @override
  String get pfLive => 'लाइव';

  @override
  String get locationError => 'आपकी लोकेशन नहीं मिल सकी।';

  @override
  String get pickupOutsideArea => 'पिकअप लोकेशन हमारे सेवा क्षेत्र से बाहर है';

  @override
  String get paymentStartFailed => 'भुगतान शुरू नहीं हो सका।';

  @override
  String get doneButton => 'हो गया';

  @override
  String get cardNothingToPay =>
      'और कुछ चुकाना नहीं है। आपकी रसीद नीचे और आपके ईमेल में है।';

  @override
  String holdToSendHint(String n) {
    return 'भेजने के लिए $n सेकंड दबाकर रखें';
  }

  @override
  String versionLabel(String v) {
    return 'संस्करण $v';
  }

  @override
  String get ratingChooseStars => '1 से 5 सितारों के बीच चुनें।';

  @override
  String get ratingNotSaved =>
      'सर्वर से संपर्क नहीं हो सका। आपकी रेटिंग सहेजी नहीं गई।';

  @override
  String get cashSwitchRefused =>
      'इस ट्रिप का भुगतान नकद में नहीं हो सकता। कृपया सहायता से संपर्क करें।';

  @override
  String sosSignedOut(String number) {
    return 'आप साइन आउट हैं। कृपया दोबारा साइन इन करें, या सीधे $number पर कॉल करें।';
  }

  @override
  String sosAlertFailedCode(String code, String number) {
    return 'हम अपनी टीम को सूचित नहीं कर सके (त्रुटि $code)। कृपया $number पर कॉल करें।';
  }

  @override
  String sosNoResponse(String number) {
    return 'हमारी टीम से कोई जवाब नहीं मिला। कृपया अभी $number पर कॉल करें।';
  }

  @override
  String sosUnreachable(String number) {
    return 'हम अपनी टीम तक नहीं पहुँच सके। कृपया अभी $number पर कॉल करें।';
  }

  @override
  String sosCouldNotAlert(String number) {
    return 'हम अपनी टीम को सूचित नहीं कर सके। कृपया $number पर कॉल करें।';
  }

  @override
  String sosCallNow(String number) {
    return 'अभी $number पर कॉल करें';
  }

  @override
  String get msgCashNotAvailable =>
      'इस राइड के लिए नकद उपलब्ध नहीं है। कृपया कोई दूसरा भुगतान तरीका चुनें।';

  @override
  String get msgCashNotAvailableBooking =>
      'इस राइड के लिए अभी नकद उपलब्ध नहीं है। मदद चाहिए तो कृपया सहायता से संपर्क करें।';

  @override
  String get msgUnpaidFallback =>
      'दोबारा बुक करने के लिए अपनी पिछली ट्रिप का भुगतान करें।';

  @override
  String get msgPaymentUnavailable =>
      'भुगतान शुरू नहीं हो सका। कृपया फिर कोशिश करें।';

  @override
  String get msgNotCharged => 'चार्ज नहीं किया गया';

  @override
  String get msgPaymentConfirming => 'भुगतान मिल गया, पुष्टि हो रही है...';

  @override
  String get msgPaymentStillConfirming =>
      'आपका भुगतान मिल गया है और अभी पुष्टि हो रही है। हम जल्द सूचित करेंगे; दोबारा भुगतान करने की ज़रूरत नहीं है।';

  @override
  String get msgUnpaidPaid => 'भुगतान हो गया। अब आप बुक कर सकते हैं।';

  @override
  String get msgUnpaidFailed => 'हम भुगतान नहीं ले सके। कृपया फिर कोशिश करें।';

  @override
  String get msgNoDriver =>
      'किसी ड्राइवर ने आपका अनुरोध स्वीकार नहीं किया। कृपया फिर कोशिश करें।';

  @override
  String get msgSearchUnreachable =>
      'हम SaaradhiGo तक नहीं पहुँच सके। अपना कनेक्शन जाँचें और फिर कोशिश करें।';

  @override
  String get msgBookingFailed =>
      'हम आपकी राइड बुक नहीं कर सके। कृपया फिर कोशिश करें।';

  @override
  String get msgPaidThanks => 'भुगतान हो गया। धन्यवाद।';

  @override
  String get msgPaidChooseAgain =>
      'भुगतान हो गया। बुक करने के लिए अपनी राइड फिर से चुनें।';

  @override
  String msgPaidMoreToPay(String left) {
    return 'भुगतान हो गया। $left और चुकाना बाकी है।';
  }

  @override
  String get msgCashNotAvailableTrip =>
      'इस ट्रिप के लिए नकद उपलब्ध नहीं है। कृपया सहायता से संपर्क करें।';

  @override
  String get msgCardUnavailable =>
      'कार्ड भुगतान अभी उपलब्ध नहीं है। कृपया फिर कोशिश करें।';

  @override
  String waitingTerms(String free, String rate) {
    return 'प्रतीक्षा: पहले $free मिनट मुफ़्त हैं, फिर $rate/मिनट। प्रतीक्षा शुल्क आपके ड्राइवर को जाता है।';
  }

  @override
  String get useUpiCard => 'UPI/कार्ड का उपयोग करें';

  @override
  String get walletTopUp => 'वॉलेट टॉप-अप';

  @override
  String get ridePayment => 'राइड भुगतान';

  @override
  String distanceKm(String n) {
    return '$n किमी';
  }

  @override
  String distanceMi(String n) {
    return '$n मील';
  }

  @override
  String durationHoursMin(String h, String m) {
    return '$h घं $m मिनट';
  }

  @override
  String get payUpiName => 'UPI';

  @override
  String get payCardName => 'कार्ड';

  @override
  String get msgRideCancelledByDriver => 'ड्राइवर ने राइड रद्द कर दी।';

  @override
  String get msgRideCancelled => 'राइड रद्द कर दी गई।';

  @override
  String get msgNotChargedTrip => 'इस ट्रिप के लिए आपसे शुल्क नहीं लिया गया।';

  @override
  String msgPayCashToDriver(String amount) {
    return '$amount अपने ड्राइवर को नकद दें। नकद मिलने पर वे पुष्टि करेंगे।';
  }

  @override
  String get msgWalletCreditsNote =>
      'रिफ़ंड, प्रोमो और ग्राहक सहायता क्रेडिट से मिला। अगली राइड के भुगतान पर लागू करें।';

  @override
  String get msgWalletToppedUpContinue =>
      'आपका वॉलेट टॉप-अप हो गया है। राइड का भुगतान पूरा करने के लिए आगे बढ़ें।';

  @override
  String get msgWalletUpdated =>
      'आपका वॉलेट बैलेंस सफलतापूर्वक अपडेट हो गया है।';

  @override
  String get msgUpdateApp => 'जारी रखने के लिए कृपया ऐप अपडेट करें।';

  @override
  String get msgPaymentVerifyFailed => 'भुगतान सत्यापन विफल रहा।';

  @override
  String get psTitle => 'गोपनीयता और सुरक्षा';

  @override
  String get psAccountSecurity => 'खाता सुरक्षा';

  @override
  String get psTwoFactorSub =>
      'अपने खाते में सुरक्षा की एक अतिरिक्त परत जोड़ें।';

  @override
  String get psPasswordSub =>
      'अपना खाता सुरक्षित रखने के लिए पासवर्ड नियमित रूप से बदलें।';

  @override
  String get psDataPrivacy => 'डेटा गोपनीयता';

  @override
  String get psLocationSub =>
      'तय करें कि SaaradhiGo आपकी लोकेशन कब देख सकता है।';

  @override
  String get psNotificationsSub =>
      'ऑफ़र और अपडेट कैसे पाना चाहते हैं, यह चुनें।';

  @override
  String get psDataSub => 'अपने खाते का डेटा सुरक्षित रूप से डाउनलोड या हटाएँ।';

  @override
  String get rpThanks => 'धन्यवाद — हमें मिल गया';

  @override
  String rpReference(String id) {
    return 'आपका संदर्भ #$id है। सहायता टीम ऐप में जवाब देगी।';
  }

  @override
  String get rpReplyInApp => 'सहायता टीम ऐप में जवाब देगी।';

  @override
  String get rpWhatWentWrong => 'क्या गलत हुआ?';

  @override
  String get rpHelper => 'हो सके तो बताएँ कि क्या हुआ और कब।';

  @override
  String get rpDescribe => 'कृपया समस्या बताएँ।';

  @override
  String get rpTooShort => 'एक-दो वाक्य हों तो सहायता टीम कार्रवाई कर पाती है।';

  @override
  String rpAttachedTrip(String id) {
    return 'यह ट्रिप #$id से जोड़ा जाएगा।';
  }

  @override
  String get npSaveFailed =>
      'हम वह बदलाव सहेज नहीं सके। आपकी सेटिंग नहीं बदली है।';

  @override
  String get npChannelInApp => 'ऐप में';

  @override
  String get npChannelPush => 'पुश नोटिफ़िकेशन';

  @override
  String get npChannelSms => 'SMS';

  @override
  String get npChannelEmail => 'ईमेल';

  @override
  String get npRideUpdates => 'राइड और खाते के अपडेट';

  @override
  String get npOffers => 'ऑफ़र और समाचार';

  @override
  String get npOffersNote =>
      'चुनें कि ऑफ़र के बारे में कहाँ सुनना चाहते हैं। इसे कभी भी बदल सकते हैं।';

  @override
  String get npTitle => 'नोटिफ़िकेशन प्राथमिकताएँ';

  @override
  String get npLoadFailed =>
      'हम आपकी नोटिफ़िकेशन प्राथमिकताएँ लोड नहीं कर सके।';

  @override
  String get rfTitle => 'रेफ़र करें और कमाएँ';

  @override
  String get rfLoadFailed => 'हम आपके रेफ़रल विवरण लोड नहीं कर सके।';

  @override
  String get rfYourCode => 'आपका रेफ़रल कोड';

  @override
  String get rfNoOffer =>
      'अभी कोई रेफ़रल ऑफ़र नहीं चल रहा है। आपका कोड वही रहेगा और ऑफ़र शुरू होने पर काम करेगा।';

  @override
  String get rfYourInvites => 'आपके आमंत्रण';

  @override
  String get rfInvited => 'आमंत्रित';

  @override
  String get rfCompletedRides => 'पूरी हुई राइड';

  @override
  String get rfPendingReview => 'समीक्षा बाकी';

  @override
  String rfRewardsEarned(String amount) {
    return 'अर्जित रिवॉर्ड: $amount';
  }

  @override
  String get rfNoRewards => 'अभी तक कोई रिवॉर्ड नहीं मिला';

  @override
  String rfPendingAmount(String amount) {
    return 'समीक्षा बाकी: $amount';
  }

  @override
  String get rfNobodyYet =>
      'अभी तक किसी ने आपका कोड इस्तेमाल नहीं किया। शुरू करने के लिए इसे शेयर करें।';

  @override
  String rfShareText(String code) {
    return 'SaaradhiGo पर मेरे साथ जुड़ें। साइन अप करते समय मेरा रेफ़रल कोड $code इस्तेमाल करें।';
  }

  @override
  String rfOfferBoth(String rides, String mine, String theirs) {
    return 'जब आपका आमंत्रित दोस्त $rides, तो आपको $mine और उन्हें $theirs मिलता है।';
  }

  @override
  String rfOfferMine(String rides, String mine) {
    return 'जब आपका आमंत्रित दोस्त $rides, तो आपको $mine मिलता है।';
  }

  @override
  String rfOfferTheirs(String rides, String theirs) {
    return 'जब आपका आमंत्रित दोस्त $rides, तो उन्हें $theirs मिलता है।';
  }

  @override
  String get rfOfferNone =>
      'अपने कोड से दोस्तों को SaaradhiGo पर आमंत्रित करें।';

  @override
  String rfCompletesRides(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n राइड पूरी करता है',
      one: '1 राइड पूरी करता है',
    );
    return '$_temp0';
  }

  @override
  String get rfFirstRides => 'अपनी पहली राइड लेता है';

  @override
  String get rfJoinedPending =>
      'आप रेफ़रल कोड से जुड़े। आपका रिवॉर्ड समीक्षा में है।';

  @override
  String rfJoinedProgress(String done, String total, int n) {
    return 'आप रेफ़रल कोड से जुड़े: $total में से $done राइड पूरी हुईं।';
  }

  @override
  String get rfJoined => 'आप रेफ़रल कोड से जुड़े।';

  @override
  String rfRowRewardEarned(String amount) {
    return 'रिवॉर्ड मिला: $amount';
  }

  @override
  String get rfRowCompleted => 'पूरा हुआ';

  @override
  String get rfRowOnItsWay => 'रिवॉर्ड आ रहा है';

  @override
  String rfRowProgress(String done, String total, int n) {
    return '$total में से $done राइड';
  }

  @override
  String get rfRowJoined => 'जुड़े';

  @override
  String get rfRefuseSelf =>
      'यह आपका अपना कोड है। किसी दोस्त से उनका कोड माँगें।';

  @override
  String get rfRefuseAlready =>
      'इस खाते पर पहले ही रेफ़रल कोड इस्तेमाल हो चुका है।';

  @override
  String get rfRefuseNotFound =>
      'हमें वह रेफ़रल कोड नहीं मिला। कृपया जाँचकर फिर कोशिश करें।';

  @override
  String get rfRefuseDevice =>
      'इस फ़ोन पर पहले ही रेफ़रल कोड इस्तेमाल हो चुका है।';

  @override
  String get rfRefuseNoCampaign => 'अभी कोई रेफ़रल ऑफ़र नहीं चल रहा है।';

  @override
  String get rfRefuseTooLate =>
      'रेफ़रल कोड केवल पहली राइड से पहले जोड़ा जा सकता है।';

  @override
  String get rfRefuseNotEligible =>
      'इस खाते के लिए रेफ़रल कोड उपलब्ध नहीं हैं।';

  @override
  String get rfRefuseDefault =>
      'हम वह रेफ़रल कोड नहीं जोड़ सके। आप ऐप इस्तेमाल कर सकते हैं और बाद में रेफ़र करें और कमाएँ से जोड़ सकते हैं।';

  @override
  String get promoNotFound => 'वह कोड मान्य नहीं है।';

  @override
  String get promoNotYetValid => 'वह कोड अभी सक्रिय नहीं है।';

  @override
  String get promoExpired => 'उस कोड की समय-सीमा खत्म हो गई है।';

  @override
  String get promoWrongZone => 'यह कोड इस पिकअप क्षेत्र के लिए उपलब्ध नहीं है।';

  @override
  String get promoMinFare =>
      'यह राइड उस कोड के न्यूनतम किराये को पूरा नहीं करती।';

  @override
  String get promoUserLimit => 'आप वह कोड पहले ही इस्तेमाल कर चुके हैं।';

  @override
  String get promoLimitReached => 'उस कोड का पूरा उपयोग हो चुका है।';

  @override
  String get promoBudgetExhausted => 'वह ऑफ़र खत्म हो गया है।';

  @override
  String get promoNewRidersOnly =>
      'वह कोड केवल पहली बार राइड लेने वालों के लिए है।';

  @override
  String get promoInvalid => 'वह कोड लागू नहीं हो सका।';

  @override
  String promoCheckFare(String message) {
    return '$message कृपया किराया जाँचें और फिर से बुक करें।';
  }

  @override
  String get errNoConnection =>
      'SaaradhiGo तक नहीं पहुँच सके। अपना कनेक्शन जाँचें।';

  @override
  String get errCodeNotAccepted => 'वह कोड स्वीकार नहीं हुआ।';

  @override
  String get errInvalidLogin => 'ईमेल या पासवर्ड गलत है।';

  @override
  String get errOtpRequest => 'OTP मँगाना विफल रहा। कृपया अपना नंबर जाँचें।';

  @override
  String get errOtpInvalid => 'OTP गलत है। कृपया फिर कोशिश करें।';

  @override
  String get errProfileFetch => 'प्रोफ़ाइल लाना विफल रहा।';

  @override
  String get errSessionClear => 'सेशन साफ़ करना विफल रहा।';

  @override
  String get errNotifNoServer =>
      'सर्वर तक नहीं पहुँच सके। अपना कनेक्शन जाँचें।';

  @override
  String errNotifLoadStatus(String status) {
    return 'नोटिफ़िकेशन लोड नहीं हो सके (त्रुटि $status)।';
  }

  @override
  String get errNotifLoad => 'नोटिफ़िकेशन लोड नहीं हो सके।';

  @override
  String get msgDispatchFailed =>
      'हम ड्राइवर की खोज शुरू नहीं कर सके। कृपया फिर कोशिश करें।';

  @override
  String get cancelReasonChangedPlans => 'मेरी योजना बदल गई';

  @override
  String get cancelReasonMistake => 'गलती से बुक हो गई';

  @override
  String get cancelReasonTooLong => 'इंतज़ार बहुत लंबा है';

  @override
  String get cancelReasonOther => 'कुछ और';

  @override
  String get cancelReasonNoShow => 'ड्राइवर नहीं आया';

  @override
  String get cancelReasonWrongLocation => 'पिकअप पॉइंट गलत है';

  @override
  String get cancelReasonUnsafe => 'मुझे असुरक्षित लग रहा है';

  @override
  String get payOnlineNote =>
      'यात्रा के अंत में तय किराया ऑनलाइन चुकाना होगा। विफल होने पर फिर कोशिश करें या नकद दें।';

  @override
  String get ltPastRideWaiting => 'पिछली राइड भुगतान के इंतज़ार में है';

  @override
  String get ltOtpResent => 'नया OTP भेजा गया। अपने संदेश देखें।';

  @override
  String get ltOtpIncomplete => 'कृपया पूरा 6 अंकों का OTP दर्ज करें';

  @override
  String get ltOtpVerified => 'OTP सफलतापूर्वक सत्यापित हुआ';

  @override
  String get ltRideCancelledTitle => 'राइड रद्द हुई';

  @override
  String get ltReturningHome => 'होम पर लौट रहे हैं...';

  @override
  String get ltComingSoonTitle => 'हम जल्द ही आपके क्षेत्र में आ रहे हैं!';

  @override
  String ltComingSoonBody(String areas) {
    return 'हमारी सेवाएँ अभी केवल $areas में उपलब्ध हैं।\nहम जल्द ही आपके क्षेत्र में भी आएँगे!';
  }

  @override
  String get ltUpdateRequired => 'अपडेट ज़रूरी है';

  @override
  String get ltLaunchThanks => 'धन्यवाद। लॉन्च होने पर हम आपको बताएँगे।';

  @override
  String get ltBookNow => 'अभी बुक करें';

  @override
  String get ltAddMoney => 'पैसे जोड़ें';

  @override
  String get ltCurrentBalance => 'मौजूदा बैलेंस';

  @override
  String get ltTopUpAmount => 'टॉप-अप राशि';

  @override
  String get ltProceedToPay => 'भुगतान के लिए आगे बढ़ें';

  @override
  String ltMinAmount(String amount) {
    return 'न्यूनतम राशि $amount है';
  }

  @override
  String ltMaxAmount(String amount) {
    return 'अधिकतम राशि $amount है';
  }

  @override
  String get ltNotifications => 'नोटिफ़िकेशन';

  @override
  String get ltMarkAllRead => 'सभी को पढ़ा हुआ चिह्नित करें';

  @override
  String get ltNotifLoadFail => 'नोटिफ़िकेशन लोड नहीं हो सके';

  @override
  String get ltNoNotifications => 'अभी कोई नोटिफ़िकेशन नहीं';

  @override
  String ltTransactionId(String id) {
    return 'लेनदेन ID: $id';
  }

  @override
  String ltNewBalance(String amount) {
    return 'नया बैलेंस: $amount';
  }

  @override
  String get ltGoHome => 'होम जाएँ';

  @override
  String get ltRetry => 'फिर कोशिश करें';

  @override
  String get ltPaymentSuccessful => 'भुगतान सफल रहा';

  @override
  String get ltCancelRideQ => 'राइड रद्द करें?';

  @override
  String get ltCancelRideBtn => 'राइड रद्द करें';

  @override
  String ltWalletShort(String balance, String fare) {
    return 'आपका वॉलेट बैलेंस ($balance) किराये ($fare) से कम है।';
  }

  @override
  String get ltViewReceipt => 'रसीद देखें';

  @override
  String get ltCancelTripQ => 'ट्रिप रद्द करें?';

  @override
  String get ltKeepGoing => 'जारी रखें';

  @override
  String get ltTripChat => 'ट्रिप चैट';

  @override
  String get ltShowMore => 'और दिखाएँ';

  @override
  String ltPendingNotSpendable(String amount) {
    return 'समीक्षा बाकी: $amount (अभी खर्च नहीं कर सकते)';
  }

  @override
  String get ltNoTransactions => 'अभी कोई लेनदेन नहीं';

  @override
  String get ltHelpSupport => 'सहायता और सपोर्ट';

  @override
  String get ltPaymentMethods => 'भुगतान के तरीके';

  @override
  String get ltSavedMethods => 'सहेजे गए तरीके';

  @override
  String ltBalance(String amount) {
    return 'बैलेंस: $amount';
  }

  @override
  String get ltBalancePrefix => 'बैलेंस: ';

  @override
  String ltSoonAvailable(String label) {
    return '$label जल्द उपलब्ध होगा।';
  }

  @override
  String get ltSaveContinue => 'सहेजें और आगे बढ़ें';

  @override
  String get ltInitiatingPayment => 'सुरक्षित भुगतान शुरू हो रहा है...';

  @override
  String get ltCancelThisTrip => 'यह ट्रिप रद्द करें?';

  @override
  String get ltKeepTrip => 'ट्रिप रखें';

  @override
  String get ltCancelTrip => 'ट्रिप रद्द करें';

  @override
  String ltStarsTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n सितारे',
      one: '1 सितारा',
    );
    return '$_temp0';
  }

  @override
  String ltChargedToCard(String amount) {
    return 'आपके कार्ड से लिया गया: $amount';
  }

  @override
  String get ltFareDetails => 'किराये का विवरण';

  @override
  String ltPromoApplied(String code) {
    return '$code लागू हो गया';
  }

  @override
  String ltPromoDiscount(String amount) {
    return 'छूट −$amount';
  }

  @override
  String ltYouPay(String amount) {
    return 'आप चुकाएँगे $amount';
  }

  @override
  String get ltApply => 'लागू करें';

  @override
  String get ltNotNow => 'अभी नहीं';

  @override
  String get ltEndedBySupport => 'राइड SaaradhiGo सहायता द्वारा समाप्त की गई';

  @override
  String ltDistanceDriven(String distance) {
    return 'तय की गई दूरी: $distance';
  }

  @override
  String get ltCoveredPromo => 'आपके प्रोमो से कवर';

  @override
  String get ltContinue => 'जारी रखें';

  @override
  String get languageSpanish => 'Español';

  @override
  String get skipForNow => 'अभी छोड़ें';

  @override
  String get signUpPrompt => 'SaaradhiGo पर नए हैं?';

  @override
  String get createAccountLink => 'खाता बनाएं';

  @override
  String get createAccountHeading => 'अपना खाता बनाएं';

  @override
  String get haveAccountPrompt => 'पहले से खाता है?';

  @override
  String get signInLink => 'साइन इन करें';

  @override
  String get signInToBook =>
      'यह राइड बुक करने के लिए साइन इन करें या खाता बनाएं। आपकी यात्रा वैसी ही रहेगी।';

  @override
  String get signInToContinue => 'जारी रखने के लिए साइन इन करें या खाता बनाएं।';

  @override
  String get guestMenuSignIn => 'साइन इन करें या खाता बनाएं';

  @override
  String get noAccountYet =>
      'इस नंबर का अभी कोई खाता नहीं है। चलिए एक बनाते हैं।';

  @override
  String get signUpNameTitle => 'आपका विवरण';

  @override
  String get signUpFirstName => 'पहला नाम';

  @override
  String get signUpLastName => 'उपनाम';

  @override
  String get signUpEmail => 'ईमेल';

  @override
  String get signUpEmailWhy =>
      'रसीदें यहीं भेजी जाती हैं और खाता वापस पाने के लिए इसी का उपयोग होता है।';

  @override
  String get signUpPasswordOptional =>
      'ईमेल से भी साइन इन करने के लिए पासवर्ड बनाएँ (वैकल्पिक)';

  @override
  String get signUpFirstNameRequired => 'अपना पहला नाम डालें।';

  @override
  String get signUpLastNameRequired => 'अपना उपनाम डालें।';

  @override
  String get signUpEmailRequired => 'अपना ईमेल पता डालें।';

  @override
  String get signUpEmailInvalid => 'सही ईमेल पता डालें।';

  @override
  String get signUpPasswordShort =>
      'कम से कम 10 अक्षर रखें, या पासवर्ड खाली छोड़ दें।';

  @override
  String get signUpFinishDetails => 'जारी रखने के लिए अपना विवरण पूरा करें।';

  @override
  String get signUpVerifySent =>
      'हमने आपका ईमेल सत्यापित करने का लिंक भेजा है। अपना इनबॉक्स देखें।';

  @override
  String get signUpPasswordHint => 'पासवर्ड (10+ अक्षर)';

  @override
  String get signUpCreate => 'खाता बनाएं';

  @override
  String get signUpEmailInUse =>
      'उस ईमेल का पहले से खाता है। दूसरा ईमेल डालें।';

  @override
  String get signUpFailed => 'आपका खाता नहीं बन सका। फिर से कोशिश करें।';

  @override
  String get signUpVerifyAgain =>
      'आपके नंबर की पुष्टि की समय-सीमा खत्म हो गई। नंबर फिर से डालें।';

  @override
  String get roleMismatchDriver => 'यह नंबर ड्राइवर खाते के लिए रजिस्टर है।';

  @override
  String get passwordSetSignIn =>
      'आपका पासवर्ड सेट हो गया है। अपने ईमेल और नए पासवर्ड से साइन इन करें।';

  @override
  String get chatClosedNote => 'चैट बंद हो गई है। यह संदेश नहीं भेजा गया।';

  @override
  String get chatNotSentNote =>
      'भेजा नहीं गया। फिर से कोशिश करने के लिए टैप करें।';

  @override
  String get chatSending => 'भेजा जा रहा है...';

  @override
  String get errSomethingWrong => 'कुछ गलत हो गया। कृपया फिर से कोशिश करें।';

  @override
  String get pmNoSavedCards =>
      'अभी कोई कार्ड सहेजा नहीं गया है। बुक करते समय आप कार्ड जोड़ते हैं।';

  @override
  String get cardSetupNotCharged =>
      'अभी आपसे शुल्क नहीं लिया जाएगा। आपकी राइड खत्म होने पर स्वीकार किया गया किराया इस कार्ड से लिया जाएगा।';

  @override
  String get cardSetupButton => 'कार्ड सहेजें';

  @override
  String get pmAddCard => 'कार्ड जोड़ें';

  @override
  String get pmSetDefault => 'डिफ़ॉल्ट बनाएं';

  @override
  String get pmDefaultTag => 'डिफ़ॉल्ट';

  @override
  String pmCardName(String brand, String last4) {
    return '$brand ·· $last4';
  }

  @override
  String pmCardExpiry(String month, String year) {
    return 'समाप्ति $month/$year';
  }

  @override
  String get pmRemoveTitle => 'यह कार्ड हटाएं?';

  @override
  String pmRemoveBody(String card) {
    return '$card आपके खाते से हटा दिया जाएगा।';
  }

  @override
  String get pmCardAdded => 'कार्ड जोड़ा गया';

  @override
  String get pmCardRemoved => 'कार्ड हटाया गया';

  @override
  String get pmUpdateHint =>
      'कार्ड अपडेट करने के लिए नया कार्ड जोड़ें, फिर पुराना हटाएं।';

  @override
  String get paymentCanceled => 'भुगतान रद्द किया गया।';

  @override
  String get opsCancelledNotice =>
      'SaaradhiGo सपोर्ट ने यह राइड रद्द कर दी। आपसे शुल्क नहीं लिया गया।';

  @override
  String get notifToday => 'आज';

  @override
  String get notifYesterday => 'कल';

  @override
  String get notifEmptyHint =>
      'यात्रा अपडेट, रसीदें और सुरक्षा अलर्ट यहाँ दिखेंगे।';

  @override
  String get signOutConfirmTitle => 'साइन आउट करें?';

  @override
  String get signOutConfirmBody =>
      'जारी रखने के लिए आपको फिर से साइन इन करना होगा।';

  @override
  String get cancelFreeNow => 'अभी रद्द करना मुफ़्त है।';

  @override
  String cancelFeeApplies(String amount) {
    return '$amount का रद्दीकरण शुल्क लगेगा।';
  }

  @override
  String get receiptTitle => 'रसीद';

  @override
  String get receiptDownload => 'डाउनलोड करें';

  @override
  String get receiptSaved => 'रसीद सेव हो गई।';

  @override
  String get receiptSaveFailed => 'रसीद सेव नहीं हो सकी।';

  @override
  String get tripCancelled => 'रद्द';

  @override
  String tripCancellationFee(String amount) {
    return 'रद्दीकरण शुल्क $amount';
  }

  @override
  String get whosRiding => 'कौन यात्रा करेगा?';

  @override
  String get ridingMe => 'मैं';

  @override
  String get ridingSomeoneElse => 'कोई और';

  @override
  String get passengerNameLabel => 'उनका नाम';

  @override
  String get passengerPhoneLabel => 'उनका मोबाइल नंबर';

  @override
  String get passengerNameRequired => 'उनका नाम लिखें।';

  @override
  String get passengerPhoneInvalid => '10 अंकों का मोबाइल नंबर लिखें।';

  @override
  String ridingName(String name) {
    return 'यात्री: $name';
  }

  @override
  String get chatNewMessage => 'आपके ड्राइवर का नया संदेश';

  @override
  String get chatOpenAction => 'खोलें';

  @override
  String get tripChatHistory => 'चैट';

  @override
  String get chatReadOnlyNote =>
      'यह ट्रिप खत्म हो चुकी है। आप चैट पढ़ सकते हैं।';

  @override
  String get tripDetailsTitle => 'ट्रिप का विवरण';

  @override
  String waitingFreeLeft(String time) {
    return 'मुफ़्त इंतज़ार: $time बाकी';
  }

  @override
  String waitingChargeStarted(String rate) {
    return 'इंतज़ार शुल्क शुरू हो गया है: $rate/मिनट';
  }

  @override
  String get waitingLine => 'इंतज़ार';

  @override
  String get cancelledByDriverNotice =>
      'आपके ड्राइवर ने राइड रद्द कर दी। आपसे कोई शुल्क नहीं लिया जा रहा।';

  @override
  String get cancelledByDriverVehicle =>
      'गाड़ी में समस्या के कारण आपके ड्राइवर ने राइड रद्द कर दी। आपसे कोई शुल्क नहीं लिया जा रहा।';

  @override
  String get cancelledByDriverPersonal =>
      'आपके ड्राइवर ने निजी कारण से राइड रद्द कर दी। आपसे कोई शुल्क नहीं लिया जा रहा।';

  @override
  String get cancelledNoShowNotice =>
      'ड्राइवर ने आपको \"नहीं पहुँचे\" दर्ज किया। आपसे कोई शुल्क नहीं लिया जा रहा।';

  @override
  String cancelledNoShowFee(String fee) {
    return 'ड्राइवर ने आपको \"नहीं पहुँचे\" दर्ज किया। $fee शुल्क लागू है।';
  }

  @override
  String earlierCancelFee(String amount) {
    return 'साथ में पिछली यात्रा का $amount रद्दीकरण शुल्क';
  }

  @override
  String howWasRideWith(String name) {
    return '$name के साथ आपकी राइड कैसी रही?';
  }

  @override
  String tipPrompt(String name) {
    return '$name को टिप दें? 100% आपके ड्राइवर को मिलती है।';
  }

  @override
  String tipThanks(String name, int percent) {
    return 'धन्यवाद! आपकी $percent% टिप $name को मिलेगी।';
  }

  @override
  String get mapClose => 'बंद करें';

  @override
  String get errEmailUnverified =>
      'साइन इन करने से पहले अपना ईमेल कन्फ़र्म करें। रजिस्टर करते समय हमने आपको लिंक भेजा था।';

  @override
  String get psDataSubDelete => 'अपना खाता और निजी जानकारी हटाएँ।';

  @override
  String get accountDeleted => 'आपका खाता हटा दिया गया है';

  @override
  String get cancelDriverTold =>
      'आपके ड्राइवर को बताया जाएगा कि ट्रिप रद्द हो गई है।';

  @override
  String onBehalfPermit(String name) {
    return '$name की ओर से लिया गया। SaaradhiGo इसका भुगतान करता है।';
  }

  @override
  String get onBehalfToll =>
      'टोल संचालक की ओर से लिया गया। आपका ड्राइवर इसे टोल प्लाज़ा पर चुकाता है।';

  @override
  String get onBehalfVenue =>
      'स्थल की ओर से लिया गया। आपका ड्राइवर इसे गेट पर चुकाता है।';

  @override
  String get onBehalfAirport =>
      'एयरपोर्ट की ओर से लिया गया। आपका ड्राइवर इसे गेट पर चुकाता है।';

  @override
  String get payNetbanking => 'नेटबैंकिंग';

  @override
  String get invTaxableValue => 'कर योग्य मूल्य';

  @override
  String invIncluded(String label) {
    return '$label (शामिल)';
  }

  @override
  String get invRideTotal => 'राइड का कुल';

  @override
  String get invTip => 'टिप';

  @override
  String get invTotalCharged => 'कुल शुल्क लिया गया';

  @override
  String get invNetCharged => 'शुद्ध शुल्क';

  @override
  String get receiptCarriedFee => 'पिछली ट्रिप का रद्दीकरण शुल्क';

  @override
  String get passengerOwnNumber => 'यह आपका अपना नंबर है। \"मैं\" चुनें।';

  @override
  String passengerRemove(String name) {
    return '$name को हटाएँ';
  }
}
