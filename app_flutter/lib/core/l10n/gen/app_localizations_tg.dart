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
  String get emptyTitle => 'Ҳоло холӣ';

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
  String get currencyTjs => 'сомонӣ';

  @override
  String priceFrom(String amount) {
    return 'аз $amount с.';
  }

  @override
  String amountTjs(String amount) {
    return '$amount с.';
  }

  @override
  String get onboardingTitle => 'Устои санҷидашударо дар наздикӣ пайдо кунед';

  @override
  String get onboardingSubtitle =>
      'Сантехникҳо, барқчиён, тозакунӣ, репетиторҳо — устоҳо бо шиносномаи санҷидашуда дар шаҳри шумо.';

  @override
  String get chooseLanguage => 'Забонро интихоб кунед';

  @override
  String get languageRu => 'Русӣ';

  @override
  String get languageTg => 'Тоҷикӣ';

  @override
  String get continueGuest => 'Бе вуруд идома додан';

  @override
  String get continueAction => 'Идома додан';

  @override
  String get authTitle => 'Вуруд бо телефон';

  @override
  String get phoneLabel => 'Рақами телефон';

  @override
  String get phoneHint => '+992 XX XXX XX XX';

  @override
  String get phoneInvalid => 'Рақамро дар формати +992XXXXXXXXX ворид кунед';

  @override
  String get sendCode => 'Гирифтани рамз';

  @override
  String get otpTitle => 'Рамзро ворид кунед';

  @override
  String otpSentTo(String phone) {
    return 'Рамз ба $phone фиристода шуд';
  }

  @override
  String get otpInvalid => 'Рамзи нодуруст';

  @override
  String get otpExpired =>
      'Мӯҳлати рамз гузашт. Рамзи нав дархост кунед.';

  @override
  String get verifyCode => 'Тасдиқ кардан';

  @override
  String resendCode(int seconds) {
    return 'Фиристодани такрории рамз пас аз $seconds с';
  }

  @override
  String get resendCodeNow => 'Рамзро дубора фиристодан';

  @override
  String get authChannelTelegram => 'Рамз ба Telegram фиристода шуд';

  @override
  String get authChannelSms => 'Рамз бо SMS фиристода шуд';

  @override
  String get authHeroTagline =>
      'Устоҳои бо шиносномаи тасдиқшуда — дар наздикии шумо';

  @override
  String get authPhoneSubtitle =>
      'Рақамро ворид кунед — рамзи тасдиқро ба Telegram ё SMS мефиристем.';

  @override
  String get authBenefitNoPrepay => 'Бидуни пешпардохт';

  @override
  String get authBenefitFast => 'Ҷавоб дар чанд дақиқа';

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
  String get tabMyBids => 'Посухҳо';

  @override
  String get tabWallet => 'Ҳамён';

  @override
  String get tabSpecialistProfile => 'Анкета';

  @override
  String get categoriesTitle => 'Категорияҳои хизматрасонӣ';

  @override
  String get searchHint => 'Кадом хизмат лозим аст?';

  @override
  String get searchNothingFound => 'Чизе ёфт нашуд';

  @override
  String get searchClear => 'Тоза кардан';

  @override
  String get createOrder => 'Эҷоди фармоиш';

  @override
  String get createOrderHint =>
      'Вазифаро тавсиф кунед — устоҳо худашон ҷавоб медиҳанд';

  @override
  String get specialistsTitle => 'Устоҳо';

  @override
  String get filterCity => 'Шаҳр';

  @override
  String get filterDistrict => 'Ноҳия';

  @override
  String get filterAll => 'Ҳама';

  @override
  String get filtersTitle => 'Филтрҳо';

  @override
  String get applyFilters => 'Истифода бурдан';

  @override
  String get noSpecialists => 'Дар ин категория ҳоло усто нест';

  @override
  String get noSpecialistsInCity => 'Дар ин шаҳр ҳоло устои ин хизмат нест';

  @override
  String get showAllCities => 'Нишон додани ҳамаи шаҳрҳо';

  @override
  String get passportVerified => 'Санҷида шуд';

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
      one: 'Таҷриба $years сол',
    );
    return '$_temp0';
  }

  @override
  String get aboutSpecialist => 'Дар бораи усто';

  @override
  String get servicesTitle => 'Хизматрасониҳо ва нархҳо';

  @override
  String get portfolioTitle => 'Портфолио';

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
      'Чат пас аз посухи усто ба фармоиши шумо кушода мешавад, рақами телефон — пас аз мубодилаи тамос';

  @override
  String get chatOpensAfterBid => 'Чат пас аз посухи усто кушода мешавад';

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
      one: '$count фармоиши иҷрошуда',
    );
    return '$_temp0';
  }

  @override
  String get newOrderTitle => 'Фармоиши нав';

  @override
  String get stepCategory => 'Категория';

  @override
  String get stepDetails => 'Тавсиф';

  @override
  String get stepPlaceTime => 'Ҷой ва вақт';

  @override
  String get orderTitleLabel => 'Сарлавҳа';

  @override
  String get orderTitleHint => 'Масалан: насби кондитсионери Gree 12';

  @override
  String get orderDescriptionLabel => 'Тавсифи вазифа';

  @override
  String get orderDescriptionHint =>
      'Чӣ кор кардан лозим аст, тафсилот, масолеҳ…';

  @override
  String get orderCategoryRequired => 'Хизматро интихоб кунед';

  @override
  String get orderTitleRequired => 'Сарлавҳаро нависед';

  @override
  String get orderDescriptionRequired => 'Вазифаро тавсиф кунед';

  @override
  String get orderCityRequired => 'Шаҳрро интихоб кунед';

  @override
  String get addPhotos => 'Иловаи акс (то 5)';

  @override
  String get addPhoto => 'Иловаи акс';

  @override
  String get deletePhoto => 'Нест кардани акс';

  @override
  String get photosLimit => 'Ҳадди аксар 5 акс';

  @override
  String get photoCompressed => 'Акс то 300 КБ фишурда мешавад';

  @override
  String get photosUnavailable =>
      'Баъзе аксҳо дигар дар телефон нестанд. Онҳоро нест карда, аз нав илова кунед';

  @override
  String get photoPickFailed => 'Аксро кушодан нашуд. Иҷозати галереяро санҷед';

  @override
  String openPhoto(int index, int total) {
    return 'Кушодани акси $index аз $total';
  }

  @override
  String get photoLoadFailed => 'Акс бор нашуд';

  @override
  String get addressLabel => 'Суроға';

  @override
  String get addressHint => 'Кӯча, хона, ҳуҷра';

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
  String get urgencyLabel => 'Фаврият';

  @override
  String get urgencyUrgent => 'Фаврӣ';

  @override
  String get urgencyToday => 'Имрӯз';

  @override
  String get urgencyFlexible => 'Мӯҳлати чандир';

  @override
  String get budgetLabel => 'Буҷет, сомонӣ';

  @override
  String get budgetHint => 'Масалан 300 (ихтиёрӣ)';

  @override
  String get orderBudgetInvalid => 'Маблағро бо рақам нависед, масалан 300';

  @override
  String get publishOrder => 'Нашри фармоиш';

  @override
  String get draftSaved => 'Лоиҳа нигоҳ дошта шуд';

  @override
  String get publishRequiresAuth => 'Барои нашр вуруд лозим аст';

  @override
  String get publishAfterLogin =>
      'Шумо ворид шудед. Танҳо нашри фармоиш мондааст';

  @override
  String get orderPublished =>
      'Фармоиш нашр шуд! Устоҳо ба наздикӣ ҷавоб медиҳанд.';

  @override
  String get fillRequiredFields => 'Майдонҳои ҳатмиро пур кунед';

  @override
  String get orderPageTitle => 'Фармоиш';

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
      'Ҳоло посух нест — устоҳо фармоиши шуморо дар лента мебинанд';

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
      'Фармоиш бекор шавад? Посухҳои ҷавобнадода ба устоҳо баргардонида мешаванд.';

  @override
  String get cancelOrderInProgressConfirm =>
      'Барои ин фармоиш усто аллакай интихоб шудааст. Ба ҳар ҳол бекор мекунед?';

  @override
  String get orderCancelled => 'Фармоиш бекор шуд';

  @override
  String get specialistChosen => 'Усто интихоб шуд! Тамосҳо кушода шуданд.';

  @override
  String get openContactsAction => 'Кушодани тамосҳо';

  @override
  String get openContactsHint =>
      'Шумо ва усто рақами якдигарро мебинед. Барои шумо ройгон аст';

  @override
  String get contactsOpened =>
      'Тамосҳо кушода шуданд — рақами усто дастрас аст';

  @override
  String contactOpenCostNotice(String amount) {
    return 'Агар фармоишгар тамосҳоро кушояд ё шуморо интихоб кунад, аз ҳисоби шумо $amount сомонӣ хориҷ мешавад';
  }

  @override
  String proposedPrice(String amount) {
    return 'Нарх: $amount с.';
  }

  @override
  String budgetTjs(String amount) {
    return 'Буҷет: $amount с.';
  }

  @override
  String get budgetNegotiable => 'Буҷет: тавофуқӣ';

  @override
  String get completeOrder => 'Анҷом додани фармоиш';

  @override
  String get completeOrderConfirm =>
      'Кор иҷро шуд? Фармоиши анҷомёфтаро ба кор баргардондан мумкин нест.';

  @override
  String get orderCompleted => 'Фармоиш анҷом ёфт';

  @override
  String get leaveReview => 'Шарҳ гузоштан';

  @override
  String get reviewRating => 'Баҳо';

  @override
  String get reviewComment => 'Шарҳ';

  @override
  String get reviewSubmitted => 'Ташаккур барои шарҳ!';

  @override
  String get feedTitle => 'Лентаи фармоишҳо';

  @override
  String get noFeedOrders => 'Фармоиши мувофиқ нест';

  @override
  String get filterCategory => 'Категория';

  @override
  String get bidAction => 'Посух додан';

  @override
  String get bidTitle => 'Посух ба фармоиш';

  @override
  String bidCostNotice(String amount) {
    return 'Барои посух $amount сомонӣ хориҷ мешавад';
  }

  @override
  String get bidPriceLabel => 'Нархи шумо, сомонӣ';

  @override
  String get bidMessageLabel => 'Шарҳ ба мизоҷ';

  @override
  String get bidMessageHint => 'Кай омада метавонед, ба нарх чӣ дохил аст…';

  @override
  String get bidMessageRequired => 'Ба мизоҷ шарҳ нависед';

  @override
  String get bidSubmit => 'Фиристодани посух';

  @override
  String get bidSent => 'Посух фиристода шуд!';

  @override
  String get insufficientBalanceTitle => 'Маблағ кофӣ нест';

  @override
  String get insufficientBalanceMessage =>
      'Барои посух додан ҳамёнро пур кунед.';

  @override
  String get topupAction => 'Пур кардан';

  @override
  String get myBidsTitle => 'Посухҳои ман';

  @override
  String get noBids => 'Шумо ҳоло ба фармоишҳо посух надодаед';

  @override
  String get bidStatusSent => 'Фиристодашуда';

  @override
  String get bidStatusViewed => 'Дидашуда';

  @override
  String get bidStatusContactsExchanged => 'Тамосҳо кушода';

  @override
  String get bidStatusAccepted => 'Қабулшуда';

  @override
  String get bidStatusRejected => 'Радшуда';

  @override
  String get bidStatusRefunded => 'Баргардонидан';

  @override
  String bidPaid(String amount) {
    return 'Хориҷ шуд: $amount с.';
  }

  @override
  String get walletTitle => 'Ҳамён';

  @override
  String get realBalance => 'Ҳисоби асосӣ';

  @override
  String get bonusBalance => 'Ҳисоби бонусӣ';

  @override
  String get bonusFirstNotice => 'Ҳисоби бонусӣ аввал хориҷ мешавад';

  @override
  String get transactionsTitle => 'Таърихи амалиётҳо';

  @override
  String get noTransactions => 'Ҳоло амалиёт нест';

  @override
  String get txTopup => 'Пуркунӣ';

  @override
  String get txBidCharge => 'Пардохти посух';

  @override
  String get txBidRefund => 'Баргардонидани посух';

  @override
  String get txVipBoost => 'Пешбурди VIP';

  @override
  String get txSubscription => 'Обуна';

  @override
  String get topupTitle => 'Пуркунии ҳисоб';

  @override
  String get topupAmountLabel => 'Маблағ, сомонӣ (ҳадди ақал 10)';

  @override
  String get topupProviderLabel => 'Тарзи пардохт';

  @override
  String get providerSmartpay => 'Smartpay';

  @override
  String get providerAlif => 'Alif Business';

  @override
  String get providerDcnext => 'DC Next';

  @override
  String get providerEskhata => 'Эсхата';

  @override
  String get topupPay => 'Гузаштан ба пардохт';

  @override
  String get topupDemoNotice =>
      'Пардохт ҳангоми оғози хизматрасонӣ пайдо мешавад. Ҳоло реҷаи намоишӣ.';

  @override
  String get topupMinAmount => 'Ҳадди ақали маблағ — 10 сомонӣ';

  @override
  String get topupUnsafeUrl =>
      'Пайванди пардохт аз хизматрасонии бонкӣ нест. Пуркунӣ кушода нашуд.';

  @override
  String get topupLinkOpenFailed => 'Пайванди пардохт кушода нашуд';

  @override
  String get specialistFeedLockedTitle => 'Аввал санҷидро гузаред';

  @override
  String get specialistFeedLockedMessage =>
      'Лентаи фармоишҳо баъди тафтиши шиноснома аз ҷониби модератор мешавад. Акси шиноснома ва селфиро бор кун.';

  @override
  String get specialistFeedLockedCta => 'Санҷиди шиноснома';

  @override
  String get verificationTitle => 'Санҷиш';

  @override
  String get verificationIntro =>
      'Акси шиносномаи ҶТ ва селфи бо шиноснамаро бор кунед. Аксҳоро танҳо модератор мебинад, мизоҷон нишони «Санҷида шуд» мегиранд.';

  @override
  String get verificationStatusNone => 'Фиристода нашуда';

  @override
  String get verificationStatusPending => 'Дар санҷиш';

  @override
  String get verificationStatusApproved => 'Санҷида шуд';

  @override
  String get verificationStatusRejected => 'Рад шуд';

  @override
  String rejectionReason(String reason) {
    return 'Сабаб: $reason';
  }

  @override
  String get passportPhoto => 'Акси шиноснома';

  @override
  String get selfiePhoto => 'Селфи бо шиноснома';

  @override
  String get pickFromGallery => 'Аз галерея';

  @override
  String get takePhoto => 'Бо камера гирифтан';

  @override
  String get submitVerification => 'Ба санҷиш фиристодан';

  @override
  String get verificationSubmitted => 'Ҳуҷҷатҳо ба санҷиш фиристода шуданд';

  @override
  String get attachBothPhotos => 'Ҳарду аксро замима кунед';

  @override
  String get chatsTitle => 'Чатҳо';

  @override
  String get noChats => 'Ҳоло чат нест';

  @override
  String get messageHint => 'Паём…';

  @override
  String get attachPhoto => 'Илова кардани акс';

  @override
  String get photoMessage => 'Акс';

  @override
  String unreadCount(int count) {
    return '$count нав';
  }

  @override
  String get profileTitle => 'Профил';

  @override
  String get specialistProfileTitle => 'Анкетаи усто';

  @override
  String get roleClient => 'Ман фармоишгар';

  @override
  String get roleSpecialist => 'Ман мутахассис';

  @override
  String get switchRoleTitle => 'Реҷаи кор';

  @override
  String get becomeSpecialistPromo =>
      'Усто шавед ва ба фармоишҳои шаҳри худ посух диҳед';

  @override
  String get editName => 'Тағйири ном';

  @override
  String get editProfile => 'Таҳрири анкета';

  @override
  String get settingsTitle => 'Танзимот';

  @override
  String get languageSetting => 'Забон';

  @override
  String get themeSetting => 'Мавзӯъ';

  @override
  String get themeLight => 'Равшан';

  @override
  String get themeDark => 'Торик';

  @override
  String get themeSystem => 'Мисли система';

  @override
  String get deleteAccount => 'Нест кардани ҳисоб';

  @override
  String get deleteAccountConfirm =>
      'Ҳисоб ва маълумоти шахсӣ бебозгашт нест карда мешаванд. Идома диҳем?';

  @override
  String get accountDeleted => 'Ҳисоб нест шуд';

  @override
  String get nameLabel => 'Ном';

  @override
  String get bioLabel => 'Дар бораи худ';

  @override
  String get experienceLabel => 'Таҷриба, сол';

  @override
  String get radiusLabel => 'Радиуси сафар, км';

  @override
  String get baseLocationLabel => 'Нуқтаи рафтан';

  @override
  String get baseLocationHint =>
      'Аз рӯи он фармоишҳои наздик шуморо дар радиус меёбанд';

  @override
  String get baseLocationUnset =>
      'Муайян нест — ба интихоби масофа дохил намешавед';

  @override
  String get baseLocationCityCenter => 'Маркази шаҳр';

  @override
  String get baseLocationNoCity => 'Аввал шаҳрро интихоб кунед';

  @override
  String get baseLocationNoCenter => 'Ин шаҳр координатаи марказ надорад';

  @override
  String get availabilityLabel => 'Фармоиш қабул мекунам';

  @override
  String get cityLabel => 'Шаҳр';

  @override
  String get myServices => 'Хизматрасониҳои ман';

  @override
  String get addService => 'Иловаи хизматрасонӣ';

  @override
  String get deleteService => 'Нест кардани хизматрасонӣ';

  @override
  String get serviceCategory => 'Категория';

  @override
  String get servicePriceFrom => 'Нарх аз, сомонӣ';

  @override
  String get priceUnitProject => 'барои кор';

  @override
  String get priceUnitHour => 'дар як соат';

  @override
  String get priceUnitM2 => 'барои м²';

  @override
  String get priceUnitItem => 'барои дона';

  @override
  String get myPortfolio => 'Портфолиои ман';

  @override
  String get profileSaved => 'Анкета нигоҳ дошта шуд';

  @override
  String get guestProfileTitle => 'Шумо дар реҷаи меҳмон ҳастед';

  @override
  String get guestProfileMessage =>
      'Ворид шавед, то фармоиш эҷод кунед, посух диҳед ва бо устоҳо суҳбат кунед.';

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
  String get reportSubmitted =>
      'Шикоят фиристода шуд. Модератор онро месанҷад.';

  @override
  String get errorNetwork => 'Бо сервер пайваст нест';

  @override
  String get errorInsufficientBalance => 'Маблағ дар ҳисоб кофӣ нест';

  @override
  String get errorRateLimit =>
      'Дархостҳо аз ҳад зиёд. Як дақиқа интизор шавед.';

  @override
  String errorRateLimitMinutes(int minutes) {
    return 'Дархостҳо аз ҳад зиёд. Пас аз $minutes дақиқа такрор кунед.';
  }

  @override
  String errorRateLimitHours(int hours) {
    return 'Маҳдудияти дархостҳо тамом шуд. Пас аз $hours соат такрор кунед.';
  }

  @override
  String get errorValidation => 'Маълумоти воридшударо санҷед';

  @override
  String get errorNotFound => 'Ёфт нашуд';

  @override
  String get errorUnauthorized => 'Сессия ба охир расид. Аз нав ворид шавед.';

  @override
  String get errorUnknown => 'Хатогии номаълум';

  @override
  String get errorForbidden => 'Дастгирии рад шудааст';

  @override
  String get errorConflict => 'Амал иҷро шудааст. Экранро нав кун.';

  @override
  String errorRequestId(Object code) {
    return 'Рақами дархоста: $code';
  }

  @override
  String ordersFeedCardClient(String name) {
    return 'Фармоишгар: $name';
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
}
