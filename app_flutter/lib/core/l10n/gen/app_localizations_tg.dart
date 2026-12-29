// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tajik (`tg`).
class AppL10nTg extends AppL10n {
  AppL10nTg([String locale = 'tg']) : super(locale);

  @override
  String get appName => 'Profi TJ';

  @override
  String get retry => 'Такрор кардан';

  @override
  String get loadMore => 'Боз нишон додан';

  @override
  String get errorTitle => 'Чизе нодуруст шуд';

  @override
  String get cancel => 'Бекор кардан';

  @override
  String get save => 'Нигоҳ доштан';

  @override
  String get next => 'Минбаъд';

  @override
  String get back => 'Бозгашт';

  @override
  String get close => 'Пӯшидан';

  @override
  String get confirm => 'Тасдиқ кардан';

  @override
  String get delete => 'Нест кардан';

  @override
  String get add => 'Илова кардан';

  @override
  String get send => 'Фиристодан';

  @override
  String get loading => 'Бор шуда истодааст…';

  @override
  String get loginRequiredTitle => 'Вуруд лозим аст';

  @override
  String get loginRequiredMessage =>
      'Барои идома бо рақами телефон ворид шавед.';

  @override
  String get loginAction => 'Ворид шудан';

  @override
  String get logout => 'Баромадан';

  @override
  String priceFrom(String amount) {
    return 'аз $amount сомонӣ';
  }

  @override
  String amountTjs(String amount) {
    return '$amount сомонӣ';
  }

  @override
  String get onboardingTitle => 'Устои санҷидашударо дар наздикӣ пайдо кунед';

  @override
  String get onboardingSubtitle =>
      'Сантехникҳо, барқчиҳо, тозакунӣ, репетиторҳо дар шаҳри шумо. Устоҳое, ки нишони «Санҷида шуд» доранд, шабакаҳои иҷтимоии худро ба мо нишон додаанд.';

  @override
  String get chooseLanguage => 'Забонро интихоб кунед';

  @override
  String get languageRu => 'Русский';

  @override
  String get languageTg => 'Тоҷикӣ';

  @override
  String get continueGuest => 'Бе вуруд идома додан';

  @override
  String get authTitle => 'Вуруд бо телефон';

  @override
  String get phoneLabel => 'Рақами телефон';

  @override
  String get phoneHint => '+992 XX XXX XX XX';

  @override
  String get phoneInvalid => 'Рақамро пурра нависед: +992 ва 9 рақам';

  @override
  String get sendCode => 'Гирифтани рамз';

  @override
  String get otpTitle => 'Рамзи 4-рақамаро ворид кунед';

  @override
  String otpSentTo(String phone) {
    return 'Рамз ба $phone фиристода шуд';
  }

  @override
  String get otpInvalid => 'Рамзи нодуруст';

  @override
  String get otpExpired => 'Мӯҳлати рамз гузашт. Рамзи нав дархост кунед.';

  @override
  String get verifyCode => 'Ворид шудан';

  @override
  String resendCode(int seconds) {
    return 'Рамзи нав — пас аз $seconds сония';
  }

  @override
  String get resendCodeNow => 'Рамзро аз нав фиристодан';

  @override
  String resendCodeIn(String time) {
    return 'Рамзи нав — пас аз $time';
  }

  @override
  String get authChannelTelegram => 'Рамзро дар барномаи Telegram ҷӯед';

  @override
  String get authChannelSms => 'Рамзро дар SMS ҷӯед';

  @override
  String get authHeroTagline =>
      'Устоҳо барои хона ва таҳсил — дар наздикии шумо';

  @override
  String get authPhoneSubtitle =>
      'Рақамро ворид кунед — рамзи тасдиқро ба Telegram ё SMS мефиристем.';

  @override
  String get authPrivacyNotice =>
      'Бо гирифтани рамз шумо бо сиёсати махфият розӣ мешавед';

  @override
  String get authBenefitNoPrepay => 'Бидуни пешпардохт';

  @override
  String get authBenefitFast => 'Фармоиш — ройгон';

  @override
  String get changeNumber => 'Иваз кардани рақам';

  @override
  String get tabSearch => 'Ҷустуҷӯ';

  @override
  String get tabMyOrders => 'Фармоишҳо';

  @override
  String get tabChats => 'Чатҳо';

  @override
  String get tabProfile => 'Профил';

  @override
  String get tabFeed => 'Лентаи фармоишҳо';

  @override
  String get tabMyBids => 'Посухҳои ман';

  @override
  String get searchHint => 'Кадом хизмат лозим аст?';

  @override
  String get searchNothingFound =>
      'Чунин хизмат ёфт нашуд. Калимаи дигарро нависед';

  @override
  String get searchClear => 'Тоза кардан';

  @override
  String get createOrder => 'Эҷоди фармоиш';

  @override
  String get createOrderHint =>
      'Нависед, ки чӣ кор лозим аст — устоҳо худашон посух медиҳанд. Барои шумо ройгон аст';

  @override
  String get specialistsTitle => 'Устоҳо';

  @override
  String get filterCity => 'Шаҳр';

  @override
  String get filterDistrict => 'Ноҳия';

  @override
  String get filterAll => 'Ҳама';

  @override
  String get applyFilters => 'Истифода бурдан';

  @override
  String get noSpecialists => 'Барои ин хизмат ҳоло усто нест';

  @override
  String get noSpecialistsInCity => 'Дар ин шаҳр ҳоло устои ин хизмат нест';

  @override
  String get showAllCities => 'Нишон додани ҳамаи шаҳрҳо';

  @override
  String get passportVerified => 'Санҷида шуд';

  @override
  String ratingLabel(String rating) {
    return 'Рейтинг: $rating аз 5';
  }

  @override
  String reviewsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count шарҳ',
      zero: 'Шарҳ нест',
    );
    return '$_temp0';
  }

  @override
  String experienceYears(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'Таҷриба $years сол',
      zero: 'Таҷриба нишон дода нашудааст',
    );
    return '$_temp0';
  }

  @override
  String get aboutSpecialist => 'Дар бораи усто';

  @override
  String get servicesTitle => 'Хизматрасониҳо ва нархҳо';

  @override
  String get portfolioTitle => 'Аксҳои корҳо';

  @override
  String get reviewsTitle => 'Шарҳҳо';

  @override
  String get noReviews => 'Ҳоло шарҳ нест';

  @override
  String get writeMessage => 'Навиштан';

  @override
  String get callAction => 'Занг задан';

  @override
  String get callFailed => 'Кушодани рақам имконнопазир аст';

  @override
  String get reportAction => 'Шикоят кардан';

  @override
  String get specialistOrderHint =>
      'Фармоиши ройгон эҷод кунед, усто худаш посух медиҳад. Ё ба ин усто нависед: чат як бор пардохт мешавад.';

  @override
  String get chatOpensAfterBid =>
      'Навиштан вақте мумкин мешавад, ки усто ба фармоиши шумо посух диҳад';

  @override
  String get availableNow => 'Фармоиш қабул мекунад';

  @override
  String get notAvailable => 'Фармоиш қабул намекунад';

  @override
  String completedOrders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Фармоишҳои иҷрошуда: $count',
      zero: 'Ҳоло фармоиши иҷрошуда нест',
    );
    return '$_temp0';
  }

  @override
  String get newOrderTitle => 'Фармоиши нав';

  @override
  String get stepCategory => 'Хизмат';

  @override
  String get stepDetails => 'Тавсиф';

  @override
  String get stepPlaceTime => 'Ҷой ва вақт';

  @override
  String stepProgress(int index, int total, String title) {
    return 'Қадами $index аз $total: $title';
  }

  @override
  String get orderTitleLabel => 'Чӣ кор лозим аст';

  @override
  String get orderTitleHint => 'Масалан: таъмири кран';

  @override
  String get orderDescriptionLabel => 'Тафсилот';

  @override
  String get orderDescriptionHint =>
      'Чӣ шудааст, андозаҳо, масолеҳ лозим аст ё не…';

  @override
  String get orderCategoryRequired => 'Хизматро интихоб кунед';

  @override
  String get orderTitleRequired => 'Нависед, ки чӣ кор лозим аст';

  @override
  String get orderDescriptionRequired => 'Тафсилотро нависед';

  @override
  String get orderCityRequired => 'Шаҳрро интихоб кунед';

  @override
  String get addPhotos => 'Акс (ихтиёрӣ)';

  @override
  String get addPhoto => 'Иловаи акс';

  @override
  String get deletePhoto => 'Нест кардани акс';

  @override
  String get photosLimit =>
      'То 5 акс. Усто онҳоро вақте мебинад, ки шумо тамосҳоро ба ӯ мекушоед';

  @override
  String get photoCompressed => 'Аксҳоро хурд мекунем, то фармоиш зудтар равад';

  @override
  String get photosUnavailable =>
      'Баъзе аксҳо дигар дар телефон нестанд. Онҳоро нест карда, аз нав илова кунед';

  @override
  String openPhoto(int index, int total) {
    return 'Кушодани акси $index аз $total';
  }

  @override
  String photoPosition(int index, int total) {
    return 'Акси $index аз $total';
  }

  @override
  String get photoLoadFailed => 'Акс бор нашуд';

  @override
  String get addressLabel => 'Суроға (ихтиёрӣ)';

  @override
  String get addressHint => 'Кӯча ё нишона';

  @override
  String get addressNotice =>
      'Суроғаро ҳамаи устоҳо мебинанд. Рақами ҳуҷраро баъдтар дар чат нависед';

  @override
  String get desiredDateLabel => 'Санаи дилхоҳ';

  @override
  String get pickDate => 'Интихоби сана';

  @override
  String get clearDate => 'Нест кардани сана';

  @override
  String get orderDatePast =>
      'Ин сана гузаштааст — санаи дигарро интихоб кунед';

  @override
  String get urgencyLabel => 'Кай лозим аст';

  @override
  String get urgencyUrgent => 'Фаврӣ';

  @override
  String get urgencyToday => 'Имрӯз';

  @override
  String get urgencyFlexible => 'Фаврӣ нест';

  @override
  String get budgetLabel => 'Буҷет, сомонӣ (ихтиёрӣ)';

  @override
  String get budgetHint => 'Масалан, 300';

  @override
  String get orderBudgetInvalid => 'Маблағро бо рақам нависед, масалан 300';

  @override
  String get publishOrder => 'Нашри фармоиш';

  @override
  String get publishRequiresAuth =>
      'Барои нашри фармоиш ворид шавед. Ҳар чи навиштед, нигоҳ дошта мешавад';

  @override
  String get publishAfterLogin =>
      'Шумо ворид шудед. «Нашри фармоиш»-ро пахш кунед';

  @override
  String get orderPublished =>
      'Фармоиш нашр шуд! Посухҳои устоҳо дар ҳамин экран пайдо мешаванд';

  @override
  String get orderPageTitle => 'Фармоиш';

  @override
  String get orderGone => 'Фармоиш нест шудааст ё дигар дастрас нест';

  @override
  String get myOrdersTitle => 'Фармоишҳои ман';

  @override
  String get noOrders => 'Шумо ҳоло фармоиш надоред';

  @override
  String get orderStatusPublished => 'Нашршуда';

  @override
  String get orderStatusInProgress => 'Дар иҷро';

  @override
  String get orderStatusCompleted => 'Анҷомёфта';

  @override
  String get orderStatusCancelled => 'Бекоршуда';

  @override
  String bidsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Посухҳо: $count',
      one: '$count посух',
    );
    return '$_temp0';
  }

  @override
  String get orderBidsTitle => 'Посухҳои устоҳо';

  @override
  String get noBidsYet =>
      'Ҳоло посух нест. Устоҳо фармоиши шуморо аллакай мебинанд. Барои навсозӣ экранро ба поён кашед';

  @override
  String get noBidsClosed => 'Ба ин фармоиш касе посух надод';

  @override
  String get chooseSpecialist => 'Интихоби усто';

  @override
  String chooseSpecialistConfirm(String name) {
    return 'Усто $name-ро интихоб мекунед? Шумо рақами якдигарро мебинед, посухҳои дигар баста мешаванд. Барои шумо ройгон аст.';
  }

  @override
  String get openProfile => 'Кушодани анкета';

  @override
  String get cancelOrder => 'Бекор кардани фармоиш';

  @override
  String get cancelOrderConfirm =>
      'Устоҳо ин фармоишро дигар намебинанд. Онро баргардондан мумкин нест, аммо фармоиши нав эҷод карда метавонед. Барои шумо ройгон аст.';

  @override
  String get cancelOrderInProgressConfirm =>
      'Барои ин фармоиш усто аллакай интихоб шудааст. Ба ҳар ҳол бекор мекунед?';

  @override
  String get orderCancelled => 'Фармоиш бекор шуд';

  @override
  String get specialistChosen =>
      'Усто интихоб шуд! Акнун ба ӯ занг зада ё навишта метавонед';

  @override
  String get openContactsAction => 'Кушодани тамосҳо';

  @override
  String get openContactsHint =>
      'Шумо ва усто рақами якдигарро мебинед. Барои шумо ройгон аст';

  @override
  String get contactsOpened =>
      'Тамосҳо кушода шуданд — рақами усто дастрас аст';

  @override
  String proposedPrice(String amount) {
    return 'Нарх: $amount сомонӣ';
  }

  @override
  String budgetTjs(String amount) {
    return 'Буҷет: $amount сомонӣ';
  }

  @override
  String get budgetNegotiable => 'Нарх бо мувофиқа';

  @override
  String get completeOrder => 'Анҷом додани фармоиш';

  @override
  String get completeOrderConfirm =>
      'Кор иҷро шуд? Ба усто баҳо диҳед: бе баҳо фармоиш анҷом намеёбад. Баъд онро ба кор баргардондан мумкин нест.';

  @override
  String get orderCompleted => 'Фармоиш анҷом ёфт';

  @override
  String get leaveReview => 'Шарҳ гузоштан';

  @override
  String get reviewRating => 'Баҳо';

  @override
  String reviewRatingValue(int rating) {
    return '$rating аз 5';
  }

  @override
  String get reviewComment => 'Шарҳ';

  @override
  String get reviewSubmitted => 'Ташаккур барои шарҳ!';

  @override
  String get feedTitle => 'Лентаи фармоишҳо';

  @override
  String get noFeedOrdersHint =>
      'Ҳоло аз рӯи хизматрасониҳои шумо фармоиш нест. Ин ҷо танҳо фармоишҳои хизматрасониҳои анкетаи шумо пайдо мешаванд.';

  @override
  String get noFeedOrdersFiltered => 'Аз рӯи ин филтрҳо фармоиш нест';

  @override
  String get resetFilters => 'Бекор кардани филтрҳо';

  @override
  String get checkMyServices => 'Санҷидани хизматрасониҳои ман';

  @override
  String get refresh => 'Навсозӣ';

  @override
  String get filterCategory => 'Хизмат';

  @override
  String get bidAction => 'Посух додан';

  @override
  String get bidAlreadySent => 'Шумо ба ин фармоиш аллакай посух додаед';

  @override
  String get bidTitle => 'Посух ба фармоиш';

  @override
  String get bidPriceLabel => 'Нархи шумо, сомонӣ';

  @override
  String get bidPriceInvalid =>
      'Нархро бо рақам нависед ё майдонро холӣ гузоред';

  @override
  String get bidMessageLabel => 'Паём ба мизоҷ';

  @override
  String get bidMessageHint => 'Кай омада метавонед, ба нарх чӣ дохил аст…';

  @override
  String get bidMessageRequired => 'Ба мизоҷ паём нависед';

  @override
  String get bidSubmit => 'Фиристодани посух';

  @override
  String get bidSent => 'Посух фиристода шуд!';

  @override
  String get myBidsTitle => 'Посухҳои ман';

  @override
  String get noBids => 'Шумо ҳоло ба фармоишҳо посух надодаед';

  @override
  String get openFeedAction => 'Кушодани лентаи фармоишҳо';

  @override
  String get bidStatusSent => 'Фиристодашуда';

  @override
  String get bidStatusViewed => 'Дидашуда';

  @override
  String get bidStatusContactsExchanged => 'Тамосҳо кушода шуд';

  @override
  String get bidStatusAccepted => 'Қабулшуда';

  @override
  String get bidStatusRejected => 'Радшуда';

  @override
  String get bidStatusRefunded => 'Маблағ баргашт';

  @override
  String get bidHintSent => 'Мизоҷ посухро ҳоло надидааст';

  @override
  String get bidHintViewed => 'Мизоҷ посухро дид, ҳоло қарор нест';

  @override
  String get bidHintContacts =>
      'Мизоҷ тамосҳоро кушод. Телефони ӯ дар фармоиш аст';

  @override
  String get bidHintAccepted =>
      'Мизоҷ шуморо интихоб кард. Телефони ӯ дар фармоиш аст';

  @override
  String get providerSmartpay => 'Smartpay';

  @override
  String get providerAlif => 'Alif Business';

  @override
  String get providerDcnext => 'DC Next';

  @override
  String get providerEskhata => 'Эсхата';

  @override
  String get verificationTitle => 'Нишони «Санҷида шуд»';

  @override
  String get verificationIntro =>
      'Ақаллан якеро нависед, Instagram ё Telegram: дар анкетаи шумо нишони «Санҷида шуд» пайдо мешавад.';

  @override
  String get verificationPrivacy =>
      'Ном ё пайванди профилро гузоштан мумкин аст. Онҳоро танҳо маъмурият мебинад, мизоҷон намебинанд.';

  @override
  String get verificationOff => 'Ҳоло нишони «Санҷида шуд» нест';

  @override
  String get verificationRevoked => 'Маъмурият нишони «Санҷида шуд»-ро гирифт';

  @override
  String get verificationRevokedHint =>
      'Нишонро танҳо маъмур баргардонда метавонад.';

  @override
  String get socialsRequired => 'Instagram ё Telegram-ро нависед';

  @override
  String get socialsSaved => 'Пайвандҳо нигоҳ дошта шуданд';

  @override
  String get skip => 'Гузаштан';

  @override
  String get continueAction => 'Идома додан';

  @override
  String rejectionReason(String reason) {
    return 'Сабаб: $reason';
  }

  @override
  String get verificationHintApproved =>
      'Мизоҷон дар анкетаи шумо нишони «Санҷида шуд»-ро мебинанд.';

  @override
  String get cameraAccessDenied =>
      'Ба камера дастрасӣ нест. Онро дар танзимоти телефон иҷозат диҳед.';

  @override
  String get photoAccessDenied =>
      'Ба аксҳо дастрасӣ нест. Онро дар танзимоти телефон иҷозат диҳед.';

  @override
  String get photosLost =>
      'Аксҳо дигар дар хотираи телефон нестанд. Онҳоро аз нав илова кунед.';

  @override
  String get chatsTitle => 'Чатҳо';

  @override
  String get noChats =>
      'Ҳоло чат нест. Чат пас аз посух ба фармоиш пайдо мешавад';

  @override
  String get chatEmpty => 'Ҳоло паём нест. Аввалин шуда нависед.';

  @override
  String get messageHint => 'Паём…';

  @override
  String get chatMine => 'Шумо';

  @override
  String get attachPhoto => 'Илова кардани акс';

  @override
  String get photoMessage => 'Акс';

  @override
  String get photoSending => 'Акс фиристода мешавад…';

  @override
  String get photoNotSent => 'Акс фиристода нашуд';

  @override
  String unreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count паёми нав',
    );
    return '$_temp0';
  }

  @override
  String get chatsUnread => 'паёмҳои нав ҳаст';

  @override
  String get notificationsTitle => 'Огоҳиномаҳо';

  @override
  String notificationsBell(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Огоҳиномаҳо, $count нохонда',
      zero: 'Огоҳиномаҳо',
    );
    return '$_temp0';
  }

  @override
  String get notificationsReadAll => 'Ҳамаро хондашуда қайд кардан';

  @override
  String get notificationNew => 'Нав';

  @override
  String get notificationsEmptyClient =>
      'Дар ин ҷо посухҳои устоҳо ва хабарҳои фармоишҳои шумо пайдо мешаванд.';

  @override
  String get notificationsEmptySpecialist =>
      'Дар ин ҷо хабар медиҳем, ки мизоҷ шуморо интихоб кард ё тамосҳоро кушод ва анкета ё пардохт санҷида шуд.';

  @override
  String get notificationForSpecialistTitle => 'Огоҳинома барои усто';

  @override
  String get notificationForSpecialistMessage =>
      'Ҳоло шумо дар реҷаи фармоишгар ҳастед. Ба реҷаи усто гузашта, онро мекушоед?';

  @override
  String get notificationForClientTitle => 'Огоҳинома барои фармоишгар';

  @override
  String get notificationForClientMessage =>
      'Ҳоло шумо дар реҷаи усто ҳастед. Ба реҷаи фармоишгар гузашта, онро мекушоед?';

  @override
  String get notificationSwitchRole => 'Гузаштан';

  @override
  String get dateToday => 'Имрӯз';

  @override
  String get dateYesterday => 'Дирӯз';

  @override
  String get profileTitle => 'Профил';

  @override
  String get specialistProfileTitle => 'Анкетаи усто';

  @override
  String get roleClient => 'Ман фармоишгар';

  @override
  String get roleSpecialist => 'Ман мутахассис';

  @override
  String get switchRoleTitle => 'Шумо кистед';

  @override
  String get roleSpecialistOn =>
      'Акнун шумо усто ҳастед. Фармоишҳо — дар варақаи аввал, хизматрасониҳо ва нархҳо — дар анкетаи поён';

  @override
  String becomeSpecialistPromo(String role) {
    return 'Агар таъмир кардан, тоза кардан ё дарс гуфтанро донед, дар боло «$role»-ро интихоб кунед ва фармоиш ёбед. Посух пулӣ аст, нархаш пешакӣ намоён аст';
  }

  @override
  String get editName => 'Тағйири ном';

  @override
  String get editProfile => 'Хизматҳо, нархҳо, аксҳои корҳо';

  @override
  String get settingsTitle => 'Танзимот';

  @override
  String get languageSetting => 'Забон';

  @override
  String get themeSetting => 'Намуди зоҳирӣ';

  @override
  String get themeLight => 'Равшан';

  @override
  String get themeDark => 'Торик';

  @override
  String get themeSystem => 'Худкор';

  @override
  String get deleteAccount => 'Нест кардани ҳисоб';

  @override
  String get deleteAccountConfirm =>
      'Телефон, ном, пайвандҳои Instagram ва Telegram нест мешаванд, паёмҳо ва посухҳо пок мешаванд, фармоишҳои фаъол бекор мешаванд. Посухҳои боқимонда аз байн мераванд. Ҳисобро барқарор кардан мумкин нест.';

  @override
  String get accountDeleted => 'Ҳисоб нест шуд';

  @override
  String get privacyPolicy => 'Сиёсати махфият';

  @override
  String get linkOpenFailed => 'Пайванд кушода нашуд';

  @override
  String get nameLabel => 'Ном';

  @override
  String get nameInvalid =>
      'Номро нависед: на камтар аз 2 ҳарф, бе рақами телефон';

  @override
  String get bioLabel => 'Дар бораи худ';

  @override
  String get experienceLabel => 'Таҷриба, сол';

  @override
  String get radiusLabel => 'То чӣ масофа меравед, км';

  @override
  String get baseLocationLabel => 'Аз куҷо меравед';

  @override
  String get baseLocationHint => 'Аз ин ҷо масофаро то фармоиш ҳисоб мекунем';

  @override
  String get baseLocationSet => 'Ҷой нишон дода шудааст';

  @override
  String baseLocationAtCity(String city) {
    return 'Маркази шаҳр: $city';
  }

  @override
  String get baseLocationUnset =>
      'Нишон дода нашудааст. Фармоишҳои наздикро ёфта наметавонем';

  @override
  String get baseLocationCityCenter => 'Гирифтани маркази шаҳр';

  @override
  String get baseLocationNoCity => 'Аввал шаҳрро интихоб кунед';

  @override
  String get baseLocationNoCenter =>
      'Барои ин шаҳр марказ ҳоло муайян нашудааст';

  @override
  String get availabilityLabel => 'Фармоиш қабул мекунам';

  @override
  String get availabilityHint =>
      'Агар ҳоло банд бошед, хомӯш кунед: мизоҷон «Фармоиш қабул намекунад»-ро мебинанд';

  @override
  String get cityLabel => 'Шаҳр';

  @override
  String get myServices => 'Хизматрасониҳои ман';

  @override
  String get noServicesHint =>
      'Ҳоло хизматрасонӣ нест. Ақаллан якто илова кунед: бе он фармоишҳо ба лента намеоянд.';

  @override
  String get allServicesAdded => 'Ҳама хизматрасониҳо аллакай илова шудаанд';

  @override
  String get serviceCategoryOff => 'Хизматрасонӣ хомӯш аст';

  @override
  String get addService => 'Иловаи хизматрасонӣ';

  @override
  String get deleteService => 'Нест кардани хизматрасонӣ';

  @override
  String deleteServiceConfirm(String name) {
    return 'Хизматрасонии «$name»-ро нест кунем? Фармоишҳои он дигар ба лента намеоянд.';
  }

  @override
  String get serviceCategory => 'Хизматрасонӣ';

  @override
  String get servicePriceFrom => 'Нарх аз, сомонӣ';

  @override
  String get servicePriceInvalid => 'Нархро бо рақам нависед, аз сифр зиёд';

  @override
  String get servicePriceUnit => 'Нарх барои чӣ';

  @override
  String get priceUnitProject => 'барои кор';

  @override
  String get priceUnitHour => 'дар як соат';

  @override
  String get priceUnitM2 => 'барои як м²';

  @override
  String get priceUnitItem => 'барои як дона';

  @override
  String get myPortfolio => 'Аксҳои корҳои ман';

  @override
  String get noPortfolioHint =>
      'Аксҳои корҳои худро илова кунед: мизоҷон аз рӯи онҳо усторо интихоб мекунанд.';

  @override
  String get portfolioLimit =>
      'Аллакай 10 акс ҳаст. Барои иловаи нав якеашро нест кунед.';

  @override
  String get deletePhotoConfirm => 'Ин аксро аз анкета нест кунем?';

  @override
  String get profileSaved => 'Анкета нигоҳ дошта шуд';

  @override
  String get profileUnsavedTitle => 'Анкета нигоҳ дошта нашуд';

  @override
  String get profileUnsavedMessage =>
      'Агар ҳоло бароед, тағйирот гум мешаванд.';

  @override
  String get profileUnsavedStay => 'Мондан';

  @override
  String get profileUnsavedLeave => 'Бе нигоҳдорӣ баромадан';

  @override
  String numberRange(int min, int max) {
    return 'Рақам аз $min то $max';
  }

  @override
  String get guestProfileTitle => 'Шумо ҳоло ворид нашудаед';

  @override
  String get guestProfileMessage =>
      'Бо рақами телефон ворид шавед, то фармоиш нашр кунед ва ба устоҳо нависед. Парол лозим нест.';

  @override
  String get reportTitle => 'Шикоят кардан';

  @override
  String get reportReasonLabel => 'Сабаб';

  @override
  String get reportReasonSpam => 'Спам';

  @override
  String get reportReasonFraud => 'Қаллобӣ';

  @override
  String get reportReasonAbuse => 'Таҳқир';

  @override
  String get reportReasonOther => 'Дигар';

  @override
  String get reportCommentLabel => 'Шарҳ (ихтиёрӣ)';

  @override
  String get reportSubmit => 'Фиристодани шикоят';

  @override
  String get reportSubmitted => 'Шикоят фиристода шуд. Мо онро месанҷем.';

  @override
  String get errorNetwork => 'Алоқа нест. Интернетро санҷед';

  @override
  String get errorRateLimit => 'Кӯшишҳо аз ҳад зиёд. Як дақиқа интизор шавед.';

  @override
  String errorRateLimitMinutes(int minutes) {
    return 'Кӯшишҳо аз ҳад зиёд. Пас аз $minutes дақиқа такрор кунед.';
  }

  @override
  String errorRateLimitHours(int hours) {
    return 'Кӯшишҳо аз ҳад зиёд. Пас аз $hours соат такрор кунед.';
  }

  @override
  String get errorValidation => 'Маълумоти воридшударо санҷед';

  @override
  String get errorNotFound =>
      'Ин ҷо чизе нест. Шояд онро аллакай нест кардаанд';

  @override
  String get errorUnauthorized =>
      'Вуруд дигар эътибор надорад. Аз нав ворид шавед.';

  @override
  String get errorUnknown => 'Нашуд. Бори дигар кӯшиш кунед';

  @override
  String get errorServer =>
      'Хизматрасонӣ муваққатан ҷавоб намедиҳад. Баъдтар кӯшиш кунед.';

  @override
  String get errorOtpUnavailable =>
      'Ҳоло рамзро фиристода наметавонем, вуруд муваққатан дастнорас аст. Баъдтар кӯшиш кунед. Каталог ва устоҳо бе вуруд дастрасанд.';

  @override
  String get errorForbidden => 'Ин амал барои шумо дастрас нест';

  @override
  String get errorAccountBlocked => 'Ҳисоб баста шудааст.';

  @override
  String get errorPhotoPick =>
      'Акс кушода нашуд. Дастрасӣ ба камера ва галереяро санҷед.';

  @override
  String actionNotDone(String action, String reason) {
    return 'Иҷро нашуд: «$action». $reason';
  }

  @override
  String get errorConflict => 'Ин аллакай иҷро шудааст. Экранро нав кунед.';

  @override
  String errorRequestId(Object code) {
    return 'Рақами дархост: $code';
  }

  @override
  String ordersFeedCardClient(String name) {
    return 'Мизоҷ: $name';
  }

  @override
  String distanceKm(String km) {
    return '$km км';
  }

  @override
  String get splashPlumbing => 'Сантехникҳо';

  @override
  String get splashElectric => 'Барқчиҳо';

  @override
  String get splashCleaning => 'Тозакунӣ';

  @override
  String get splashTutors => 'Репетиторҳо';

  @override
  String get splashAppliances => 'Техникаи маишӣ';

  @override
  String get splashRepair => 'Таъмири хурд';

  @override
  String get tabResponses => 'Посухҳо';

  @override
  String get errorPaymentRequired => 'Аввал пардохт лозим аст';

  @override
  String get responsesTitle => 'Посухҳо';

  @override
  String get responsesHint =>
      'Барои як фармоиш як посух хориҷ мешавад. Чат ва тамосҳо пас аз посух ройгонанд.';

  @override
  String get plansTitle => 'Бастаҳои посухҳо';

  @override
  String get buyPlan => 'Харидан';

  @override
  String get openPlans => 'Дидани бастаҳо';

  @override
  String get paymentsUnavailable =>
      'Пардохт муваққатан дастнорас аст. Баъдтар кӯшиш кунед.';

  @override
  String get companyTitle => 'Тариф барои ширкатҳо';

  @override
  String get companyHint =>
      'Посухҳо бе маҳдудият. Нарх шартномавӣ: дархост гузоред, мо занг мезанем.';

  @override
  String get companyRequest => 'Гузоштани дархост';

  @override
  String get companyComment => 'Номи ширкат ва соҳаи фаъолият';

  @override
  String get companySent => 'Дархост фиристода шуд. Мо занг мезанем';

  @override
  String get purchasesTitle => 'Пардохтҳои ман';

  @override
  String get purchaseChat => 'Чат бо усто';

  @override
  String get purchasePending => 'Тасдиқро интизор аст';

  @override
  String get purchasePaid => 'Пардохт шуд';

  @override
  String get purchaseRejected => 'Рад шуд';

  @override
  String get purchaseSent =>
      'Дархост сохта шуд. Маблағро ба суратҳисоби нишондодашуда гузаронед';

  @override
  String get paymentTransferTitle => 'Маблағро ба ин суратҳисоб гузаронед';

  @override
  String get paymentTransferHint =>
      'Мо интиқолро мебинем ва пардохтро тасдиқ мекунем. Огоҳинома меояд.';

  @override
  String get chatPaymentTitle => 'Навиштан ба усто';

  @override
  String get chatPaymentPending =>
      'Интиқоли шуморо интизорем. Пас аз тасдиқ чат кушода мешавад.';

  @override
  String get noResponsesTitle => 'Посухҳо тамом шуданд';

  @override
  String get noResponsesMessage =>
      'Барои посух додан баста харед. Матни посух нигоҳ дошта мешавад.';

  @override
  String get bidCostNotice =>
      'Аз баста 1 посух хориҷ мешавад. Он барнамегардад.';

  @override
  String get bidHintRejected =>
      'Мизоҷ устои дигарро интихоб кард. Посух барнамегардад';

  @override
  String get bidHintRefunded => 'Маблағи посух баргашт';

  @override
  String responsesLeft(int count) {
    return 'Посухҳои боқимонда: $count';
  }

  @override
  String companyActive(String date) {
    return 'Тарифи ширкат то $date';
  }

  @override
  String paymentTransferAmount(String amount) {
    return '$amount сомонӣ гузаронед';
  }

  @override
  String chatPaymentIntro(String amount) {
    return 'Барои навиштан ба ин усто як бор $amount сомонӣ пардохт кунед. Баъд мукотиба ройгон аст.';
  }

  @override
  String chatPaymentAction(String amount) {
    return 'Пардохти $amount сомонӣ';
  }

  @override
  String planTerms(int count, String amount) {
    return 'Посухҳо: $count. Нарх: $amount сомонӣ';
  }

  @override
  String get bidCostCompany =>
      'Тарифи ширкат фаъол аст: посух аз баста хориҷ намешавад.';

  @override
  String get bidResponsesUnknown =>
      'Маълум нашуд, ки чанд посух мондааст. Барои фиристодани посух такрор кунед.';

  @override
  String get chatPaymentPaid => 'Пардохт тасдиқ шуд, чат кушода аст.';

  @override
  String get chatPaymentRejected => 'Пардохти пешина тасдиқ нашуд.';

  @override
  String get approvalPendingTitle => 'Анкета дар санҷиш аст';

  @override
  String get approvalPendingHint =>
      'Вақте тасдиқ шавад, мизоҷон шуморо мебинанд ва шумо посух дода метавонед. Огоҳинома меояд.';

  @override
  String get approvalDeclinedTitle => 'Анкета тасдиқ нашуд';

  @override
  String get approvalDeclinedHint =>
      'Анкетаро ислоҳ карда, нигоҳ доред: мо онро аз нав месанҷем. То тасдиқ посух додан мумкин нест.';

  @override
  String approvalMissing(String items) {
    return 'Мо хизматрасониҳо, бахши «Дар бораи худ» ва аксҳои корҳоро месанҷем. Ҳоло пур нашудааст: $items.';
  }

  @override
  String get packsUnavailable =>
      'Ҳоло баста харидан мумкин нест: пардохт муваққатан дастнорас аст. Баъдтар кӯшиш кунед.';
}
