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
    return 'от $amount с.';
  }

  @override
  String amountTjs(String amount) {
    return '$amount с.';
  }

  @override
  String get onboardingTitle => 'Найдите проверенного усто рядом';

  @override
  String get onboardingSubtitle =>
      'Сантехники, электрики, клининг, репетиторы — мастера с проверенным паспортом в вашем городе.';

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
  String get phoneInvalid => 'Введите номер в формате +992XXXXXXXXX';

  @override
  String get sendCode => 'Получить код';

  @override
  String get otpTitle => 'Введите код';

  @override
  String otpSentTo(String phone) {
    return 'Код отправлен на $phone';
  }

  @override
  String get otpInvalid => 'Неверный код';

  @override
  String get otpExpired => 'Код истёк. Запросите новый.';

  @override
  String get verifyCode => 'Подтвердить';

  @override
  String resendCode(int seconds) {
    return 'Отправить код повторно через $seconds с';
  }

  @override
  String get resendCodeNow => 'Отправить код повторно';

  @override
  String resendCodeIn(String time) {
    return 'Отправить код повторно через $time';
  }

  @override
  String get authChannelTelegram => 'Код отправлен в Telegram';

  @override
  String get authChannelSms => 'Код отправлен по SMS';

  @override
  String get authHeroTagline =>
      'Мастера с проверенным паспортом — рядом с вами';

  @override
  String get authPhoneSubtitle =>
      'Введите номер — пришлём код подтверждения в Telegram или по SMS.';

  @override
  String get authPrivacyNotice =>
      'Получая код, вы соглашаетесь с политикой конфиденциальности';

  @override
  String get authBenefitNoPrepay => 'Без предоплаты';

  @override
  String get authBenefitFast => 'Отклик за минуты';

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
  String get tabWallet => 'Кошелёк';

  @override
  String get searchHint => 'Какая услуга нужна?';

  @override
  String get searchNothingFound => 'Ничего не найдено';

  @override
  String get searchClear => 'Очистить';

  @override
  String get createOrder => 'Создать заказ';

  @override
  String get createOrderHint => 'Опишите задачу — мастера откликнутся сами';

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
  String get noSpecialists => 'В этой категории пока нет мастеров';

  @override
  String get noSpecialistsInCity =>
      'В этом городе пока нет мастеров по этой услуге';

  @override
  String get showAllCities => 'Показать все города';

  @override
  String get passportVerified => 'Проверено';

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
    );
    return '$_temp0';
  }

  @override
  String get aboutSpecialist => 'О мастере';

  @override
  String get servicesTitle => 'Услуги и цены';

  @override
  String get portfolioTitle => 'Портфолио';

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
      'Чат откроется, когда мастер откликнется на ваш заказ, телефон — после обмена контактами';

  @override
  String get chatOpensAfterBid => 'Чат откроется после отклика';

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
    );
    return '$_temp0';
  }

  @override
  String get newOrderTitle => 'Новый заказ';

  @override
  String get stepCategory => 'Категория';

  @override
  String get stepDetails => 'Описание';

  @override
  String get stepPlaceTime => 'Место и время';

  @override
  String get orderTitleLabel => 'Заголовок';

  @override
  String get orderTitleHint => 'Например: установить кондиционер Gree 12';

  @override
  String get orderDescriptionLabel => 'Описание задачи';

  @override
  String get orderDescriptionHint => 'Что нужно сделать, детали, материалы…';

  @override
  String get orderCategoryRequired => 'Выберите услугу';

  @override
  String get orderTitleRequired => 'Напишите заголовок';

  @override
  String get orderDescriptionRequired => 'Опишите задачу';

  @override
  String get orderCityRequired => 'Выберите город';

  @override
  String get addPhotos => 'Добавить фото (до 5)';

  @override
  String get addPhoto => 'Добавить фото';

  @override
  String get deletePhoto => 'Удалить фото';

  @override
  String get photosLimit => 'Максимум 5 фото';

  @override
  String get photoCompressed => 'Фото сжимается до 300 КБ';

  @override
  String get photosUnavailable =>
      'Часть фото больше не найдена на телефоне. Удалите их и добавьте заново';

  @override
  String openPhoto(int index, int total) {
    return 'Открыть фото $index из $total';
  }

  @override
  String get photoLoadFailed => 'Фото не загрузилось';

  @override
  String get addressLabel => 'Адрес';

  @override
  String get addressHint => 'Улица, дом, квартира';

  @override
  String get desiredDateLabel => 'Желаемая дата';

  @override
  String get pickDate => 'Выбрать дату';

  @override
  String get clearDate => 'Убрать дату';

  @override
  String get orderDatePast => 'Эта дата уже прошла — выберите другую';

  @override
  String get urgencyLabel => 'Срочность';

  @override
  String get urgencyUrgent => 'Срочно';

  @override
  String get urgencyToday => 'Сегодня';

  @override
  String get urgencyFlexible => 'Гибкие сроки';

  @override
  String get budgetLabel => 'Бюджет, сомони';

  @override
  String get budgetHint => 'Например 300 (необязательно)';

  @override
  String get orderBudgetInvalid => 'Введите сумму цифрами, например 300';

  @override
  String get publishOrder => 'Опубликовать заказ';

  @override
  String get publishRequiresAuth => 'Для публикации нужен вход';

  @override
  String get publishAfterLogin => 'Вы вошли. Осталось опубликовать заказ';

  @override
  String get orderPublished => 'Заказ опубликован! Мастера скоро откликнутся.';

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
      'Откликов пока нет — мастера увидят ваш заказ в ленте';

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
      'Отменить заказ? Неотвеченные отклики будут возвращены мастерам.';

  @override
  String get cancelOrderInProgressConfirm =>
      'Мастер уже выбран для этого заказа. Всё равно отменить заказ?';

  @override
  String get orderCancelled => 'Заказ отменён';

  @override
  String get specialistChosen => 'Мастер выбран! Контакты открыты.';

  @override
  String get openContactsAction => 'Открыть контакты';

  @override
  String get openContactsHint =>
      'Вы и мастер увидите телефоны друг друга. Для вас это бесплатно';

  @override
  String get contactsOpened => 'Контакты открыты — телефон мастера доступен';

  @override
  String contactOpenCostNotice(String amount) {
    return 'Если клиент откроет контакты или выберет вас, с вашего баланса спишется $amount сомони';
  }

  @override
  String proposedPrice(String amount) {
    return 'Цена: $amount с.';
  }

  @override
  String budgetTjs(String amount) {
    return 'Бюджет: $amount с.';
  }

  @override
  String get budgetNegotiable => 'Бюджет: договорная';

  @override
  String get completeOrder => 'Завершить заказ';

  @override
  String get completeOrderConfirm =>
      'Работа выполнена? Вернуть завершённый заказ в работу нельзя.';

  @override
  String get orderCompleted => 'Заказ завершён';

  @override
  String get leaveReview => 'Оставить отзыв';

  @override
  String get reviewRating => 'Оценка';

  @override
  String get reviewComment => 'Комментарий';

  @override
  String get reviewSubmitted => 'Спасибо за отзыв!';

  @override
  String get feedTitle => 'Лента заказов';

  @override
  String get noFeedOrdersHint =>
      'Пока нет заказов по вашим услугам. В ленту попадают только заказы тех категорий, что есть в анкете.';

  @override
  String get noFeedOrdersFiltered => 'По этим фильтрам заказов нет';

  @override
  String get resetFilters => 'Сбросить фильтры';

  @override
  String get checkMyServices => 'Проверить мои услуги';

  @override
  String get refresh => 'Обновить';

  @override
  String get filterCategory => 'Категория';

  @override
  String get bidAction => 'Откликнуться';

  @override
  String bidActionWithPrice(String amount) {
    return 'Откликнуться за $amount с.';
  }

  @override
  String get bidAlreadySent => 'Вы уже откликнулись на этот заказ';

  @override
  String get bidTitle => 'Отклик на заказ';

  @override
  String bidCostNotice(String amount) {
    return 'Спишется $amount сомони за отклик';
  }

  @override
  String get bidCostUnknown =>
      'Не удалось узнать цену отклика. Закройте форму и обновите заказ: без цены отклик не отправится.';

  @override
  String get bidPriceLabel => 'Ваша цена, сомони';

  @override
  String get bidPriceInvalid => 'Введите цену числом или оставьте поле пустым';

  @override
  String get bidMessageLabel => 'Комментарий клиенту';

  @override
  String get bidMessageHint => 'Когда сможете приехать, что входит в цену…';

  @override
  String get bidMessageRequired => 'Напишите комментарий клиенту';

  @override
  String get bidSubmit => 'Отправить отклик';

  @override
  String get bidSent => 'Отклик отправлен!';

  @override
  String get insufficientBalanceTitle => 'Недостаточно средств';

  @override
  String insufficientBalanceForBid(String amount) {
    return 'Отклик стоит $amount сомони, на балансе меньше. Деньги не списаны, текст отклика сохранится.';
  }

  @override
  String get topupAction => 'Пополнить';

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
  String get bidStatusRefunded => 'Возврат';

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
  String bidHintRejected(String amount) {
    return 'Клиент выбрал другого мастера. $amount с. вернутся на баланс через 48 часов после отклика';
  }

  @override
  String bidHintRefunded(String amount) {
    return '$amount с. вернулись на ваш баланс';
  }

  @override
  String bidPaid(String amount) {
    return 'Списано: $amount с.';
  }

  @override
  String get walletTitle => 'Кошелёк';

  @override
  String get realBalance => 'Основной баланс';

  @override
  String get bonusBalance => 'Бонусный баланс';

  @override
  String get bonusFirstNotice => 'Бонусный баланс списывается первым';

  @override
  String get transactionsTitle => 'История операций';

  @override
  String get noTransactions => 'Операций пока нет';

  @override
  String get txTopup => 'Пополнение';

  @override
  String get txBidCharge => 'Оплата отклика';

  @override
  String get txContactOpen => 'Открытие контактов';

  @override
  String get txBidRefund => 'Возврат за отклик';

  @override
  String get txVipBoost => 'VIP-продвижение';

  @override
  String get txSubscription => 'Абонемент';

  @override
  String get topupTitle => 'Пополнение баланса';

  @override
  String get topupAmountLabel => 'Сумма, сомони (мин. 10)';

  @override
  String get topupProviderLabel => 'Способ оплаты';

  @override
  String get providerSmartpay => 'Smartpay';

  @override
  String get providerAlif => 'Alif Business';

  @override
  String get providerDcnext => 'DC Next';

  @override
  String get providerEskhata => 'Эсхата';

  @override
  String get topupPay => 'Перейти к оплате';

  @override
  String get topupDemoNotice =>
      'Оплата появится при запуске сервиса. Сейчас демо-режим.';

  @override
  String get topupMinAmount => 'Минимальная сумма — 10 сомони';

  @override
  String get topupUnavailableTitle => 'Пополнить пока нельзя';

  @override
  String get topupUnavailableMessage =>
      'Приём оплаты сейчас не работает. Деньги не списаны, счёт не создан. Попробуйте позже. Если на балансе есть средства, откликаться можно как обычно.';

  @override
  String get topupUnsafeUrl =>
      'Ссылка на оплату не от платёжного сервиса. Пополнение не открыто.';

  @override
  String get topupLinkOpenFailed => 'Не удалось открыть ссылку на оплату';

  @override
  String get specialistFeedLockedTitle => 'Сначала пройдите верификацию';

  @override
  String get specialistFeedLockedMessage =>
      'Лента заказов откроется после проверки паспорта модератором. Загрузите фото паспорта и селфи.';

  @override
  String get specialistFeedLockedCta => 'Пройти верификацию';

  @override
  String get verificationTitle => 'Проверка';

  @override
  String get verificationIntro =>
      'Загрузите фото паспорта РТ и селфи с паспортом. Фото видит только модератор, клиенты получают бейдж «Проверено».';

  @override
  String get verificationStatusNone => 'Не отправлено';

  @override
  String get verificationStatusPending => 'На проверке';

  @override
  String get verificationStatusApproved => 'Проверено';

  @override
  String get verificationStatusRejected => 'Отклонено';

  @override
  String rejectionReason(String reason) {
    return 'Причина: $reason';
  }

  @override
  String get verificationHintPending =>
      'Модератор проверяет фото. Решение появится на этом экране, ничего отправлять не нужно.';

  @override
  String get verificationHintApproved =>
      'Клиенты видят в вашей анкете бейдж «Проверено».';

  @override
  String get verificationHintRejected =>
      'Сделайте новые фото и отправьте ещё раз.';

  @override
  String get passportPhoto => 'Фото паспорта';

  @override
  String get selfiePhoto => 'Селфи с паспортом';

  @override
  String get pickFromGallery => 'Из галереи';

  @override
  String get takePhoto => 'Снять камерой';

  @override
  String get cameraAccessDenied =>
      'Нет доступа к камере. Разрешите его в настройках телефона.';

  @override
  String get photoAccessDenied =>
      'Нет доступа к фото. Разрешите его в настройках телефона.';

  @override
  String get submitVerification => 'Отправить на проверку';

  @override
  String get verificationSubmitted => 'Документы отправлены на проверку';

  @override
  String get attachBothPhotos => 'Прикрепите оба фото';

  @override
  String get photosLost =>
      'Фото больше нет в памяти телефона. Прикрепите их заново.';

  @override
  String get chatsTitle => 'Чаты';

  @override
  String get noChats => 'Чатов пока нет';

  @override
  String get chatEmpty => 'Сообщений пока нет. Напишите первым.';

  @override
  String get messageHint => 'Сообщение…';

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
    return '$count новых';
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
      'Здесь мы сообщим, что клиент выбрал вас или открыл контакты, и о возврате денег за отклик.';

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
  String get switchRoleTitle => 'Режим работы';

  @override
  String get becomeSpecialistPromo =>
      'Станьте усто и откликайтесь на заказы в своём городе';

  @override
  String get editName => 'Изменить имя';

  @override
  String get editProfile => 'Редактировать анкету';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get languageSetting => 'Язык';

  @override
  String get themeSetting => 'Тема';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get themeSystem => 'Как в системе';

  @override
  String get deleteAccount => 'Удалить аккаунт';

  @override
  String get deleteAccountConfirm =>
      'Телефон, имя и фото паспорта удалятся, сообщения и отклики сотрутся, активные заказы отменятся. Деньги на балансе пропадут. Вернуть аккаунт нельзя.';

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
  String get radiusLabel => 'Радиус выезда, км';

  @override
  String get baseLocationLabel => 'Точка выезда';

  @override
  String get baseLocationHint =>
      'По ней заказы рядом находят вас в радиусе выезда';

  @override
  String get baseLocationUnset =>
      'Не задана — в подбор по расстоянию вы не попадёте';

  @override
  String get baseLocationCityCenter => 'Центр города';

  @override
  String get baseLocationNoCity => 'Сначала выберите город';

  @override
  String get baseLocationNoCenter => 'У этого города нет координат центра';

  @override
  String get availabilityLabel => 'Принимаю заказы';

  @override
  String get cityLabel => 'Город';

  @override
  String get myServices => 'Мои услуги';

  @override
  String get noServicesHint =>
      'Услуг пока нет. Добавьте хотя бы одну: без услуг заказы в ленту не приходят.';

  @override
  String get allServicesAdded => 'Все категории уже добавлены';

  @override
  String get serviceCategoryOff => 'Категория отключена';

  @override
  String get addService => 'Добавить услугу';

  @override
  String get deleteService => 'Удалить услугу';

  @override
  String deleteServiceConfirm(String name) {
    return 'Удалить услугу «$name»? Заказы этой категории перестанут приходить в ленту.';
  }

  @override
  String get serviceCategory => 'Категория';

  @override
  String get servicePriceFrom => 'Цена от, сомони';

  @override
  String get servicePriceInvalid => 'Укажите цену больше нуля';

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
  String get myPortfolio => 'Моё портфолио';

  @override
  String get noPortfolioHint =>
      'Добавьте фото своих работ: по ним клиенты выбирают мастера.';

  @override
  String get portfolioLimit =>
      'В портфолио уже 10 фото. Удалите одно, чтобы добавить новое.';

  @override
  String get deletePhotoConfirm => 'Удалить это фото из портфолио?';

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
  String get guestProfileTitle => 'Вы в гостевом режиме';

  @override
  String get guestProfileMessage =>
      'Войдите, чтобы создавать заказы, откликаться и общаться с мастерами.';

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
  String get reportSubmitted => 'Жалоба отправлена. Модератор проверит её.';

  @override
  String get errorNetwork => 'Нет соединения с сервером';

  @override
  String get errorInsufficientBalance => 'Недостаточно средств на балансе';

  @override
  String get errorRateLimit => 'Слишком много запросов. Подождите минуту.';

  @override
  String errorRateLimitMinutes(int minutes) {
    return 'Слишком много запросов. Повторите через $minutes мин.';
  }

  @override
  String errorRateLimitHours(int hours) {
    return 'Лимит запросов исчерпан. Повторите через $hours ч.';
  }

  @override
  String get errorValidation => 'Проверьте введённые данные';

  @override
  String get errorNotFound => 'Не найдено';

  @override
  String get errorUnauthorized => 'Сессия истекла. Войдите снова.';

  @override
  String get errorUnknown => 'Неизвестная ошибка';

  @override
  String get errorServer =>
      'Сервис временно не отвечает. Попробуйте чуть позже.';

  @override
  String get errorOtpUnavailable =>
      'Сейчас не можем отправить код, вход временно недоступен. Попробуйте позже. Каталог и мастера доступны без входа.';

  @override
  String get errorForbidden => 'Доступ запрещён';

  @override
  String get errorAccountBlocked => 'Аккаунт заблокирован.';

  @override
  String get errorPhotoPick =>
      'Не удалось открыть фото. Проверьте доступ к камере и галерее.';

  @override
  String get errorConflict => 'Действие уже выполнено. Обновите экран.';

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
}
