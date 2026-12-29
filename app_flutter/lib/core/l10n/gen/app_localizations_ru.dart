// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppL10nRu extends AppL10n {
  AppL10nRu([String locale = 'ru']) : super(locale);

  @override
  String get appName => 'Profi TJ';

  @override
  String get retry => 'Повторить';

  @override
  String get loadMore => 'Показать ещё';

  @override
  String get errorTitle => 'Что-то пошло не так';

  @override
  String get cancel => 'Отмена';

  @override
  String get save => 'Сохранить';

  @override
  String get next => 'Далее';

  @override
  String get back => 'Назад';

  @override
  String get close => 'Закрыть';

  @override
  String get confirm => 'Подтвердить';

  @override
  String get delete => 'Удалить';

  @override
  String get add => 'Добавить';

  @override
  String get send => 'Отправить';

  @override
  String get loading => 'Загрузка…';

  @override
  String get loginRequiredTitle => 'Нужен вход';

  @override
  String get loginRequiredMessage =>
      'Войдите по номеру телефона, чтобы продолжить.';

  @override
  String get loginAction => 'Войти';

  @override
  String get logout => 'Выйти';

  @override
  String priceFrom(String amount) {
    return 'от $amount сомони';
  }

  @override
  String amountTjs(String amount) {
    return '$amount сомони';
  }

  @override
  String get onboardingTitle => 'Найдите проверенного усто рядом';

  @override
  String get onboardingSubtitle =>
      'Сантехники, электрики, уборка, репетиторы в вашем городе. Мастера со знаком «Проверено» указали нам свои соцсети.';

  @override
  String get chooseLanguage => 'Выберите язык';

  @override
  String get languageRu => 'Русский';

  @override
  String get languageTg => 'Тоҷикӣ';

  @override
  String get continueGuest => 'Продолжить без входа';

  @override
  String get authTitle => 'Вход по телефону';

  @override
  String get phoneLabel => 'Номер телефона';

  @override
  String get phoneHint => '+992 XX XXX XX XX';

  @override
  String get phoneInvalid => 'Введите номер полностью: +992 и 9 цифр';

  @override
  String get sendCode => 'Получить код';

  @override
  String get otpTitle => 'Введите код из 4 цифр';

  @override
  String otpSentTo(String phone) {
    return 'Код отправлен на $phone';
  }

  @override
  String get otpInvalid => 'Неверный код';

  @override
  String get otpExpired => 'Код истёк. Запросите новый.';

  @override
  String get verifyCode => 'Войти';

  @override
  String resendCode(int seconds) {
    return 'Новый код — через $seconds сек.';
  }

  @override
  String get resendCodeNow => 'Отправить код ещё раз';

  @override
  String resendCodeIn(String time) {
    return 'Новый код — через $time';
  }

  @override
  String get authChannelTelegram => 'Ищите код в приложении Telegram';

  @override
  String get authChannelSms => 'Ищите код в SMS';

  @override
  String get authHeroTagline => 'Мастера для дома и учёбы — рядом с вами';

  @override
  String get authPhoneSubtitle =>
      'Введите номер — пришлём код подтверждения в Telegram или по SMS.';

  @override
  String get authPrivacyNotice =>
      'Получая код, вы соглашаетесь с политикой конфиденциальности';

  @override
  String get authBenefitNoPrepay => 'Без предоплаты';

  @override
  String get authBenefitFast => 'Заказ — бесплатно';

  @override
  String get changeNumber => 'Изменить номер';

  @override
  String get tabSearch => 'Поиск';

  @override
  String get tabMyOrders => 'Мои заказы';

  @override
  String get tabChats => 'Чаты';

  @override
  String get tabProfile => 'Профиль';

  @override
  String get tabFeed => 'Лента заказов';

  @override
  String get tabMyBids => 'Мои отклики';

  @override
  String get searchHint => 'Какая услуга нужна?';

  @override
  String get searchNothingFound =>
      'Такой услуги не нашли. Попробуйте другое слово';

  @override
  String get searchClear => 'Очистить';

  @override
  String get createOrder => 'Создать заказ';

  @override
  String get createOrderHint =>
      'Опишите, что нужно сделать, — мастера откликнутся сами. Для вас это бесплатно';

  @override
  String get specialistsTitle => 'Мастера';

  @override
  String get filterCity => 'Город';

  @override
  String get filterDistrict => 'Район';

  @override
  String get filterAll => 'Все';

  @override
  String get applyFilters => 'Применить';

  @override
  String get noSpecialists => 'По этой услуге пока нет мастеров';

  @override
  String get noSpecialistsInCity =>
      'В этом городе пока нет мастеров по этой услуге';

  @override
  String get showAllCities => 'Показать все города';

  @override
  String get passportVerified => 'Проверено';

  @override
  String ratingLabel(String rating) {
    return 'Рейтинг $rating из 5';
  }

  @override
  String reviewsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count отзыва',
      many: '$count отзывов',
      few: '$count отзыва',
      one: '$count отзыв',
      zero: 'Нет отзывов',
    );
    return '$_temp0';
  }

  @override
  String experienceYears(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'Опыт $years года',
      many: 'Опыт $years лет',
      few: 'Опыт $years года',
      one: 'Опыт $years год',
      zero: 'Опыт не указан',
    );
    return '$_temp0';
  }

  @override
  String get aboutSpecialist => 'О мастере';

  @override
  String get servicesTitle => 'Услуги и цены';

  @override
  String get portfolioTitle => 'Фото работ';

  @override
  String get reviewsTitle => 'Отзывы';

  @override
  String get noReviews => 'Отзывов пока нет';

  @override
  String get writeMessage => 'Написать';

  @override
  String get callAction => 'Позвонить';

  @override
  String get callFailed => 'Не удалось открыть номер';

  @override
  String get reportAction => 'Пожаловаться';

  @override
  String get specialistOrderHint =>
      'Создайте заказ бесплатно, и мастера откликнутся сами. Или напишите этому мастеру: чат оплачивается один раз.';

  @override
  String get chatOpensAfterBid =>
      'Написать можно, когда мастер откликнется на ваш заказ';

  @override
  String get availableNow => 'Принимает заказы';

  @override
  String get notAvailable => 'Не принимает заказы';

  @override
  String completedOrders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выполнено $count заказа',
      many: 'Выполнено $count заказов',
      few: 'Выполнено $count заказа',
      one: 'Выполнен $count заказ',
      zero: 'Выполненных заказов пока нет',
    );
    return '$_temp0';
  }

  @override
  String get newOrderTitle => 'Новый заказ';

  @override
  String get stepCategory => 'Услуга';

  @override
  String get stepDetails => 'Описание';

  @override
  String get stepPlaceTime => 'Место и время';

  @override
  String stepProgress(int index, int total, String title) {
    return 'Шаг $index из $total: $title';
  }

  @override
  String get orderTitleLabel => 'Что нужно сделать';

  @override
  String get orderTitleHint => 'Например: починить кран';

  @override
  String get orderDescriptionLabel => 'Подробности';

  @override
  String get orderDescriptionHint =>
      'Что случилось, размеры, нужны ли материалы…';

  @override
  String get orderCategoryRequired => 'Выберите услугу';

  @override
  String get orderTitleRequired => 'Напишите, что нужно сделать';

  @override
  String get orderDescriptionRequired => 'Напишите подробности';

  @override
  String get orderCityRequired => 'Выберите город';

  @override
  String get addPhotos => 'Фото (необязательно)';

  @override
  String get addPhoto => 'Добавить фото';

  @override
  String get deletePhoto => 'Удалить фото';

  @override
  String get photosLimit =>
      'До 5 фото. Мастер увидит их, когда вы откроете ему контакты';

  @override
  String get photoCompressed => 'Уменьшаем фото, чтобы заказ ушёл быстрее';

  @override
  String get photosUnavailable =>
      'Часть фото больше не найдена на телефоне. Удалите их и добавьте заново';

  @override
  String openPhoto(int index, int total) {
    return 'Открыть фото $index из $total';
  }

  @override
  String photoPosition(int index, int total) {
    return 'Фото $index из $total';
  }

  @override
  String get photoLoadFailed => 'Фото не загрузилось';

  @override
  String get addressLabel => 'Адрес (необязательно)';

  @override
  String get addressHint => 'Улица или ориентир';

  @override
  String get addressNotice =>
      'Адрес увидят все мастера. Номер квартиры сообщите позже, в чате';

  @override
  String get desiredDateLabel => 'Желаемая дата';

  @override
  String get pickDate => 'Выбрать дату';

  @override
  String get clearDate => 'Убрать дату';

  @override
  String get orderDatePast => 'Эта дата уже прошла — выберите другую';

  @override
  String get urgencyLabel => 'Когда нужно';

  @override
  String get urgencyUrgent => 'Срочно';

  @override
  String get urgencyToday => 'Сегодня';

  @override
  String get urgencyFlexible => 'Не срочно';

  @override
  String get budgetLabel => 'Бюджет, сомони (необязательно)';

  @override
  String get budgetHint => 'Например, 300';

  @override
  String get orderBudgetInvalid => 'Введите сумму цифрами, например 300';

  @override
  String get publishOrder => 'Опубликовать заказ';

  @override
  String get publishRequiresAuth =>
      'Чтобы опубликовать заказ, войдите. Всё, что вы заполнили, сохранится';

  @override
  String get publishAfterLogin => 'Вы вошли. Нажмите «Опубликовать заказ»';

  @override
  String get orderPublished =>
      'Заказ опубликован! Отклики мастеров появятся на этом экране';

  @override
  String get orderPageTitle => 'Заказ';

  @override
  String get orderGone => 'Заказ удалён или больше недоступен';

  @override
  String get myOrdersTitle => 'Мои заказы';

  @override
  String get noOrders => 'У вас пока нет заказов';

  @override
  String get orderStatusPublished => 'Опубликован';

  @override
  String get orderStatusInProgress => 'В работе';

  @override
  String get orderStatusCompleted => 'Завершён';

  @override
  String get orderStatusCancelled => 'Отменён';

  @override
  String bidsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count отклика',
      many: '$count откликов',
      few: '$count отклика',
      one: '$count отклик',
    );
    return '$_temp0';
  }

  @override
  String get orderBidsTitle => 'Отклики мастеров';

  @override
  String get noBidsYet =>
      'Откликов пока нет. Мастера уже видят ваш заказ. Потяните экран вниз, чтобы обновить';

  @override
  String get noBidsClosed => 'На этот заказ никто не откликнулся';

  @override
  String get chooseSpecialist => 'Выбрать мастера';

  @override
  String chooseSpecialistConfirm(String name) {
    return 'Выбрать мастера $name? Вы увидите телефоны друг друга, а остальные отклики закроются. Для вас это бесплатно.';
  }

  @override
  String get openProfile => 'Открыть анкету';

  @override
  String get cancelOrder => 'Отменить заказ';

  @override
  String get cancelOrderConfirm =>
      'Мастера больше не увидят этот заказ. Вернуть его нельзя, но можно создать новый. Для вас это бесплатно.';

  @override
  String get cancelOrderInProgressConfirm =>
      'Мастер уже выбран для этого заказа. Всё равно отменить заказ?';

  @override
  String get orderCancelled => 'Заказ отменён';

  @override
  String get specialistChosen =>
      'Мастер выбран! Теперь можно позвонить или написать ему';

  @override
  String get openContactsAction => 'Открыть контакты';

  @override
  String get openContactsHint =>
      'Вы и мастер увидите телефоны друг друга. Для вас это бесплатно';

  @override
  String get contactsOpened => 'Контакты открыты — телефон мастера доступен';

  @override
  String proposedPrice(String amount) {
    return 'Цена: $amount сомони';
  }

  @override
  String budgetTjs(String amount) {
    return 'Бюджет: $amount сомони';
  }

  @override
  String get budgetNegotiable => 'Цена договорная';

  @override
  String get completeOrder => 'Завершить заказ';

  @override
  String get completeOrderConfirm =>
      'Работа выполнена? Оцените мастера: без оценки заказ не завершить. Вернуть его в работу потом нельзя.';

  @override
  String get orderCompleted => 'Заказ завершён';

  @override
  String get leaveReview => 'Оставить отзыв';

  @override
  String get reviewRating => 'Оценка';

  @override
  String reviewRatingValue(int rating) {
    return '$rating из 5';
  }

  @override
  String get reviewComment => 'Комментарий';

  @override
  String get reviewSubmitted => 'Спасибо за отзыв!';

  @override
  String get feedTitle => 'Лента заказов';

  @override
  String get noFeedOrdersHint =>
      'Пока нет заказов по вашим услугам. Здесь появляются только заказы на услуги из вашей анкеты.';

  @override
  String get noFeedOrdersFiltered => 'По этим фильтрам заказов нет';

  @override
  String get resetFilters => 'Сбросить фильтры';

  @override
  String get checkMyServices => 'Проверить мои услуги';

  @override
  String get refresh => 'Обновить';

  @override
  String get filterCategory => 'Услуга';

  @override
  String get bidAction => 'Откликнуться';

  @override
  String get bidAlreadySent => 'Вы уже откликнулись на этот заказ';

  @override
  String get bidTitle => 'Отклик на заказ';

  @override
  String get bidPriceLabel => 'Ваша цена, сомони';

  @override
  String get bidPriceInvalid => 'Введите цену числом или оставьте поле пустым';

  @override
  String get bidMessageLabel => 'Сообщение клиенту';

  @override
  String get bidMessageHint => 'Когда сможете приехать, что входит в цену…';

  @override
  String get bidMessageRequired => 'Напишите сообщение клиенту';

  @override
  String get bidSubmit => 'Отправить отклик';

  @override
  String get bidSent => 'Отклик отправлен!';

  @override
  String get myBidsTitle => 'Мои отклики';

  @override
  String get noBids => 'Вы ещё не откликались на заказы';

  @override
  String get openFeedAction => 'Открыть ленту заказов';

  @override
  String get bidStatusSent => 'Отправлен';

  @override
  String get bidStatusViewed => 'Просмотрен';

  @override
  String get bidStatusContactsExchanged => 'Контакты открыты';

  @override
  String get bidStatusAccepted => 'Принят';

  @override
  String get bidStatusRejected => 'Отклонён';

  @override
  String get bidStatusRefunded => 'Деньги возвращены';

  @override
  String get bidHintSent => 'Клиент ещё не смотрел отклик';

  @override
  String get bidHintViewed => 'Клиент посмотрел отклик, решения пока нет';

  @override
  String get bidHintContacts =>
      'Клиент открыл контакты. Его телефон — в заказе';

  @override
  String get bidHintAccepted => 'Клиент выбрал вас. Его телефон — в заказе';

  @override
  String get providerSmartpay => 'Smartpay';

  @override
  String get providerAlif => 'Alif Business';

  @override
  String get providerDcnext => 'DC Next';

  @override
  String get providerEskhata => 'Эсхата';

  @override
  String get verificationTitle => 'Знак «Проверено»';

  @override
  String get verificationIntro =>
      'Укажите Instagram или Telegram, хотя бы одно: в вашей анкете появится знак «Проверено».';

  @override
  String get verificationPrivacy =>
      'Можно вставить имя или ссылку на профиль. Их видит только администрация, клиенты не видят.';

  @override
  String get verificationOff => 'Знака «Проверено» пока нет';

  @override
  String get verificationRevoked => 'Администратор снял знак «Проверено»';

  @override
  String get verificationRevokedHint =>
      'Вернуть знак может только администратор.';

  @override
  String get socialsRequired => 'Укажите Instagram или Telegram';

  @override
  String get socialsSaved => 'Ссылки сохранены';

  @override
  String get skip => 'Пропустить';

  @override
  String get continueAction => 'Продолжить';

  @override
  String rejectionReason(String reason) {
    return 'Причина: $reason';
  }

  @override
  String get verificationHintApproved =>
      'Клиенты видят в вашей анкете знак «Проверено».';

  @override
  String get cameraAccessDenied =>
      'Нет доступа к камере. Разрешите его в настройках телефона.';

  @override
  String get photoAccessDenied =>
      'Нет доступа к фото. Разрешите его в настройках телефона.';

  @override
  String get photosLost =>
      'Фото больше нет в памяти телефона. Добавьте их заново.';

  @override
  String get chatsTitle => 'Чаты';

  @override
  String get noChats => 'Чатов пока нет. Чат появляется после отклика на заказ';

  @override
  String get chatEmpty => 'Сообщений пока нет. Напишите первым.';

  @override
  String get messageHint => 'Сообщение…';

  @override
  String get chatMine => 'Вы';

  @override
  String get attachPhoto => 'Прикрепить фото';

  @override
  String get photoMessage => 'Фото';

  @override
  String get photoSending => 'Отправляем фото…';

  @override
  String get photoNotSent => 'Фото не отправлено';

  @override
  String unreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count новых сообщения',
      many: '$count новых сообщений',
      few: '$count новых сообщения',
      one: '$count новое сообщение',
    );
    return '$_temp0';
  }

  @override
  String get chatsUnread => 'есть новые сообщения';

  @override
  String get notificationsTitle => 'Уведомления';

  @override
  String notificationsBell(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Уведомления, $count непрочитанных',
      one: 'Уведомления, $count непрочитанное',
      zero: 'Уведомления',
    );
    return '$_temp0';
  }

  @override
  String get notificationsReadAll => 'Прочитать все';

  @override
  String get notificationNew => 'Новое';

  @override
  String get notificationsEmptyClient =>
      'Здесь появятся отклики мастеров и новости по вашим заказам.';

  @override
  String get notificationsEmptySpecialist =>
      'Здесь мы сообщим, что клиент выбрал вас или открыл контакты, а анкета или оплата проверены.';

  @override
  String get notificationForSpecialistTitle => 'Уведомление для мастера';

  @override
  String get notificationForSpecialistMessage =>
      'Сейчас вы в режиме заказчика. Перейти в режим мастера и открыть его?';

  @override
  String get notificationForClientTitle => 'Уведомление для заказчика';

  @override
  String get notificationForClientMessage =>
      'Сейчас вы в режиме мастера. Перейти в режим заказчика и открыть его?';

  @override
  String get notificationSwitchRole => 'Перейти';

  @override
  String get dateToday => 'Сегодня';

  @override
  String get dateYesterday => 'Вчера';

  @override
  String get profileTitle => 'Профиль';

  @override
  String get specialistProfileTitle => 'Анкета мастера';

  @override
  String get roleClient => 'Я заказчик';

  @override
  String get roleSpecialist => 'Я специалист';

  @override
  String get switchRoleTitle => 'Кто вы';

  @override
  String get roleSpecialistOn =>
      'Теперь вы мастер. Заказы — на первой вкладке, услуги и цены — в анкете ниже';

  @override
  String becomeSpecialistPromo(String role) {
    return 'Умеете чинить, убирать или учить? Выберите «$role» выше и находите заказы. Отклик платный, цену видно заранее';
  }

  @override
  String get editName => 'Изменить имя';

  @override
  String get editProfile => 'Услуги, цены, фото работ';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get languageSetting => 'Язык';

  @override
  String get themeSetting => 'Оформление';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get themeSystem => 'Авто';

  @override
  String get deleteAccount => 'Удалить аккаунт';

  @override
  String get deleteAccountConfirm =>
      'Телефон, имя, ссылки на Instagram и Telegram удалятся, сообщения и отклики сотрутся, активные заказы отменятся. Оставшиеся отклики пропадут. Вернуть аккаунт нельзя.';

  @override
  String get accountDeleted => 'Аккаунт удалён';

  @override
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String get linkOpenFailed => 'Не удалось открыть ссылку';

  @override
  String get nameLabel => 'Имя';

  @override
  String get nameInvalid => 'Введите имя: от 2 букв, без номера телефона';

  @override
  String get bioLabel => 'О себе';

  @override
  String get experienceLabel => 'Опыт, лет';

  @override
  String get radiusLabel => 'Как далеко выезжаете, км';

  @override
  String get baseLocationLabel => 'Откуда выезжаете';

  @override
  String get baseLocationHint => 'От этого места считаем расстояние до заказа';

  @override
  String get baseLocationSet => 'Место указано';

  @override
  String baseLocationAtCity(String city) {
    return 'Центр города: $city';
  }

  @override
  String get baseLocationUnset =>
      'Не указано. Подобрать заказы рядом мы не сможем';

  @override
  String get baseLocationCityCenter => 'Взять центр города';

  @override
  String get baseLocationNoCity => 'Сначала выберите город';

  @override
  String get baseLocationNoCenter => 'Для этого города центр пока не задан';

  @override
  String get availabilityLabel => 'Принимаю заказы';

  @override
  String get availabilityHint =>
      'Выключите, если сейчас заняты: клиенты увидят «Не принимает заказы»';

  @override
  String get cityLabel => 'Город';

  @override
  String get myServices => 'Мои услуги';

  @override
  String get noServicesHint =>
      'Услуг пока нет. Добавьте хотя бы одну: без услуг заказы в ленту не приходят.';

  @override
  String get allServicesAdded => 'Все услуги уже добавлены';

  @override
  String get serviceCategoryOff => 'Услуга отключена';

  @override
  String get addService => 'Добавить услугу';

  @override
  String get deleteService => 'Удалить услугу';

  @override
  String deleteServiceConfirm(String name) {
    return 'Удалить услугу «$name»? Заказы на неё перестанут приходить в ленту.';
  }

  @override
  String get serviceCategory => 'Услуга';

  @override
  String get servicePriceFrom => 'Цена от, сомони';

  @override
  String get servicePriceInvalid => 'Укажите цену цифрами, больше нуля';

  @override
  String get servicePriceUnit => 'За что цена';

  @override
  String get priceUnitProject => 'за работу';

  @override
  String get priceUnitHour => 'в час';

  @override
  String get priceUnitM2 => 'за м²';

  @override
  String get priceUnitItem => 'за штуку';

  @override
  String get myPortfolio => 'Фото моих работ';

  @override
  String get noPortfolioHint =>
      'Добавьте фото своих работ: по ним клиенты выбирают мастера.';

  @override
  String get portfolioLimit =>
      'Уже 10 фото. Удалите одно, чтобы добавить новое.';

  @override
  String get deletePhotoConfirm => 'Удалить это фото из анкеты?';

  @override
  String get profileSaved => 'Анкета сохранена';

  @override
  String get profileUnsavedTitle => 'Анкета не сохранена';

  @override
  String get profileUnsavedMessage => 'Если выйти сейчас, изменения пропадут.';

  @override
  String get profileUnsavedStay => 'Остаться';

  @override
  String get profileUnsavedLeave => 'Выйти без сохранения';

  @override
  String numberRange(int min, int max) {
    return 'Число от $min до $max';
  }

  @override
  String get guestProfileTitle => 'Вы ещё не вошли';

  @override
  String get guestProfileMessage =>
      'Войдите по номеру телефона, чтобы публиковать заказы и писать мастерам. Пароль не нужен.';

  @override
  String get reportTitle => 'Пожаловаться';

  @override
  String get reportReasonLabel => 'Причина';

  @override
  String get reportReasonSpam => 'Спам';

  @override
  String get reportReasonFraud => 'Мошенничество';

  @override
  String get reportReasonAbuse => 'Оскорбления';

  @override
  String get reportReasonOther => 'Другое';

  @override
  String get reportCommentLabel => 'Комментарий (необязательно)';

  @override
  String get reportSubmit => 'Отправить жалобу';

  @override
  String get reportSubmitted => 'Жалоба отправлена. Мы её проверим.';

  @override
  String get errorNetwork => 'Нет связи. Проверьте интернет';

  @override
  String get errorRateLimit => 'Слишком много попыток. Подождите минуту.';

  @override
  String errorRateLimitMinutes(int minutes) {
    return 'Слишком много попыток. Повторите через $minutes мин.';
  }

  @override
  String errorRateLimitHours(int hours) {
    return 'Слишком много попыток. Повторите через $hours ч.';
  }

  @override
  String get errorValidation => 'Проверьте введённые данные';

  @override
  String get errorNotFound => 'Здесь ничего нет. Возможно, это уже удалили';

  @override
  String get errorUnauthorized => 'Вход больше не действует. Войдите снова.';

  @override
  String get errorUnknown => 'Не получилось. Попробуйте ещё раз';

  @override
  String get errorServer =>
      'Сервис временно не отвечает. Попробуйте чуть позже.';

  @override
  String get errorOtpUnavailable =>
      'Сейчас не можем отправить код, вход временно недоступен. Попробуйте позже. Каталог и мастера доступны без входа.';

  @override
  String get errorForbidden => 'Это действие вам недоступно';

  @override
  String get errorAccountBlocked => 'Аккаунт заблокирован.';

  @override
  String get errorPhotoPick =>
      'Не удалось открыть фото. Проверьте доступ к камере и галерее.';

  @override
  String actionNotDone(String action, String reason) {
    return 'Не получилось: «$action». $reason';
  }

  @override
  String get errorConflict => 'Это уже сделано. Обновите экран.';

  @override
  String errorRequestId(Object code) {
    return 'Код запроса: $code';
  }

  @override
  String ordersFeedCardClient(String name) {
    return 'Клиент: $name';
  }

  @override
  String distanceKm(String km) {
    return '$km км';
  }

  @override
  String get splashPlumbing => 'Сантехники';

  @override
  String get splashElectric => 'Электрики';

  @override
  String get splashCleaning => 'Уборка';

  @override
  String get splashTutors => 'Репетиторы';

  @override
  String get splashAppliances => 'Бытовая техника';

  @override
  String get splashRepair => 'Мелкий ремонт';

  @override
  String get tabResponses => 'Отклики';

  @override
  String get errorPaymentRequired => 'Сначала нужна оплата';

  @override
  String get responsesTitle => 'Отклики';

  @override
  String get responsesHint =>
      'Один заказ стоит один отклик. Чат и контакты после отклика бесплатные.';

  @override
  String get plansTitle => 'Пакеты откликов';

  @override
  String get buyPlan => 'Купить';

  @override
  String get openPlans => 'Посмотреть пакеты';

  @override
  String get paymentsUnavailable =>
      'Оплата временно недоступна. Попробуйте позже.';

  @override
  String get companyTitle => 'Тариф для компаний';

  @override
  String get companyHint =>
      'Отклики без лимита. Цена договорная: оставьте заявку, и мы позвоним.';

  @override
  String get companyRequest => 'Оставить заявку';

  @override
  String get companyComment => 'Название компании и чем занимаетесь';

  @override
  String get companySent => 'Заявка отправлена. Мы позвоним';

  @override
  String get purchasesTitle => 'Мои оплаты';

  @override
  String get purchaseChat => 'Чат с мастером';

  @override
  String get purchasePending => 'Ждёт подтверждения';

  @override
  String get purchasePaid => 'Оплачено';

  @override
  String get purchaseRejected => 'Отклонено';

  @override
  String get purchaseSent => 'Заявка создана. Переведите деньги по реквизитам';

  @override
  String get paymentTransferTitle => 'Переведите деньги по реквизитам';

  @override
  String get paymentTransferHint =>
      'Мы увидим перевод и подтвердим оплату. Придёт уведомление.';

  @override
  String get chatPaymentTitle => 'Написать мастеру';

  @override
  String get chatPaymentPending =>
      'Ждём ваш перевод. После подтверждения чат откроется.';

  @override
  String get noResponsesTitle => 'Отклики закончились';

  @override
  String get noResponsesMessage =>
      'Купите пакет, чтобы откликнуться. Текст отклика сохранится.';

  @override
  String get bidCostNotice =>
      'Спишется 1 отклик из пакета. Он не возвращается.';

  @override
  String get bidHintRejected =>
      'Клиент выбрал другого мастера. Отклик не возвращается';

  @override
  String get bidHintRefunded => 'Оплата за отклик возвращена';

  @override
  String responsesLeft(int count) {
    return 'Осталось откликов: $count';
  }

  @override
  String companyActive(String date) {
    return 'Тариф компании до $date';
  }

  @override
  String paymentTransferAmount(String amount) {
    return 'Переведите $amount сомони';
  }

  @override
  String chatPaymentIntro(String amount) {
    return 'Чтобы написать этому мастеру, заплатите $amount сомони один раз. Дальше переписка бесплатная.';
  }

  @override
  String chatPaymentAction(String amount) {
    return 'Оплатить $amount сомони';
  }

  @override
  String planTerms(int count, String amount) {
    return 'Откликов: $count. Цена: $amount сомони';
  }

  @override
  String get bidCostCompany =>
      'Тариф компании действует: отклик из пакета не спишется.';

  @override
  String get bidResponsesUnknown =>
      'Не удалось узнать, сколько откликов осталось. Повторите, чтобы отправить отклик.';

  @override
  String get chatPaymentPaid => 'Оплата подтверждена, чат открыт.';

  @override
  String get chatPaymentRejected => 'Прошлую оплату не подтвердили.';

  @override
  String get approvalPendingTitle => 'Анкета на проверке';

  @override
  String get approvalPendingHint =>
      'Когда её одобрят, клиенты увидят вас и вы сможете откликаться. Придёт уведомление.';

  @override
  String get approvalDeclinedTitle => 'Анкету не одобрили';

  @override
  String get approvalDeclinedHint =>
      'Исправьте анкету и сохраните её: мы проверим снова. До одобрения откликаться нельзя.';

  @override
  String approvalMissing(String items) {
    return 'Мы проверяем услуги, раздел «О себе» и фото работ. Ещё не заполнено: $items.';
  }

  @override
  String get packsUnavailable =>
      'Купить пакет сейчас нельзя: оплата временно недоступна. Попробуйте позже.';
}
