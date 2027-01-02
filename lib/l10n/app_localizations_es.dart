// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get themeSwitchToDark => 'Cambiar al tema oscuro';

  @override
  String get themeSwitchToLight => 'Cambiar al tema claro';

  @override
  String get appearance => 'Apariencia';

  @override
  String get themeDark => 'Oscuro (negro y dorado)';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeAutomatic => 'Automático';

  @override
  String get themeAutomaticHint => 'Sigue a tu teléfono';

  @override
  String get language => 'Idioma';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTelugu => 'తెలుగు';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get langChooseTitle => 'Elige tu idioma';

  @override
  String get phoneTitle => 'Tu número de móvil';

  @override
  String get phoneHint => 'Número de móvil';

  @override
  String get sendCode => 'Enviar código';

  @override
  String get signInCountry => 'País';

  @override
  String get countryIndia => 'India';

  @override
  String get countryUnitedStates => 'Estados Unidos';

  @override
  String get signInHeading => 'Ingresa tu número de móvil';

  @override
  String get signInContinue => 'Continuar';

  @override
  String get changeLanguage => 'Cambiar idioma';

  @override
  String get changeCountry => 'Cambiar código de país';

  @override
  String get useEmail => 'Usar correo en su lugar';

  @override
  String get useMobile => 'Usar número de móvil en su lugar';

  @override
  String get termsLine =>
      'Al continuar, aceptas los Términos de servicio y la Política de privacidad.';

  @override
  String get smsConsentLine => 'Pueden aplicarse tarifas de mensajes y datos.';

  @override
  String get paidByCash => 'PAGADO EN EFECTIVO';

  @override
  String get paidFromWallet => 'PAGADO CON BILLETERA';

  @override
  String get paidByCard => 'PAGADO CON TARJETA';

  @override
  String get paidByUpi => 'PAGADO CON UPI';

  @override
  String get paidByNetbanking => 'PAGADO CON BANCA EN LÍNEA';

  @override
  String get paidOnline => 'PAGADO EN LÍNEA';

  @override
  String get fareByCash => 'TARIFA EN EFECTIVO';

  @override
  String get fareFromWallet => 'TARIFA CON BILLETERA';

  @override
  String get fareByCard => 'TARIFA CON TARJETA';

  @override
  String get fareByUpi => 'TARIFA CON UPI';

  @override
  String get fareByNetbanking => 'TARIFA CON BANCA EN LÍNEA';

  @override
  String get fareOnline => 'TARIFA EN LÍNEA';

  @override
  String get fareLabel => 'TARIFA';

  @override
  String get paidBadge => 'Pagado';

  @override
  String get higherDemand => 'Alta demanda en este momento';

  @override
  String get cancelWhyTitle => '¿Por qué cancelas?';

  @override
  String get keepMyRide => 'Mantener mi viaje';

  @override
  String get payByTitle => 'Pagar con';

  @override
  String get okButton => 'OK';

  @override
  String get aboutTitle => 'Nosotros';

  @override
  String get policiesHeading => 'POLÍTICAS E INFORMACIÓN';

  @override
  String get invalidTripId => 'Error: formato de ID de viaje no válido.';

  @override
  String get noActiveTripId =>
      'Error: no se encontró un ID de viaje activo. Actualiza.';

  @override
  String get receiptNotReady => 'El recibo aún no está listo.';

  @override
  String get pickImageFailed =>
      'No se pudo elegir la imagen. Revisa los permisos.';

  @override
  String get termsLink => 'Términos de servicio';

  @override
  String get privacyLink => 'Política de privacidad';

  @override
  String get signInEmailTitle => 'Tu correo';

  @override
  String get phoneNumberLabel => 'NÚMERO DE TELÉFONO';

  @override
  String get emailLabel => 'CORREO';

  @override
  String get signInButton => 'Iniciar sesión';

  @override
  String get mfaCodeHint => 'Código de 6 dígitos del autenticador';

  @override
  String get signInFailed => 'No se pudo iniciar sesión';

  @override
  String get resetLinkSent =>
      'Si esa dirección pertenece a una cuenta, enviamos un enlace para restablecer.';

  @override
  String get otpRequestFailed =>
      'No se pudo solicitar el código. Inténtalo de nuevo.';

  @override
  String get verifyTitle => 'Ingresa el código';

  @override
  String verifySentTo(String phone) {
    return 'Enviamos un código de 6 dígitos a $phone';
  }

  @override
  String verifyResendIn(String time) {
    return 'Reenviar código en $time';
  }

  @override
  String get verifyResend => 'Reenviar código';

  @override
  String get verifyButton => 'Verificar';

  @override
  String get changeNumber => 'Cambiar número';

  @override
  String homeHeadlineNamed(String name) {
    return '¿A dónde vas, $name?';
  }

  @override
  String get homeHeadline => '¿A dónde vas?';

  @override
  String get youAreHere => 'Estás aquí';

  @override
  String get pickupHint => 'Ingresa el punto de recogida';

  @override
  String get searchDestination => 'Buscar destino';

  @override
  String get faresFromHere => 'Tarifas desde aquí, ahora mismo';

  @override
  String get fareLockLine =>
      'Se fija al reservar. Solo cambia si cambia tu viaje.';

  @override
  String get tapToSeeFares => 'Toca para ver tarifas';

  @override
  String get tabRide => 'Viaje';

  @override
  String get tabTrips => 'Viajes';

  @override
  String get tabAccount => 'Cuenta';

  @override
  String get wallet => 'Billetera';

  @override
  String waysToGo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count formas de llegar',
      one: '1 forma de llegar',
    );
    return '$_temp0';
  }

  @override
  String get tagCheapest => 'Más barato';

  @override
  String get tagFastest => 'Más rápido';

  @override
  String bookClass(String name, String fare) {
    return 'Reservar $name · $fare';
  }

  @override
  String get selectRide => 'Elige un viaje';

  @override
  String get change => 'Cambiar';

  @override
  String get payCash => 'Efectivo';

  @override
  String get payWallet => 'Billetera';

  @override
  String get payOnline => 'UPI / tarjeta';

  @override
  String get fareTicket => 'Tu boleto de tarifa';

  @override
  String get fareLocked =>
      'Se fija al reservar. Solo cambia si cambia tu viaje.';

  @override
  String get pickupLabel => 'Recogida';

  @override
  String get dropLabel => 'Destino';

  @override
  String get edit => 'Editar';

  @override
  String get dragToMove => 'Arrastra el mapa para mover tu recogida';

  @override
  String seeHowWorkedOut(String fare) {
    return 'Ver cómo se calcula $fare';
  }

  @override
  String get confirmAndBook => 'Confirmar recogida y reservar';

  @override
  String findingClass(String name) {
    return 'Buscando un conductor de $name';
  }

  @override
  String fareLockedAt(String fare) {
    return 'Tarifa fijada en $fare';
  }

  @override
  String get waitingAccept => 'Esperando que uno acepte';

  @override
  String get closeAppNote => 'Puedes cerrar la app; te avisaremos.';

  @override
  String get freeToCancel => 'Cancelación gratis';

  @override
  String get cancelRequest => 'Cancelar solicitud';

  @override
  String minutesShort(int n) {
    return '$n min';
  }

  @override
  String driverOnWay(String name) {
    return '$name va en camino';
  }

  @override
  String driverArrived(String name) {
    return '$name ha llegado';
  }

  @override
  String get yourDriver => 'Tu conductor';

  @override
  String get ridePin => 'PIN del viaje';

  @override
  String get ridePinHint => 'Díselo a tu conductor en el auto';

  @override
  String get call => 'Llamar';

  @override
  String get message => 'Mensaje';

  @override
  String get safety => 'Seguridad';

  @override
  String get cancelRide => 'Cancelar viaje';

  @override
  String arrivingAbout(String time) {
    return 'Llega aprox. a las $time';
  }

  @override
  String get arrivingSoon => 'Llega pronto';

  @override
  String minutesLeft(int n) {
    return 'Faltan $n min';
  }

  @override
  String onTheWayTo(String place) {
    return 'En camino a $place';
  }

  @override
  String get locked => 'Fija';

  @override
  String get viewSummary => 'Ver resumen';

  @override
  String get ticketSaid => 'Tu boleto decía';

  @override
  String get tripCost => 'Costo del viaje';

  @override
  String get exactlyQuoted => 'Exactamente lo cotizado';

  @override
  String get promotion => 'Promoción';

  @override
  String differenceUnexplained(String amount) {
    return 'Diferencia $amount: el motivo aún no está disponible';
  }

  @override
  String get howItAddsUp => 'Cómo se suma';

  @override
  String payBy(String amount, String method) {
    return 'Pagar $amount con $method';
  }

  @override
  String payingCash(String amount, String name) {
    return '¿Pagas en efectivo? Dale $amount a $name';
  }

  @override
  String rateDriver(String name) {
    return 'Califica a $name';
  }

  @override
  String get inDanger => '¿En peligro?';

  @override
  String get holdForSos =>
      'Mantén 2 segundos para SOS. Avisamos a nuestro equipo de inmediato.';

  @override
  String callEmergency(String number) {
    return 'Llamar al $number';
  }

  @override
  String get reportSomething => 'Reportar algo';

  @override
  String get callSupport => 'Llamar a soporte de SaaradhiGo';

  @override
  String noClassFree(String name) {
    return 'No hay $name libres cerca';
  }

  @override
  String get notCharged => 'No se te ha cobrado';

  @override
  String get noDriversNearbyNow => 'No hay conductores cerca ahora';

  @override
  String get keepLooking => 'Seguir buscando';

  @override
  String get tryAnotherRide => 'O prueba otro viaje';

  @override
  String get changeRide => 'Cambiar viaje';

  @override
  String get paymentFailed => 'El pago no se completó';

  @override
  String get moneyComesBack => 'Si salió dinero de tu cuenta, se te devolverá.';

  @override
  String refundWithin(int days) {
    return 'Se devuelve en $days días hábiles.';
  }

  @override
  String get stillToPay => 'Falta por pagar';

  @override
  String get tryAnotherWay => 'Inténtalo de nuevo o paga de otra forma';

  @override
  String get talkSupportPayment => 'Habla con soporte sobre este pago';

  @override
  String get goHome => 'Ir al inicio';

  @override
  String get noDriversNearby => 'No hay conductores cerca';

  @override
  String seatsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n asientos',
      one: '1 asiento',
    );
    return '$_temp0';
  }

  @override
  String fareUpdatedTimePassed(String fare) {
    return 'Tarifa actualizada a $fare porque pasó el tiempo';
  }

  @override
  String fareUpdatedPickupChanged(String fare) {
    return 'Tarifa actualizada a $fare porque cambió la recogida';
  }

  @override
  String get fareUpdating => 'Actualizando tu tarifa';

  @override
  String askedDriversNearby(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Se consultó a $n conductores cercanos',
      one: 'Se consultó a 1 conductor cercano',
    );
    return '$_temp0';
  }

  @override
  String get yourRides => 'Tus viajes';

  @override
  String get paymentMethods => 'Métodos de pago';

  @override
  String get notifications => 'Notificaciones';

  @override
  String get referFriend => 'Invita a un amigo';

  @override
  String get profile => 'Perfil';

  @override
  String get helpSupport => 'Ayuda y soporte';

  @override
  String get personalInfo => 'Información personal';

  @override
  String get privacySecurity => 'Privacidad y seguridad';

  @override
  String get logOut => 'Cerrar sesión';

  @override
  String get currentLocation => 'Ubicación actual';

  @override
  String get useMyLocation => 'Usar mi ubicación';

  @override
  String get selectPickupFirst => 'Primero elige el lugar de recogida';

  @override
  String get locationServicesOff =>
      'Los servicios de ubicación están desactivados. Actívalos en ajustes.';

  @override
  String get locationDenied => 'Se negaron los permisos de ubicación.';

  @override
  String get phoneNotificationsOff =>
      'Las notificaciones de SaaradhiGo están desactivadas en este teléfono, así que los avisos del viaje no sonarán.';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get locationDeniedForever =>
      'La ubicación está desactivada para SaaradhiGo. Actívala en Ajustes.';

  @override
  String get locationNotFound =>
      'No pudimos encontrar tu ubicación. Ingresa tu punto de recogida.';

  @override
  String get resumingRide => 'Retomando tu viaje activo...';

  @override
  String get activeRideTitle => 'Viaje activo';

  @override
  String get activeRideBody =>
      'Ya tienes una solicitud o un viaje activo. ¿Quieres verlo?';

  @override
  String get dismiss => 'Descartar';

  @override
  String get whereTo => '¿A dónde vas?';

  @override
  String get placesAppearHere =>
      'Los lugares a los que viajes aparecerán aquí.';

  @override
  String get back => 'Atrás';

  @override
  String get findingSaaradhi => 'Buscando a tu Saaradhi';

  @override
  String get noSaaradhiNearby => 'No hay Saaradhi cerca ahora';

  @override
  String get cancelSearchTitle => '¿Cancelar la búsqueda?';

  @override
  String get cancelSearchBody =>
      '¿Seguro que quieres cancelar tu solicitud de viaje?';

  @override
  String get wait => 'Esperar';

  @override
  String get cancelAnyway => 'Cancelar de todos modos';

  @override
  String get ongoingRideTitle => 'Viaje en curso';

  @override
  String get cancelActiveRequestBody =>
      'Tienes una solicitud de viaje activa. ¿Seguro que quieres cancelar?';

  @override
  String get cancelOngoingRideBody =>
      '¿Seguro que quieres cancelar tu viaje en curso?';

  @override
  String get continueRide => 'Continuar viaje';

  @override
  String get driverPhoneUnavailable =>
      'El teléfono del conductor no está disponible. Usa el chat de la app.';

  @override
  String get dialerUnavailable =>
      'No se pudo abrir el marcador en este dispositivo.';

  @override
  String get callFailed => 'No se pudo iniciar la llamada.';

  @override
  String get payWithCashTitle => 'Pagar en efectivo';

  @override
  String get handToDriver => 'Entrégalo a tu conductor';

  @override
  String get payFromWallet => 'Pagar con la billetera';

  @override
  String get notEnoughBalance => 'Saldo insuficiente';

  @override
  String get payViaUpiCard => 'Pagar con UPI/tarjeta';

  @override
  String get payCashInstead => '¿Pagar en efectivo?';

  @override
  String get thanksForRating => 'Gracias por valorar tu viaje.';

  @override
  String get insufficientBalance => 'Saldo insuficiente';

  @override
  String get wouldYouLike => '¿Qué prefieres?';

  @override
  String get addMoney => 'Agregar dinero';

  @override
  String get payUpiCard => 'Pagar con UPI/tarjeta';

  @override
  String get cashReceived => 'Pago en efectivo recibido. Gracias.';

  @override
  String get signInToPay => 'Inicia sesión de nuevo para pagar este viaje.';

  @override
  String get noActiveTrip =>
      'No se encontró un viaje activo. Actualiza e inténtalo de nuevo.';

  @override
  String get searchForHelp => 'Buscar ayuda';

  @override
  String get howWasRide => '¿Cómo fue tu viaje?';

  @override
  String get done => 'Listo';

  @override
  String get couldNotSaveRating => 'No se pudo guardar tu calificación.';

  @override
  String get messageDriverHint => 'Escribe a tu conductor';

  @override
  String get noRidesYet => 'Aún no hay viajes';

  @override
  String get ridesShowHere => 'Los viajes que hagas aparecerán aquí.';

  @override
  String get setPickupFirst =>
      'Primero elige tu recogida en la pantalla de inicio.';

  @override
  String get rideHereAgain => 'Viajar aquí de nuevo';

  @override
  String get mapUnavailable => 'Mapa no disponible';

  @override
  String get checkConnection => 'Revisa tu conexión';

  @override
  String get retry => 'Reintentar';

  @override
  String get faresUnavailable => 'No se pudieron cargar las tarifas estimadas';

  @override
  String get checkConnectionRetry => 'Revisa tu conexión e inténtalo de nuevo';

  @override
  String get cancelGoBack => '¿Seguro que quieres cancelar y volver?';

  @override
  String get passwordHint => 'Contraseña';

  @override
  String get forgotPassword => '¿Olvidaste tu contraseña?';

  @override
  String get enterEmail => 'Ingresa tu correo';

  @override
  String get enterPassword => 'Ingresa tu contraseña';

  @override
  String get validPhone => 'Ingresa un número de teléfono válido';

  @override
  String get otpSent => 'Código enviado. Revisa tus mensajes.';

  @override
  String get tryAgain => 'Reintentar';

  @override
  String get searchingForDriver => 'Buscando un conductor';

  @override
  String get confirmPickup => 'Confirmar recogida';

  @override
  String get shareOnlyInCar => 'Compártelo solo en el auto';

  @override
  String get youHaveArrived => 'Has llegado';

  @override
  String get filterAll => 'Todos';

  @override
  String get filterPayments => 'Pagos';

  @override
  String get tripDetailsCopied =>
      'Detalles del viaje copiados: pégalos para compartir';

  @override
  String get holdToSendAlert => 'Mantén para enviar alerta';

  @override
  String get ratingCommentHint => '¿Algo que quieras decirnos? (opcional)';

  @override
  String get submitRating => 'Enviar calificación';

  @override
  String get remove => 'Quitar';

  @override
  String get promoCodeHint => 'Código promocional';

  @override
  String get youPay => 'Pagas';

  @override
  String get cancel => 'Cancelar';

  @override
  String get enterEmailFirst => 'Primero ingresa tu correo y toca de nuevo';

  @override
  String get update => 'Actualizar';

  @override
  String get navHome => 'Inicio';

  @override
  String get navHistory => 'Historial';

  @override
  String get helpRideIssues => 'Problemas con el viaje';

  @override
  String get helpPaymentWallet => 'Pagos y billetera';

  @override
  String get helpAccountApp => 'Cuenta y app';

  @override
  String get reportProblem => 'Informar de un problema';

  @override
  String get supportRepliesInApp => 'Soporte responde en la app';

  @override
  String get emailSupport => 'Escribir a soporte';

  @override
  String get searchIssues => 'Buscar problemas...';

  @override
  String get twoFactor => 'Autenticación de dos factores';

  @override
  String get changePassword => 'Cambiar contraseña';

  @override
  String get locationPermissions => 'Permisos de ubicación';

  @override
  String get notificationPreferences => 'Preferencias de notificaciones';

  @override
  String get manageMyData => 'Administrar mis datos';

  @override
  String get alwaysOnRides =>
      'Siempre activo. Necesario para tus viajes y tu seguridad.';

  @override
  String get offUnlessOn => 'Desactivado a menos que lo actives.';

  @override
  String get prefOn => 'Activado';

  @override
  String get prefOff => 'Desactivado';

  @override
  String get rideUpdatesWhatsapp => 'Novedades del viaje por WhatsApp';

  @override
  String get offersWhatsapp => 'Ofertas por WhatsApp';

  @override
  String get copiedPasteChat => 'Copiado. Pégalo en cualquier chat.';

  @override
  String get referralCopied => 'Código de invitación copiado';

  @override
  String get copy => 'Copiar';

  @override
  String get share => 'Compartir';

  @override
  String get camera => 'Cámara';

  @override
  String get gallery => 'Galería';

  @override
  String get emergencyPhoneHint => 'Teléfono de emergencia';

  @override
  String get problemType => 'Tipo de problema';

  @override
  String get describeProblem => 'Describe el problema';

  @override
  String get submit => 'Enviar';

  @override
  String get saaradhiWallet => 'Billetera SaaradhiGo';

  @override
  String get addPaymentMethod => 'Agregar método de pago';

  @override
  String get searchADestination => 'Buscar un destino';

  @override
  String get accountYourTrips => 'Tus viajes';

  @override
  String get accountTripsHint => 'Los recibos coinciden con la tarifa fijada';

  @override
  String get accountSavedPlaces => 'Lugares guardados';

  @override
  String get accountNoSavedPlaces => 'Aún no hay lugares guardados';

  @override
  String get accountPayment => 'Pago';

  @override
  String get accountTheme => 'Tema';

  @override
  String get accountHelp => 'Ayuda';

  @override
  String get accountSignOut => 'Cerrar sesión';

  @override
  String get accountDelete => 'Eliminar cuenta';

  @override
  String get deleteAccountTitle => '¿Eliminar tu cuenta?';

  @override
  String get deleteAccountBody =>
      'Se borrarán tu cuenta y tus datos personales. No se puede deshacer.';

  @override
  String get deleteAccountConfirm => 'Eliminar';

  @override
  String get deleteAccountFailed =>
      'No se pudo eliminar tu cuenta. Inténtalo de nuevo.';

  @override
  String get menu => 'Menú';

  @override
  String get chooseARide => 'Elige un viaje';

  @override
  String fareHeldMin(int n) {
    return 'Tarifa fija por $n min';
  }

  @override
  String arrivingInMin(int n) {
    return 'Llega en $n min';
  }

  @override
  String get statusOnTheWay => 'En camino';

  @override
  String get statusArrived => 'Llegó';

  @override
  String get yourRideCode => 'Tu código de viaje';

  @override
  String get tellDriverInPerson => 'Díselo al conductor en persona';

  @override
  String get showCode => 'Mostrar';

  @override
  String get hideCode => 'Ocultar';

  @override
  String get savedWork => 'Trabajo';

  @override
  String get loadErrWallet => 'No pudimos cargar tu billetera.';

  @override
  String get loadErrTrips => 'No pudimos cargar tus viajes.';

  @override
  String get loadErrPlaces => 'No pudimos cargar tus lugares.';

  @override
  String get authSessionExpired => 'Tu sesión expiró. Inicia sesión de nuevo.';

  @override
  String get placeSetHome => 'Fijar casa';

  @override
  String get placeSetWork => 'Fijar trabajo';

  @override
  String get placeAdd => 'Añadir un lugar';

  @override
  String get placeEdit => 'Editar lugar';

  @override
  String get placeSaveThis => 'Guardar este lugar';

  @override
  String get placeSave => 'Guardar';

  @override
  String get placeSearchHint => 'Busca una dirección';

  @override
  String get placeDragHint => 'Mueve el mapa para poner el pin en el lugar';

  @override
  String get placeLabel => 'Guardar como';

  @override
  String get placeOther => 'Otro';

  @override
  String get placeNameHint => 'Nombre, p. ej. Gimnasio';

  @override
  String get placeNameRequired => 'Ponle un nombre a este lugar';

  @override
  String get placeDeleteTitle => '¿Eliminar este lugar?';

  @override
  String placeDeleteBody(String name) {
    return '$name se quitará de tus lugares guardados.';
  }

  @override
  String get placeDelete => 'Eliminar';

  @override
  String get placeSaveFailed =>
      'No pudimos guardar este lugar. Inténtalo de nuevo.';

  @override
  String get placeDeleteFailed =>
      'No pudimos eliminar este lugar. Inténtalo de nuevo.';

  @override
  String get placeLimitHome => 'Ya tienes Casa. Edítala.';

  @override
  String get placeLimitWork => 'Ya tienes Trabajo. Edítalo.';

  @override
  String placeLimitOther(int count) {
    return 'Puedes guardar hasta $count lugares más.';
  }

  @override
  String get placeOutsideArea => 'Fuera de nuestra zona de servicio por ahora';

  @override
  String get placeNoResults => 'No se encontraron lugares';

  @override
  String get trustedContacts => 'Contactos de confianza';

  @override
  String trustedContactsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contactos de confianza',
      one: '1 contacto de confianza',
    );
    return '$_temp0';
  }

  @override
  String get trustedContactsNone => 'Aún no hay contactos de confianza';

  @override
  String get contactAdd => 'Agregar un contacto';

  @override
  String get contactName => 'Nombre';

  @override
  String get contactPick => 'Elegir de contactos';

  @override
  String contactRemoveTitle(String name) {
    return '¿Quitar a $name?';
  }

  @override
  String get contactRemoveBody => 'Ya no recibirá enlaces de tus viajes.';

  @override
  String get contactOptedOut => 'Dejó de recibir mensajes';

  @override
  String get contactsLoadErr => 'No pudimos cargar tus contactos de confianza.';

  @override
  String get contactSaveFailed =>
      'No pudimos agregar este contacto. Inténtalo de nuevo.';

  @override
  String get contactRemoveFailed =>
      'No pudimos quitar este contacto. Inténtalo de nuevo.';

  @override
  String get shareTrip => 'Compartir viaje';

  @override
  String shareTripText(String url) {
    return 'Sigue mi viaje en SaaradhiGo: $url';
  }

  @override
  String get shareLinkAgain => 'Compartir el enlace de nuevo';

  @override
  String get stopSharing => 'Dejar de compartir';

  @override
  String get sharingStopped => 'Se dejó de compartir';

  @override
  String get shareFailed =>
      'No pudimos compartir este viaje. Inténtalo de nuevo.';

  @override
  String get linkCopied => 'Enlace copiado';

  @override
  String get placeOutsideServiceArea =>
      'Este lugar está fuera de nuestra zona de servicio';

  @override
  String placeOutsideServiceAreaNamed(String area) {
    return 'Este lugar está fuera de nuestra zona de servicio ($area)';
  }

  @override
  String get chooseAnotherDrop =>
      'Elige un lugar dentro de la zona para ver tarifas.';

  @override
  String includesTollsFees(String amount) {
    return 'Incluye $amount en peajes y tarifas';
  }

  @override
  String get priceDetails => 'Detalles del precio';

  @override
  String get onlinePayUnavailableCash =>
      'El pago en línea no está disponible para este viaje. Paga en efectivo al conductor.';

  @override
  String get onlinePayUnavailable =>
      'El pago en línea no está disponible para este viaje ahora. Contacta a soporte.';

  @override
  String get onlinePayUnavailableBooking =>
      'El pago en línea aún no está disponible aquí. Puedes pagar en efectivo.';

  @override
  String get savedCardMayBeCharged =>
      'Tu tarjeta guardada puede cobrarse por viajes completados, incluso si falla un pago al terminar el viaje.';

  @override
  String get useAnotherCard => 'Usar otra tarjeta';

  @override
  String get savedCardCantBeUsed =>
      'No se puede usar tu tarjeta guardada. Paga con otra tarjeta.';

  @override
  String get notifSearchingTitle => 'Buscando un conductor…';

  @override
  String get notifDriverAssigned => 'Conductor asignado';

  @override
  String get notifDriverArrived => 'El conductor llegó';

  @override
  String get notifRideInProgress => 'Viaje en curso';

  @override
  String notifFindingDriverTo(String dest) {
    return 'Buscando al conductor más cercano para llevarte a $dest';
  }

  @override
  String get notifFindingDriver => 'Buscando al conductor más cercano';

  @override
  String get notifDriverOnWay => 'Tu conductor va en camino a recogerte';

  @override
  String get notifDriverAtPickup => 'Tu conductor está en el punto de recogida';

  @override
  String notifOnTheWayTo(String dest) {
    return 'En camino a $dest';
  }

  @override
  String get notifOnTheWay => 'En camino';

  @override
  String get notifTapOpen => 'Toca para abrir SaaradhiGo';

  @override
  String get notifYourRide => 'Tu viaje';

  @override
  String notifRideToDest(String dest) {
    return 'Hacia $dest';
  }

  @override
  String get setDestinationTitle => 'Definir destino';

  @override
  String get confirmLocation => 'Confirmar ubicación';

  @override
  String get emergencyServices => 'Servicios de emergencia';

  @override
  String get vehicleAuto => 'Auto';

  @override
  String get vehicleMini => 'Mini';

  @override
  String get vehicleSedan => 'Sedán';

  @override
  String get vehicleSuv => 'SUV';

  @override
  String get vehicleBike => 'Moto';

  @override
  String get vehicleRide => 'Viaje';

  @override
  String get pfPersonalInfo => 'Información personal';

  @override
  String get pfSetPhoto => 'Definir foto de perfil';

  @override
  String get pfFullName => 'Nombre completo';

  @override
  String get pfEnterFullName => 'Ingresa tu nombre completo';

  @override
  String get pfEmail => 'Correo electrónico';

  @override
  String get pfPhone => 'Número de teléfono';

  @override
  String get pfPhoneHint => 'Número de teléfono';

  @override
  String get pfGender => 'Género';

  @override
  String get pfGenderMale => 'Hombre';

  @override
  String get pfGenderFemale => 'Mujer';

  @override
  String get pfGenderOther => 'Otro';

  @override
  String get pfGenderNoSay => 'Prefiero no decirlo';

  @override
  String get pfDob => 'Fecha de nacimiento';

  @override
  String get pfDateHint => 'AAAA-MM-DD';

  @override
  String get pfEmergencyContact => 'Contacto de emergencia';

  @override
  String get pfEmergencyNote =>
      'Solo se usa en caso de emergencia durante tu viaje.';

  @override
  String get pfResidential => 'Dirección residencial';

  @override
  String get pfHouseApt => 'Casa / Apto.';

  @override
  String get pfStreet => 'Calle';

  @override
  String get pfCity => 'Ciudad';

  @override
  String get pfCityHint => 'Tu ciudad';

  @override
  String get pfSelectCity => 'Elige tu ciudad';

  @override
  String get pfSelectGender => 'Elige tu género';

  @override
  String get pfSaveChanges => 'Guardar cambios';

  @override
  String get pfRequiredFields =>
      'Nombre completo, correo y género son obligatorios.';

  @override
  String get pfRequiredNameEmail =>
      'Se requieren el nombre completo y el correo.';

  @override
  String get pfUpdated => '¡Perfil actualizado!';

  @override
  String get pfUpdateFailed => 'No se pudo actualizar el perfil.';

  @override
  String get pfChooseImageFrom => 'Elegir imagen de';

  @override
  String get pfCamera => 'Cámara';

  @override
  String get pfGallery => 'Galería';

  @override
  String get pfReferralAdded => 'Código de invitación agregado';

  @override
  String get pfCompleteProfile => 'Completar perfil';

  @override
  String get pfSafetyFirst => 'La seguridad primero';

  @override
  String get pfViewRide => 'Ver viaje';

  @override
  String get pfWallet => 'Billetera';

  @override
  String get pfOngoingRide => 'Viaje en curso';

  @override
  String get pfLive => 'En vivo';

  @override
  String get locationError => 'No pudimos obtener tu ubicación.';

  @override
  String get pickupOutsideArea =>
      'La recogida está fuera de nuestra zona de servicio';

  @override
  String get paymentStartFailed => 'No se pudo iniciar el pago.';

  @override
  String get doneButton => 'Listo';

  @override
  String get cardNothingToPay =>
      'No queda nada por pagar. Tu recibo está abajo y en tu correo.';

  @override
  String holdToSendHint(String n) {
    return 'Mantén presionado $n segundos para enviar';
  }

  @override
  String versionLabel(String v) {
    return 'Versión $v';
  }

  @override
  String get ratingChooseStars => 'Elige entre 1 y 5 estrellas.';

  @override
  String get ratingNotSaved =>
      'No se pudo conectar con el servidor. Tu calificación no se guardó.';

  @override
  String get cashSwitchRefused =>
      'Este viaje no se puede pagar en efectivo. Contacta a soporte.';

  @override
  String sosSignedOut(String number) {
    return 'Cerraste sesión. Inicia sesión de nuevo o llama directamente al $number.';
  }

  @override
  String sosAlertFailedCode(String code, String number) {
    return 'No pudimos avisar a nuestro equipo (error $code). Llama al $number.';
  }

  @override
  String sosNoResponse(String number) {
    return 'Nuestro equipo no respondió. Llama al $number ahora.';
  }

  @override
  String sosUnreachable(String number) {
    return 'No pudimos contactar a nuestro equipo. Llama al $number ahora.';
  }

  @override
  String sosCouldNotAlert(String number) {
    return 'No pudimos avisar a nuestro equipo. Llama al $number.';
  }

  @override
  String sosCallNow(String number) {
    return 'Llamar al $number ahora';
  }

  @override
  String get msgCashNotAvailable =>
      'El efectivo no está disponible para este viaje. Elige otro método de pago.';

  @override
  String get msgCashNotAvailableBooking =>
      'El efectivo no está disponible para este viaje ahora. Contacta a soporte si necesitas ayuda.';

  @override
  String get msgUnpaidFallback =>
      'Paga tu último viaje para reservar de nuevo.';

  @override
  String get msgPaymentUnavailable =>
      'No se pudo iniciar el pago. Inténtalo de nuevo.';

  @override
  String get msgNotCharged => 'Sin cobro';

  @override
  String get msgPaymentConfirming => 'Pago recibido, confirmando...';

  @override
  String get msgPaymentStillConfirming =>
      'Recibimos tu pago y aún se está confirmando. Te avisaremos pronto; no necesitas pagar de nuevo.';

  @override
  String get msgUnpaidPaid => 'Pagado. Ya puedes reservar.';

  @override
  String get msgUnpaidFailed =>
      'No pudimos procesar el pago. Inténtalo de nuevo.';

  @override
  String get msgNoDriver =>
      'Ningún conductor aceptó tu solicitud. Inténtalo de nuevo.';

  @override
  String get msgSearchUnreachable =>
      'No pudimos conectar con SaaradhiGo. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get msgBookingFailed =>
      'No pudimos reservar tu viaje. Inténtalo de nuevo.';

  @override
  String get msgPaidThanks => 'Pagado. Gracias.';

  @override
  String get msgPaidChooseAgain =>
      'Pagado. Elige tu viaje de nuevo para reservar.';

  @override
  String msgPaidMoreToPay(String left) {
    return 'Pagado. Faltan $left por pagar.';
  }

  @override
  String get msgCashNotAvailableTrip =>
      'El efectivo no está disponible para este viaje. Contacta a soporte.';

  @override
  String get msgCardUnavailable =>
      'El pago con tarjeta no está disponible ahora. Inténtalo de nuevo.';

  @override
  String waitingTerms(String free, String rate) {
    return 'Espera: los primeros $free min son gratis, luego $rate/min. La espera es para tu conductor.';
  }

  @override
  String get useUpiCard => 'Usar UPI/tarjeta';

  @override
  String get walletTopUp => 'Recarga de billetera';

  @override
  String get ridePayment => 'Pago del viaje';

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
  String get payCardName => 'Tarjeta';

  @override
  String get msgRideCancelledByDriver => 'El conductor canceló el viaje.';

  @override
  String get msgRideCancelled => 'Se canceló el viaje.';

  @override
  String get msgNotChargedTrip => 'No se te cobró por este viaje.';

  @override
  String msgPayCashToDriver(String amount) {
    return 'Paga $amount en efectivo a tu conductor. Lo confirmará al recibirlo.';
  }

  @override
  String get msgWalletCreditsNote =>
      'Se gana con reembolsos, promociones y créditos de soporte. Se aplica al pagar tu próximo viaje.';

  @override
  String get msgWalletToppedUpContinue =>
      'Se recargó tu billetera. Continúa para completar el pago de tu viaje.';

  @override
  String get msgWalletUpdated => 'El saldo de tu billetera se actualizó.';

  @override
  String get msgUpdateApp => 'Actualiza la app para continuar.';

  @override
  String get msgPaymentVerifyFailed => 'Falló la verificación del pago.';

  @override
  String get psTitle => 'Privacidad y seguridad';

  @override
  String get psAccountSecurity => 'Seguridad de la cuenta';

  @override
  String get psTwoFactorSub =>
      'Agrega una capa extra de seguridad a tu cuenta.';

  @override
  String get psPasswordSub =>
      'Actualiza tu contraseña con frecuencia para proteger tu cuenta.';

  @override
  String get psDataPrivacy => 'Privacidad de datos';

  @override
  String get psLocationSub =>
      'Controla cuándo SaaradhiGo puede acceder a tu ubicación.';

  @override
  String get psNotificationsSub =>
      'Elige cómo quieres recibir ofertas y novedades.';

  @override
  String get psDataSub =>
      'Descarga o elimina los datos de tu cuenta de forma segura.';

  @override
  String get rpThanks => 'Gracias, lo recibimos';

  @override
  String rpReference(String id) {
    return 'Tu referencia es #$id. Soporte responderá en la app.';
  }

  @override
  String get rpReplyInApp => 'Soporte responderá en la app.';

  @override
  String get rpWhatWentWrong => '¿Qué salió mal?';

  @override
  String get rpHelper => 'Incluye qué pasó y cuándo, si puedes.';

  @override
  String get rpDescribe => 'Describe el problema.';

  @override
  String get rpTooShort => 'Una o dos frases ayudan a soporte a actuar.';

  @override
  String rpAttachedTrip(String id) {
    return 'Esto se adjuntará al viaje #$id.';
  }

  @override
  String get npSaveFailed =>
      'No pudimos guardar ese cambio. Tu ajuste no cambió.';

  @override
  String get npChannelInApp => 'En la app';

  @override
  String get npChannelPush => 'Notificaciones push';

  @override
  String get npChannelSms => 'SMS';

  @override
  String get npChannelEmail => 'Correo';

  @override
  String get npRideUpdates => 'Novedades del viaje y la cuenta';

  @override
  String get npOffers => 'Ofertas y noticias';

  @override
  String get npOffersNote =>
      'Elige dónde quieres enterarte de las ofertas. Puedes cambiarlo cuando quieras.';

  @override
  String get npTitle => 'Preferencias de notificaciones';

  @override
  String get npLoadFailed =>
      'No pudimos cargar tus preferencias de notificaciones.';

  @override
  String get rfTitle => 'Invita y gana';

  @override
  String get rfLoadFailed => 'No pudimos cargar los detalles de tu invitación.';

  @override
  String get rfYourCode => 'Tu código de invitación';

  @override
  String get rfNoOffer =>
      'No hay una oferta de invitación activa ahora. Tu código seguirá igual y funcionará cuando inicie una.';

  @override
  String get rfYourInvites => 'Tus invitaciones';

  @override
  String get rfInvited => 'Invitados';

  @override
  String get rfCompletedRides => 'Viajes completados';

  @override
  String get rfPendingReview => 'En revisión';

  @override
  String rfRewardsEarned(String amount) {
    return 'Recompensas ganadas: $amount';
  }

  @override
  String get rfNoRewards => 'Aún no ganas recompensas';

  @override
  String rfPendingAmount(String amount) {
    return 'En revisión: $amount';
  }

  @override
  String get rfNobodyYet =>
      'Nadie ha usado tu código aún. Compártelo para empezar.';

  @override
  String rfShareText(String code) {
    return 'Únete a SaaradhiGo. Usa mi código $code al registrarte.';
  }

  @override
  String rfOfferBoth(String rides, String mine, String theirs) {
    return 'Cuando un amigo que invites $rides, tú recibes $mine y él recibe $theirs.';
  }

  @override
  String rfOfferMine(String rides, String mine) {
    return 'Cuando un amigo que invites $rides, tú recibes $mine.';
  }

  @override
  String rfOfferTheirs(String rides, String theirs) {
    return 'Cuando un amigo que invites $rides, él recibe $theirs.';
  }

  @override
  String get rfOfferNone => 'Invita amigos a SaaradhiGo con tu código.';

  @override
  String rfCompletesRides(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'complete $n viajes',
      one: 'complete 1 viaje',
    );
    return '$_temp0';
  }

  @override
  String get rfFirstRides => 'haga sus primeros viajes';

  @override
  String get rfJoinedPending =>
      'Te uniste con un código de invitación. Tu recompensa está en revisión.';

  @override
  String rfJoinedProgress(String done, String total, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'viajes',
      one: 'viaje',
    );
    return 'Te uniste con un código de invitación: $done de $total $_temp0 hechos.';
  }

  @override
  String get rfJoined => 'Te uniste con un código de invitación.';

  @override
  String rfRowRewardEarned(String amount) {
    return 'Recompensa ganada: $amount';
  }

  @override
  String get rfRowCompleted => 'Completado';

  @override
  String get rfRowOnItsWay => 'Recompensa en camino';

  @override
  String rfRowProgress(String done, String total, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'viajes',
      one: 'viaje',
    );
    return '$done de $total $_temp0';
  }

  @override
  String get rfRowJoined => 'Se unió';

  @override
  String get rfRefuseSelf => 'Ese es tu propio código. Pide el de un amigo.';

  @override
  String get rfRefuseAlready =>
      'Ya se usó un código de invitación en esta cuenta.';

  @override
  String get rfRefuseNotFound =>
      'No encontramos ese código de invitación. Revísalo e inténtalo de nuevo.';

  @override
  String get rfRefuseDevice =>
      'Ya se usó un código de invitación en este teléfono.';

  @override
  String get rfRefuseNoCampaign =>
      'No hay una oferta de invitación activa ahora.';

  @override
  String get rfRefuseTooLate =>
      'Solo puedes agregar un código de invitación antes de tu primer viaje.';

  @override
  String get rfRefuseNotEligible =>
      'Los códigos de invitación no están disponibles para esta cuenta.';

  @override
  String get rfRefuseDefault =>
      'No pudimos agregar ese código. Puedes seguir usando la app y agregarlo después en Invita y gana.';

  @override
  String get promoNotFound => 'Ese código no es válido.';

  @override
  String get promoNotYetValid => 'Ese código aún no está activo.';

  @override
  String get promoExpired => 'Ese código venció.';

  @override
  String get promoWrongZone =>
      'Ese código no está disponible para esta zona de recogida.';

  @override
  String get promoMinFare =>
      'Este viaje no alcanza la tarifa mínima de ese código.';

  @override
  String get promoUserLimit => 'Ya usaste ese código.';

  @override
  String get promoLimitReached => 'Ese código ya se agotó.';

  @override
  String get promoBudgetExhausted => 'Esa oferta terminó.';

  @override
  String get promoNewRidersOnly => 'Ese código es solo para pasajeros nuevos.';

  @override
  String get promoInvalid => 'No se pudo aplicar ese código.';

  @override
  String promoCheckFare(String message) {
    return '$message Revisa la tarifa y reserva de nuevo.';
  }

  @override
  String get errNoConnection =>
      'No se pudo conectar con SaaradhiGo. Revisa tu conexión.';

  @override
  String get errCodeNotAccepted => 'Ese código no fue aceptado.';

  @override
  String get errInvalidLogin => 'Correo o contraseña no válidos.';

  @override
  String get errOtpRequest =>
      'No se pudo solicitar el código. Revisa tu número.';

  @override
  String get errOtpInvalid => 'Código no válido. Inténtalo de nuevo.';

  @override
  String get errProfileFetch => 'No se pudo obtener el perfil.';

  @override
  String get errSessionClear => 'No se pudo borrar la sesión.';

  @override
  String get errNotifNoServer =>
      'No se pudo conectar con el servidor. Revisa tu conexión.';

  @override
  String errNotifLoadStatus(String status) {
    return 'No se pudieron cargar las notificaciones (error $status).';
  }

  @override
  String get errNotifLoad => 'No se pudieron cargar las notificaciones.';

  @override
  String get msgDispatchFailed =>
      'No pudimos iniciar la búsqueda de conductor. Inténtalo de nuevo.';

  @override
  String get cancelReasonChangedPlans => 'Cambié de planes';

  @override
  String get cancelReasonMistake => 'Reservé por error';

  @override
  String get cancelReasonTooLong => 'La espera es demasiado larga';

  @override
  String get cancelReasonOther => 'Otra cosa';

  @override
  String get cancelReasonNoShow => 'El conductor no llegó';

  @override
  String get cancelReasonWrongLocation => 'El punto de recogida es incorrecto';

  @override
  String get cancelReasonUnsafe => 'No me siento seguro';

  @override
  String get payOnlineNote =>
      'Pagas la tarifa fijada en línea al final del viaje. Si falla, puedes reintentar o pagar en efectivo.';

  @override
  String get ltPastRideWaiting => 'Un viaje anterior espera pago';

  @override
  String get ltOtpResent => 'Nuevo código enviado. Revisa tus mensajes.';

  @override
  String get ltOtpIncomplete => 'Ingresa el código completo de 6 dígitos';

  @override
  String get ltOtpVerified => 'Código verificado';

  @override
  String get ltRideCancelledTitle => 'Viaje cancelado';

  @override
  String get ltReturningHome => 'Volviendo al inicio...';

  @override
  String get ltComingSoonTitle => '¡Pronto llegamos a tu zona!';

  @override
  String ltComingSoonBody(String areas) {
    return 'Por ahora nuestros servicios solo están disponibles en $areas.\n¡Pronto llegaremos a tu ubicación!';
  }

  @override
  String get ltUpdateRequired => 'Actualización requerida';

  @override
  String get ltLaunchThanks => 'Gracias. Te avisaremos cuando lancemos.';

  @override
  String get ltBookNow => 'Reservar ahora';

  @override
  String get ltAddMoney => 'Agregar dinero';

  @override
  String get ltCurrentBalance => 'Saldo actual';

  @override
  String get ltTopUpAmount => 'Monto a recargar';

  @override
  String get ltProceedToPay => 'Continuar al pago';

  @override
  String ltMinAmount(String amount) {
    return 'El monto mínimo es $amount';
  }

  @override
  String ltMaxAmount(String amount) {
    return 'El monto máximo es $amount';
  }

  @override
  String get ltNotifications => 'Notificaciones';

  @override
  String get ltMarkAllRead => 'Marcar todo como leído';

  @override
  String get ltNotifLoadFail => 'No se pudieron cargar las notificaciones';

  @override
  String get ltNoNotifications => 'Aún no hay notificaciones';

  @override
  String ltTransactionId(String id) {
    return 'ID de transacción: $id';
  }

  @override
  String ltNewBalance(String amount) {
    return 'Nuevo saldo: $amount';
  }

  @override
  String get ltGoHome => 'Ir al inicio';

  @override
  String get ltRetry => 'Reintentar';

  @override
  String get ltPaymentSuccessful => 'Pago exitoso';

  @override
  String get ltCancelRideQ => '¿Cancelar viaje?';

  @override
  String get ltCancelRideBtn => 'Cancelar viaje';

  @override
  String ltWalletShort(String balance, String fare) {
    return 'El saldo de tu billetera ($balance) es menor que la tarifa ($fare).';
  }

  @override
  String get ltViewReceipt => 'Ver recibo';

  @override
  String get ltCancelTripQ => '¿Cancelar viaje?';

  @override
  String get ltKeepGoing => 'Seguir';

  @override
  String get ltTripChat => 'Chat del viaje';

  @override
  String get ltShowMore => 'Ver más';

  @override
  String ltPendingNotSpendable(String amount) {
    return 'En revisión: $amount (aún no se puede usar)';
  }

  @override
  String get ltNoTransactions => 'Aún no hay transacciones';

  @override
  String get ltHelpSupport => 'Ayuda y soporte';

  @override
  String get ltPaymentMethods => 'Métodos de pago';

  @override
  String get ltSavedMethods => 'Métodos guardados';

  @override
  String ltBalance(String amount) {
    return 'Saldo: $amount';
  }

  @override
  String get ltBalancePrefix => 'Saldo:';

  @override
  String ltSoonAvailable(String label) {
    return '$label estará disponible pronto.';
  }

  @override
  String get ltSaveContinue => 'Guardar y continuar';

  @override
  String get ltInitiatingPayment => 'Iniciando pago seguro...';

  @override
  String get ltCancelThisTrip => '¿Cancelar este viaje?';

  @override
  String get ltKeepTrip => 'Mantener viaje';

  @override
  String get ltCancelTrip => 'Cancelar viaje';

  @override
  String ltStarsTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n estrellas',
      one: '1 estrella',
    );
    return '$_temp0';
  }

  @override
  String ltChargedToCard(String amount) {
    return 'Cobrado a tu tarjeta: $amount';
  }

  @override
  String get ltFareDetails => 'Detalles de la tarifa';

  @override
  String ltPromoApplied(String code) {
    return '$code aplicado';
  }

  @override
  String ltPromoDiscount(String amount) {
    return 'Descuento −$amount';
  }

  @override
  String ltYouPay(String amount) {
    return 'Pagas $amount';
  }

  @override
  String get ltApply => 'Aplicar';

  @override
  String get ltNotNow => 'Ahora no';

  @override
  String get ltEndedBySupport => 'Viaje finalizado por soporte de SaaradhiGo';

  @override
  String ltDistanceDriven(String distance) {
    return 'Distancia recorrida: $distance';
  }

  @override
  String get ltCoveredPromo => 'Cubierto por tu promoción';

  @override
  String get ltContinue => 'Continuar';

  @override
  String get languageSpanish => 'Español';

  @override
  String get skipForNow => 'Omitir por ahora';

  @override
  String get signUpPrompt => '¿Nuevo en SaaradhiGo?';

  @override
  String get createAccountLink => 'Crear cuenta';

  @override
  String get createAccountHeading => 'Crea tu cuenta';

  @override
  String get haveAccountPrompt => '¿Ya tienes una cuenta?';

  @override
  String get signInLink => 'Iniciar sesión';

  @override
  String get signInToBook =>
      'Inicia sesión o crea una cuenta para reservar este viaje. Tu viaje se queda como lo configuraste.';

  @override
  String get signInToContinue =>
      'Inicia sesión o crea una cuenta para continuar.';

  @override
  String get guestMenuSignIn => 'Iniciar sesión o crear cuenta';

  @override
  String get noAccountYet =>
      'Aún no hay una cuenta con este número. Vamos a crear una.';

  @override
  String get signUpNameTitle => 'Tus datos';

  @override
  String get signUpFirstName => 'Nombre';

  @override
  String get signUpLastName => 'Apellido';

  @override
  String get signUpEmail => 'Correo electrónico';

  @override
  String get signUpEmailWhy =>
      'Aquí enviamos tus recibos y lo usamos para recuperar tu cuenta.';

  @override
  String get signUpPasswordOptional =>
      'Crea una contraseña para iniciar sesión también con tu correo (opcional)';

  @override
  String get signUpFirstNameRequired => 'Escribe tu nombre.';

  @override
  String get signUpLastNameRequired => 'Escribe tu apellido.';

  @override
  String get signUpEmailRequired => 'Escribe tu correo electrónico.';

  @override
  String get signUpEmailInvalid => 'Escribe un correo electrónico válido.';

  @override
  String get signUpPasswordShort =>
      'Usa al menos 10 caracteres o deja la contraseña vacía.';

  @override
  String get signUpFinishDetails => 'Completa tus datos para continuar.';

  @override
  String get signUpVerifySent =>
      'Te enviamos un enlace para verificar tu correo. Revisa tu bandeja de entrada.';

  @override
  String get signUpPasswordHint => 'Contraseña (10+ caracteres)';

  @override
  String get signUpCreate => 'Crear cuenta';

  @override
  String get signUpEmailInUse => 'Ese correo ya tiene una cuenta. Usa otro.';

  @override
  String get signUpFailed => 'No pudimos crear tu cuenta. Inténtalo de nuevo.';

  @override
  String get signUpVerifyAgain =>
      'La verificación de tu número venció. Ingresa el número de nuevo.';

  @override
  String get roleMismatchDriver =>
      'Este número está registrado para una cuenta de conductor.';

  @override
  String get passwordSetSignIn =>
      'Tu contraseña está lista. Inicia sesión con tu correo y tu nueva contraseña.';

  @override
  String get chatClosedNote => 'El chat se cerró. Este mensaje no se envió.';

  @override
  String get chatNotSentNote => 'No enviado. Toca para reintentar.';

  @override
  String get chatSending => 'Enviando...';

  @override
  String get errSomethingWrong => 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String get pmNoSavedCards =>
      'Aún no hay tarjetas guardadas. Agregas una tarjeta al reservar.';

  @override
  String get cardSetupNotCharged =>
      'No se te cobra ahora. Cobramos la tarifa aceptada a esta tarjeta cuando termine tu viaje.';

  @override
  String get cardSetupButton => 'Guardar tarjeta';

  @override
  String get pmAddCard => 'Agregar tarjeta';

  @override
  String get pmSetDefault => 'Establecer como predeterminada';

  @override
  String get pmDefaultTag => 'Predeterminada';

  @override
  String pmCardName(String brand, String last4) {
    return '$brand ·· $last4';
  }

  @override
  String pmCardExpiry(String month, String year) {
    return 'Vence $month/$year';
  }

  @override
  String get pmRemoveTitle => '¿Quitar esta tarjeta?';

  @override
  String pmRemoveBody(String card) {
    return '$card se quitará de tu cuenta.';
  }

  @override
  String get pmCardAdded => 'Tarjeta agregada';

  @override
  String get pmCardRemoved => 'Tarjeta quitada';

  @override
  String get pmUpdateHint =>
      'Para actualizar una tarjeta, agrega la nueva y luego quita la anterior.';

  @override
  String get paymentCanceled => 'Pago cancelado.';

  @override
  String get opsCancelledNotice =>
      'El soporte de SaaradhiGo canceló este viaje. No se te ha cobrado.';

  @override
  String get notifToday => 'Hoy';

  @override
  String get notifYesterday => 'Ayer';

  @override
  String get notifEmptyHint =>
      'Aquí verás novedades de tus viajes, recibos y alertas de seguridad.';

  @override
  String get signOutConfirmTitle => '¿Cerrar sesión?';

  @override
  String get signOutConfirmBody =>
      'Tendrás que iniciar sesión de nuevo para continuar.';

  @override
  String get cancelFreeNow => 'Cancelar ahora es gratis.';

  @override
  String cancelFeeApplies(String amount) {
    return 'Se aplica una tarifa de cancelación de $amount.';
  }

  @override
  String get receiptTitle => 'Recibo';

  @override
  String get receiptDownload => 'Descargar';

  @override
  String get receiptSaved => 'Recibo guardado.';

  @override
  String get receiptSaveFailed => 'No se pudo guardar el recibo.';

  @override
  String get tripCancelled => 'Cancelado';

  @override
  String tripCancellationFee(String amount) {
    return 'Cargo por cancelación $amount';
  }

  @override
  String get whosRiding => '¿Quién viaja?';

  @override
  String get ridingMe => 'Yo';

  @override
  String get ridingSomeoneElse => 'Otra persona';

  @override
  String get passengerNameLabel => 'Su nombre';

  @override
  String get passengerPhoneLabel => 'Su número de móvil';

  @override
  String get passengerNameRequired => 'Escribe su nombre.';

  @override
  String get passengerPhoneInvalid =>
      'Escribe un número de móvil de 10 dígitos.';

  @override
  String ridingName(String name) {
    return 'Viaja: $name';
  }

  @override
  String get chatNewMessage => 'Nuevo mensaje de tu conductor';

  @override
  String get chatOpenAction => 'Abrir';

  @override
  String get tripChatHistory => 'Chat';

  @override
  String get chatReadOnlyNote => 'Este viaje terminó. Puedes leer el chat.';

  @override
  String get tripDetailsTitle => 'Detalles del viaje';

  @override
  String waitingFreeLeft(String time) {
    return 'Espera gratis: quedan $time';
  }

  @override
  String waitingChargeStarted(String rate) {
    return 'Ya empezó el cargo por espera: $rate/min';
  }

  @override
  String get waitingLine => 'Espera';

  @override
  String get cancelledByDriverNotice =>
      'Tu conductor canceló. No te cobramos nada.';

  @override
  String get cancelledByDriverVehicle =>
      'Tu conductor canceló por un problema con el auto. No te cobramos nada.';

  @override
  String get cancelledByDriverPersonal =>
      'Tu conductor canceló por un motivo personal. No te cobramos nada.';

  @override
  String get cancelledNoShowNotice =>
      'El conductor indicó que no te presentaste. No te cobramos nada.';

  @override
  String cancelledNoShowFee(String fee) {
    return 'El conductor indicó que no te presentaste. Se aplica un cargo de $fee.';
  }

  @override
  String earlierCancelFee(String amount) {
    return 'Más $amount de cargo por cancelación de un viaje anterior';
  }

  @override
  String howWasRideWith(String name) {
    return '¿Qué tal tu viaje con $name?';
  }

  @override
  String tipPrompt(String name) {
    return '¿Quieres dejar propina a $name? El 100% es para tu conductor.';
  }

  @override
  String tipThanks(String name, int percent) {
    return '¡Gracias! Tu propina del $percent% es para $name.';
  }

  @override
  String get mapClose => 'Cerrar';

  @override
  String get errEmailUnverified =>
      'Confirma tu correo antes de iniciar sesión. Te enviamos un enlace al registrarte.';

  @override
  String get psDataSubDelete => 'Elimina tu cuenta y tus datos personales.';

  @override
  String get accountDeleted => 'Tu cuenta se ha eliminado';

  @override
  String get cancelDriverTold =>
      'Avisaremos a tu conductor de que el viaje se canceló.';

  @override
  String onBehalfPermit(String name) {
    return 'Cobrado en nombre de $name. SaaradhiGo lo paga.';
  }

  @override
  String get onBehalfToll =>
      'Cobrado en nombre del operador del peaje. Tu conductor lo paga en la caseta.';

  @override
  String get onBehalfVenue =>
      'Cobrado en nombre del recinto. Tu conductor lo paga en la entrada.';

  @override
  String get onBehalfAirport =>
      'Cobrado en nombre del aeropuerto. Tu conductor lo paga en la entrada.';

  @override
  String get payNetbanking => 'Banca en línea';

  @override
  String get invTaxableValue => 'Valor imponible';

  @override
  String invIncluded(String label) {
    return '$label (incluido)';
  }

  @override
  String get invRideTotal => 'Total del viaje';

  @override
  String get invTip => 'Propina';

  @override
  String get invTotalCharged => 'Total cobrado';

  @override
  String get invNetCharged => 'Neto cobrado';

  @override
  String get receiptCarriedFee => 'Cargo por cancelación de un viaje anterior';

  @override
  String get passengerOwnNumber => 'Ese es tu propio número. Elige Yo.';

  @override
  String passengerRemove(String name) {
    return 'Quitar a $name';
  }
}
