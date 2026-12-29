import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ru.dart';
import 'app_localizations_tg.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppL10n
/// returned by `AppL10n.of(context)`.
///
/// Applications need to include `AppL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppL10n.localizationsDelegates,
///   supportedLocales: AppL10n.supportedLocales,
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
/// be consistent with the languages listed in the AppL10n.supportedLocales
/// property.
abstract class AppL10n {
  AppL10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppL10n of(BuildContext context) {
    return Localizations.of<AppL10n>(context, AppL10n)!;
  }

  static const LocalizationsDelegate<AppL10n> delegate = _AppL10nDelegate();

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
    Locale('ru'),
    Locale('tg'),
  ];

  /// No description provided for @appName.
  ///
  /// In ru, this message translates to:
  /// **'Profi TJ'**
  String get appName;

  /// No description provided for @retry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retry;

  /// No description provided for @loadMore.
  ///
  /// In ru, this message translates to:
  /// **'Показать ещё'**
  String get loadMore;

  /// No description provided for @errorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Что-то пошло не так'**
  String get errorTitle;

  /// No description provided for @cancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get save;

  /// No description provided for @next.
  ///
  /// In ru, this message translates to:
  /// **'Далее'**
  String get next;

  /// No description provided for @back.
  ///
  /// In ru, this message translates to:
  /// **'Назад'**
  String get back;

  /// No description provided for @close.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get close;

  /// No description provided for @confirm.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердить'**
  String get confirm;

  /// No description provided for @delete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get delete;

  /// No description provided for @add.
  ///
  /// In ru, this message translates to:
  /// **'Добавить'**
  String get add;

  /// No description provided for @send.
  ///
  /// In ru, this message translates to:
  /// **'Отправить'**
  String get send;

  /// No description provided for @loading.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка…'**
  String get loading;

  /// No description provided for @loginRequiredTitle.
  ///
  /// In ru, this message translates to:
  /// **'Нужен вход'**
  String get loginRequiredTitle;

  /// No description provided for @loginRequiredMessage.
  ///
  /// In ru, this message translates to:
  /// **'Войдите по номеру телефона, чтобы продолжить.'**
  String get loginRequiredMessage;

  /// No description provided for @loginAction.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get loginAction;

  /// No description provided for @logout.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get logout;

  /// No description provided for @priceFrom.
  ///
  /// In ru, this message translates to:
  /// **'от {amount} сомони'**
  String priceFrom(String amount);

  /// No description provided for @amountTjs.
  ///
  /// In ru, this message translates to:
  /// **'{amount} сомони'**
  String amountTjs(String amount);

  /// No description provided for @onboardingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Найдите проверенного усто рядом'**
  String get onboardingTitle;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Сантехники, электрики, уборка, репетиторы в вашем городе. Мастера со знаком «Проверено» указали нам свои соцсети.'**
  String get onboardingSubtitle;

  /// No description provided for @chooseLanguage.
  ///
  /// In ru, this message translates to:
  /// **'Выберите язык'**
  String get chooseLanguage;

  /// No description provided for @languageRu.
  ///
  /// In ru, this message translates to:
  /// **'Русский'**
  String get languageRu;

  /// No description provided for @languageTg.
  ///
  /// In ru, this message translates to:
  /// **'Тоҷикӣ'**
  String get languageTg;

  /// No description provided for @continueGuest.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить без входа'**
  String get continueGuest;

  /// No description provided for @authTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вход по телефону'**
  String get authTitle;

  /// No description provided for @phoneLabel.
  ///
  /// In ru, this message translates to:
  /// **'Номер телефона'**
  String get phoneLabel;

  /// No description provided for @phoneHint.
  ///
  /// In ru, this message translates to:
  /// **'+992 XX XXX XX XX'**
  String get phoneHint;

  /// No description provided for @phoneInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Введите номер полностью: +992 и 9 цифр'**
  String get phoneInvalid;

  /// No description provided for @sendCode.
  ///
  /// In ru, this message translates to:
  /// **'Получить код'**
  String get sendCode;

  /// No description provided for @otpTitle.
  ///
  /// In ru, this message translates to:
  /// **'Введите код из 4 цифр'**
  String get otpTitle;

  /// No description provided for @otpSentTo.
  ///
  /// In ru, this message translates to:
  /// **'Код отправлен на {phone}'**
  String otpSentTo(String phone);

  /// No description provided for @otpInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Неверный код'**
  String get otpInvalid;

  /// No description provided for @otpExpired.
  ///
  /// In ru, this message translates to:
  /// **'Код истёк. Запросите новый.'**
  String get otpExpired;

  /// No description provided for @verifyCode.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get verifyCode;

  /// No description provided for @resendCode.
  ///
  /// In ru, this message translates to:
  /// **'Новый код — через {seconds} сек.'**
  String resendCode(int seconds);

  /// No description provided for @resendCodeNow.
  ///
  /// In ru, this message translates to:
  /// **'Отправить код ещё раз'**
  String get resendCodeNow;

  /// No description provided for @resendCodeIn.
  ///
  /// In ru, this message translates to:
  /// **'Новый код — через {time}'**
  String resendCodeIn(String time);

  /// No description provided for @authChannelTelegram.
  ///
  /// In ru, this message translates to:
  /// **'Ищите код в приложении Telegram'**
  String get authChannelTelegram;

  /// No description provided for @authChannelSms.
  ///
  /// In ru, this message translates to:
  /// **'Ищите код в SMS'**
  String get authChannelSms;

  /// No description provided for @authHeroTagline.
  ///
  /// In ru, this message translates to:
  /// **'Мастера для дома и учёбы — рядом с вами'**
  String get authHeroTagline;

  /// No description provided for @authPhoneSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Введите номер — пришлём код подтверждения в Telegram или по SMS.'**
  String get authPhoneSubtitle;

  /// No description provided for @authPrivacyNotice.
  ///
  /// In ru, this message translates to:
  /// **'Получая код, вы соглашаетесь с политикой конфиденциальности'**
  String get authPrivacyNotice;

  /// No description provided for @authBenefitNoPrepay.
  ///
  /// In ru, this message translates to:
  /// **'Без предоплаты'**
  String get authBenefitNoPrepay;

  /// No description provided for @authBenefitFast.
  ///
  /// In ru, this message translates to:
  /// **'Заказ — бесплатно'**
  String get authBenefitFast;

  /// No description provided for @changeNumber.
  ///
  /// In ru, this message translates to:
  /// **'Изменить номер'**
  String get changeNumber;

  /// No description provided for @tabSearch.
  ///
  /// In ru, this message translates to:
  /// **'Поиск'**
  String get tabSearch;

  /// No description provided for @tabMyOrders.
  ///
  /// In ru, this message translates to:
  /// **'Мои заказы'**
  String get tabMyOrders;

  /// No description provided for @tabChats.
  ///
  /// In ru, this message translates to:
  /// **'Чаты'**
  String get tabChats;

  /// No description provided for @tabProfile.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get tabProfile;

  /// No description provided for @tabFeed.
  ///
  /// In ru, this message translates to:
  /// **'Лента заказов'**
  String get tabFeed;

  /// No description provided for @tabMyBids.
  ///
  /// In ru, this message translates to:
  /// **'Мои отклики'**
  String get tabMyBids;

  /// No description provided for @searchHint.
  ///
  /// In ru, this message translates to:
  /// **'Какая услуга нужна?'**
  String get searchHint;

  /// No description provided for @searchNothingFound.
  ///
  /// In ru, this message translates to:
  /// **'Такой услуги не нашли. Попробуйте другое слово'**
  String get searchNothingFound;

  /// No description provided for @searchClear.
  ///
  /// In ru, this message translates to:
  /// **'Очистить'**
  String get searchClear;

  /// No description provided for @createOrder.
  ///
  /// In ru, this message translates to:
  /// **'Создать заказ'**
  String get createOrder;

  /// No description provided for @createOrderHint.
  ///
  /// In ru, this message translates to:
  /// **'Опишите, что нужно сделать, — мастера откликнутся сами. Для вас это бесплатно'**
  String get createOrderHint;

  /// No description provided for @specialistsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Мастера'**
  String get specialistsTitle;

  /// No description provided for @filterCity.
  ///
  /// In ru, this message translates to:
  /// **'Город'**
  String get filterCity;

  /// No description provided for @filterDistrict.
  ///
  /// In ru, this message translates to:
  /// **'Район'**
  String get filterDistrict;

  /// No description provided for @filterAll.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get filterAll;

  /// No description provided for @applyFilters.
  ///
  /// In ru, this message translates to:
  /// **'Применить'**
  String get applyFilters;

  /// No description provided for @noSpecialists.
  ///
  /// In ru, this message translates to:
  /// **'По этой услуге пока нет мастеров'**
  String get noSpecialists;

  /// No description provided for @noSpecialistsInCity.
  ///
  /// In ru, this message translates to:
  /// **'В этом городе пока нет мастеров по этой услуге'**
  String get noSpecialistsInCity;

  /// No description provided for @showAllCities.
  ///
  /// In ru, this message translates to:
  /// **'Показать все города'**
  String get showAllCities;

  /// No description provided for @passportVerified.
  ///
  /// In ru, this message translates to:
  /// **'Проверено'**
  String get passportVerified;

  /// No description provided for @ratingLabel.
  ///
  /// In ru, this message translates to:
  /// **'Рейтинг {rating} из 5'**
  String ratingLabel(String rating);

  /// No description provided for @reviewsCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, =0{Нет отзывов} one{{count} отзыв} few{{count} отзыва} many{{count} отзывов} other{{count} отзыва}}'**
  String reviewsCount(int count);

  /// No description provided for @experienceYears.
  ///
  /// In ru, this message translates to:
  /// **'{years, plural, =0{Опыт не указан} one{Опыт {years} год} few{Опыт {years} года} many{Опыт {years} лет} other{Опыт {years} года}}'**
  String experienceYears(int years);

  /// No description provided for @aboutSpecialist.
  ///
  /// In ru, this message translates to:
  /// **'О мастере'**
  String get aboutSpecialist;

  /// No description provided for @servicesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Услуги и цены'**
  String get servicesTitle;

  /// No description provided for @portfolioTitle.
  ///
  /// In ru, this message translates to:
  /// **'Фото работ'**
  String get portfolioTitle;

  /// No description provided for @reviewsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отзывы'**
  String get reviewsTitle;

  /// No description provided for @noReviews.
  ///
  /// In ru, this message translates to:
  /// **'Отзывов пока нет'**
  String get noReviews;

  /// No description provided for @writeMessage.
  ///
  /// In ru, this message translates to:
  /// **'Написать'**
  String get writeMessage;

  /// No description provided for @callAction.
  ///
  /// In ru, this message translates to:
  /// **'Позвонить'**
  String get callAction;

  /// No description provided for @callFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть номер'**
  String get callFailed;

  /// No description provided for @reportAction.
  ///
  /// In ru, this message translates to:
  /// **'Пожаловаться'**
  String get reportAction;

  /// No description provided for @specialistOrderHint.
  ///
  /// In ru, this message translates to:
  /// **'Создайте заказ бесплатно, и мастера откликнутся сами. Или напишите этому мастеру: чат оплачивается один раз.'**
  String get specialistOrderHint;

  /// No description provided for @chatOpensAfterBid.
  ///
  /// In ru, this message translates to:
  /// **'Написать можно, когда мастер откликнется на ваш заказ'**
  String get chatOpensAfterBid;

  /// No description provided for @availableNow.
  ///
  /// In ru, this message translates to:
  /// **'Принимает заказы'**
  String get availableNow;

  /// No description provided for @notAvailable.
  ///
  /// In ru, this message translates to:
  /// **'Не принимает заказы'**
  String get notAvailable;

  /// No description provided for @completedOrders.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, =0{Выполненных заказов пока нет} one{Выполнен {count} заказ} few{Выполнено {count} заказа} many{Выполнено {count} заказов} other{Выполнено {count} заказа}}'**
  String completedOrders(int count);

  /// No description provided for @newOrderTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новый заказ'**
  String get newOrderTitle;

  /// No description provided for @stepCategory.
  ///
  /// In ru, this message translates to:
  /// **'Услуга'**
  String get stepCategory;

  /// No description provided for @stepDetails.
  ///
  /// In ru, this message translates to:
  /// **'Описание'**
  String get stepDetails;

  /// No description provided for @stepPlaceTime.
  ///
  /// In ru, this message translates to:
  /// **'Место и время'**
  String get stepPlaceTime;

  /// No description provided for @stepProgress.
  ///
  /// In ru, this message translates to:
  /// **'Шаг {index} из {total}: {title}'**
  String stepProgress(int index, int total, String title);

  /// No description provided for @orderTitleLabel.
  ///
  /// In ru, this message translates to:
  /// **'Что нужно сделать'**
  String get orderTitleLabel;

  /// No description provided for @orderTitleHint.
  ///
  /// In ru, this message translates to:
  /// **'Например: починить кран'**
  String get orderTitleHint;

  /// No description provided for @orderDescriptionLabel.
  ///
  /// In ru, this message translates to:
  /// **'Подробности'**
  String get orderDescriptionLabel;

  /// No description provided for @orderDescriptionHint.
  ///
  /// In ru, this message translates to:
  /// **'Что случилось, размеры, нужны ли материалы…'**
  String get orderDescriptionHint;

  /// No description provided for @orderCategoryRequired.
  ///
  /// In ru, this message translates to:
  /// **'Выберите услугу'**
  String get orderCategoryRequired;

  /// No description provided for @orderTitleRequired.
  ///
  /// In ru, this message translates to:
  /// **'Напишите, что нужно сделать'**
  String get orderTitleRequired;

  /// No description provided for @orderDescriptionRequired.
  ///
  /// In ru, this message translates to:
  /// **'Напишите подробности'**
  String get orderDescriptionRequired;

  /// No description provided for @orderCityRequired.
  ///
  /// In ru, this message translates to:
  /// **'Выберите город'**
  String get orderCityRequired;

  /// No description provided for @addPhotos.
  ///
  /// In ru, this message translates to:
  /// **'Фото (необязательно)'**
  String get addPhotos;

  /// No description provided for @addPhoto.
  ///
  /// In ru, this message translates to:
  /// **'Добавить фото'**
  String get addPhoto;

  /// No description provided for @deletePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Удалить фото'**
  String get deletePhoto;

  /// No description provided for @photosLimit.
  ///
  /// In ru, this message translates to:
  /// **'До 5 фото. Мастер увидит их, когда вы откроете ему контакты'**
  String get photosLimit;

  /// No description provided for @photoCompressed.
  ///
  /// In ru, this message translates to:
  /// **'Уменьшаем фото, чтобы заказ ушёл быстрее'**
  String get photoCompressed;

  /// No description provided for @photosUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Часть фото больше не найдена на телефоне. Удалите их и добавьте заново'**
  String get photosUnavailable;

  /// No description provided for @openPhoto.
  ///
  /// In ru, this message translates to:
  /// **'Открыть фото {index} из {total}'**
  String openPhoto(int index, int total);

  /// No description provided for @photoPosition.
  ///
  /// In ru, this message translates to:
  /// **'Фото {index} из {total}'**
  String photoPosition(int index, int total);

  /// No description provided for @photoLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Фото не загрузилось'**
  String get photoLoadFailed;

  /// No description provided for @addressLabel.
  ///
  /// In ru, this message translates to:
  /// **'Адрес (необязательно)'**
  String get addressLabel;

  /// No description provided for @addressHint.
  ///
  /// In ru, this message translates to:
  /// **'Улица или ориентир'**
  String get addressHint;

  /// No description provided for @addressNotice.
  ///
  /// In ru, this message translates to:
  /// **'Адрес увидят все мастера. Номер квартиры сообщите позже, в чате'**
  String get addressNotice;

  /// No description provided for @desiredDateLabel.
  ///
  /// In ru, this message translates to:
  /// **'Желаемая дата'**
  String get desiredDateLabel;

  /// No description provided for @pickDate.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать дату'**
  String get pickDate;

  /// No description provided for @clearDate.
  ///
  /// In ru, this message translates to:
  /// **'Убрать дату'**
  String get clearDate;

  /// No description provided for @orderDatePast.
  ///
  /// In ru, this message translates to:
  /// **'Эта дата уже прошла — выберите другую'**
  String get orderDatePast;

  /// No description provided for @urgencyLabel.
  ///
  /// In ru, this message translates to:
  /// **'Когда нужно'**
  String get urgencyLabel;

  /// No description provided for @urgencyUrgent.
  ///
  /// In ru, this message translates to:
  /// **'Срочно'**
  String get urgencyUrgent;

  /// No description provided for @urgencyToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get urgencyToday;

  /// No description provided for @urgencyFlexible.
  ///
  /// In ru, this message translates to:
  /// **'Не срочно'**
  String get urgencyFlexible;

  /// No description provided for @budgetLabel.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет, сомони (необязательно)'**
  String get budgetLabel;

  /// No description provided for @budgetHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, 300'**
  String get budgetHint;

  /// No description provided for @orderBudgetInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Введите сумму цифрами, например 300'**
  String get orderBudgetInvalid;

  /// No description provided for @publishOrder.
  ///
  /// In ru, this message translates to:
  /// **'Опубликовать заказ'**
  String get publishOrder;

  /// No description provided for @publishRequiresAuth.
  ///
  /// In ru, this message translates to:
  /// **'Чтобы опубликовать заказ, войдите. Всё, что вы заполнили, сохранится'**
  String get publishRequiresAuth;

  /// No description provided for @publishAfterLogin.
  ///
  /// In ru, this message translates to:
  /// **'Вы вошли. Нажмите «Опубликовать заказ»'**
  String get publishAfterLogin;

  /// No description provided for @orderPublished.
  ///
  /// In ru, this message translates to:
  /// **'Заказ опубликован! Отклики мастеров появятся на этом экране'**
  String get orderPublished;

  /// No description provided for @orderPageTitle.
  ///
  /// In ru, this message translates to:
  /// **'Заказ'**
  String get orderPageTitle;

  /// No description provided for @orderGone.
  ///
  /// In ru, this message translates to:
  /// **'Заказ удалён или больше недоступен'**
  String get orderGone;

  /// No description provided for @myOrdersTitle.
  ///
  /// In ru, this message translates to:
  /// **'Мои заказы'**
  String get myOrdersTitle;

  /// No description provided for @noOrders.
  ///
  /// In ru, this message translates to:
  /// **'У вас пока нет заказов'**
  String get noOrders;

  /// No description provided for @orderStatusPublished.
  ///
  /// In ru, this message translates to:
  /// **'Опубликован'**
  String get orderStatusPublished;

  /// No description provided for @orderStatusInProgress.
  ///
  /// In ru, this message translates to:
  /// **'В работе'**
  String get orderStatusInProgress;

  /// No description provided for @orderStatusCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Завершён'**
  String get orderStatusCompleted;

  /// No description provided for @orderStatusCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Отменён'**
  String get orderStatusCancelled;

  /// No description provided for @bidsCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} отклик} few{{count} отклика} many{{count} откликов} other{{count} отклика}}'**
  String bidsCount(int count);

  /// No description provided for @orderBidsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отклики мастеров'**
  String get orderBidsTitle;

  /// No description provided for @noBidsYet.
  ///
  /// In ru, this message translates to:
  /// **'Откликов пока нет. Мастера уже видят ваш заказ. Потяните экран вниз, чтобы обновить'**
  String get noBidsYet;

  /// No description provided for @noBidsClosed.
  ///
  /// In ru, this message translates to:
  /// **'На этот заказ никто не откликнулся'**
  String get noBidsClosed;

  /// No description provided for @chooseSpecialist.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать мастера'**
  String get chooseSpecialist;

  /// No description provided for @chooseSpecialistConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать мастера {name}? Вы увидите телефоны друг друга, а остальные отклики закроются. Для вас это бесплатно.'**
  String chooseSpecialistConfirm(String name);

  /// No description provided for @openProfile.
  ///
  /// In ru, this message translates to:
  /// **'Открыть анкету'**
  String get openProfile;

  /// No description provided for @cancelOrder.
  ///
  /// In ru, this message translates to:
  /// **'Отменить заказ'**
  String get cancelOrder;

  /// No description provided for @cancelOrderConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Мастера больше не увидят этот заказ. Вернуть его нельзя, но можно создать новый. Для вас это бесплатно.'**
  String get cancelOrderConfirm;

  /// No description provided for @cancelOrderInProgressConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Мастер уже выбран для этого заказа. Всё равно отменить заказ?'**
  String get cancelOrderInProgressConfirm;

  /// No description provided for @orderCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Заказ отменён'**
  String get orderCancelled;

  /// No description provided for @specialistChosen.
  ///
  /// In ru, this message translates to:
  /// **'Мастер выбран! Теперь можно позвонить или написать ему'**
  String get specialistChosen;

  /// No description provided for @openContactsAction.
  ///
  /// In ru, this message translates to:
  /// **'Открыть контакты'**
  String get openContactsAction;

  /// No description provided for @openContactsHint.
  ///
  /// In ru, this message translates to:
  /// **'Вы и мастер увидите телефоны друг друга. Для вас это бесплатно'**
  String get openContactsHint;

  /// No description provided for @contactsOpened.
  ///
  /// In ru, this message translates to:
  /// **'Контакты открыты — телефон мастера доступен'**
  String get contactsOpened;

  /// No description provided for @proposedPrice.
  ///
  /// In ru, this message translates to:
  /// **'Цена: {amount} сомони'**
  String proposedPrice(String amount);

  /// No description provided for @budgetTjs.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет: {amount} сомони'**
  String budgetTjs(String amount);

  /// No description provided for @budgetNegotiable.
  ///
  /// In ru, this message translates to:
  /// **'Цена договорная'**
  String get budgetNegotiable;

  /// No description provided for @completeOrder.
  ///
  /// In ru, this message translates to:
  /// **'Завершить заказ'**
  String get completeOrder;

  /// No description provided for @completeOrderConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Работа выполнена? Оцените мастера: без оценки заказ не завершить. Вернуть его в работу потом нельзя.'**
  String get completeOrderConfirm;

  /// No description provided for @orderCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Заказ завершён'**
  String get orderCompleted;

  /// No description provided for @leaveReview.
  ///
  /// In ru, this message translates to:
  /// **'Оставить отзыв'**
  String get leaveReview;

  /// No description provided for @reviewRating.
  ///
  /// In ru, this message translates to:
  /// **'Оценка'**
  String get reviewRating;

  /// No description provided for @reviewRatingValue.
  ///
  /// In ru, this message translates to:
  /// **'{rating} из 5'**
  String reviewRatingValue(int rating);

  /// No description provided for @reviewComment.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий'**
  String get reviewComment;

  /// No description provided for @reviewSubmitted.
  ///
  /// In ru, this message translates to:
  /// **'Спасибо за отзыв!'**
  String get reviewSubmitted;

  /// No description provided for @feedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Лента заказов'**
  String get feedTitle;

  /// No description provided for @noFeedOrdersHint.
  ///
  /// In ru, this message translates to:
  /// **'Пока нет заказов по вашим услугам. Здесь появляются только заказы на услуги из вашей анкеты.'**
  String get noFeedOrdersHint;

  /// No description provided for @noFeedOrdersFiltered.
  ///
  /// In ru, this message translates to:
  /// **'По этим фильтрам заказов нет'**
  String get noFeedOrdersFiltered;

  /// No description provided for @resetFilters.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить фильтры'**
  String get resetFilters;

  /// No description provided for @checkMyServices.
  ///
  /// In ru, this message translates to:
  /// **'Проверить мои услуги'**
  String get checkMyServices;

  /// No description provided for @refresh.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get refresh;

  /// No description provided for @filterCategory.
  ///
  /// In ru, this message translates to:
  /// **'Услуга'**
  String get filterCategory;

  /// No description provided for @bidAction.
  ///
  /// In ru, this message translates to:
  /// **'Откликнуться'**
  String get bidAction;

  /// No description provided for @bidAlreadySent.
  ///
  /// In ru, this message translates to:
  /// **'Вы уже откликнулись на этот заказ'**
  String get bidAlreadySent;

  /// No description provided for @bidTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отклик на заказ'**
  String get bidTitle;

  /// No description provided for @bidPriceLabel.
  ///
  /// In ru, this message translates to:
  /// **'Ваша цена, сомони'**
  String get bidPriceLabel;

  /// No description provided for @bidPriceInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Введите цену числом или оставьте поле пустым'**
  String get bidPriceInvalid;

  /// No description provided for @bidMessageLabel.
  ///
  /// In ru, this message translates to:
  /// **'Сообщение клиенту'**
  String get bidMessageLabel;

  /// No description provided for @bidMessageHint.
  ///
  /// In ru, this message translates to:
  /// **'Когда сможете приехать, что входит в цену…'**
  String get bidMessageHint;

  /// No description provided for @bidMessageRequired.
  ///
  /// In ru, this message translates to:
  /// **'Напишите сообщение клиенту'**
  String get bidMessageRequired;

  /// No description provided for @bidSubmit.
  ///
  /// In ru, this message translates to:
  /// **'Отправить отклик'**
  String get bidSubmit;

  /// No description provided for @bidSent.
  ///
  /// In ru, this message translates to:
  /// **'Отклик отправлен!'**
  String get bidSent;

  /// No description provided for @myBidsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Мои отклики'**
  String get myBidsTitle;

  /// No description provided for @noBids.
  ///
  /// In ru, this message translates to:
  /// **'Вы ещё не откликались на заказы'**
  String get noBids;

  /// No description provided for @openFeedAction.
  ///
  /// In ru, this message translates to:
  /// **'Открыть ленту заказов'**
  String get openFeedAction;

  /// No description provided for @bidStatusSent.
  ///
  /// In ru, this message translates to:
  /// **'Отправлен'**
  String get bidStatusSent;

  /// No description provided for @bidStatusViewed.
  ///
  /// In ru, this message translates to:
  /// **'Просмотрен'**
  String get bidStatusViewed;

  /// No description provided for @bidStatusContactsExchanged.
  ///
  /// In ru, this message translates to:
  /// **'Контакты открыты'**
  String get bidStatusContactsExchanged;

  /// No description provided for @bidStatusAccepted.
  ///
  /// In ru, this message translates to:
  /// **'Принят'**
  String get bidStatusAccepted;

  /// No description provided for @bidStatusRejected.
  ///
  /// In ru, this message translates to:
  /// **'Отклонён'**
  String get bidStatusRejected;

  /// No description provided for @bidStatusRefunded.
  ///
  /// In ru, this message translates to:
  /// **'Деньги возвращены'**
  String get bidStatusRefunded;

  /// No description provided for @bidHintSent.
  ///
  /// In ru, this message translates to:
  /// **'Клиент ещё не смотрел отклик'**
  String get bidHintSent;

  /// No description provided for @bidHintViewed.
  ///
  /// In ru, this message translates to:
  /// **'Клиент посмотрел отклик, решения пока нет'**
  String get bidHintViewed;

  /// No description provided for @bidHintContacts.
  ///
  /// In ru, this message translates to:
  /// **'Клиент открыл контакты. Его телефон — в заказе'**
  String get bidHintContacts;

  /// No description provided for @bidHintAccepted.
  ///
  /// In ru, this message translates to:
  /// **'Клиент выбрал вас. Его телефон — в заказе'**
  String get bidHintAccepted;

  /// No description provided for @providerSmartpay.
  ///
  /// In ru, this message translates to:
  /// **'Smartpay'**
  String get providerSmartpay;

  /// No description provided for @providerAlif.
  ///
  /// In ru, this message translates to:
  /// **'Alif Business'**
  String get providerAlif;

  /// No description provided for @providerDcnext.
  ///
  /// In ru, this message translates to:
  /// **'DC Next'**
  String get providerDcnext;

  /// No description provided for @providerEskhata.
  ///
  /// In ru, this message translates to:
  /// **'Эсхата'**
  String get providerEskhata;

  /// No description provided for @verificationTitle.
  ///
  /// In ru, this message translates to:
  /// **'Знак «Проверено»'**
  String get verificationTitle;

  /// No description provided for @verificationIntro.
  ///
  /// In ru, this message translates to:
  /// **'Укажите Instagram или Telegram, хотя бы одно: в вашей анкете появится знак «Проверено».'**
  String get verificationIntro;

  /// No description provided for @verificationPrivacy.
  ///
  /// In ru, this message translates to:
  /// **'Можно вставить имя или ссылку на профиль. Их видит только администрация, клиенты не видят.'**
  String get verificationPrivacy;

  /// No description provided for @verificationOff.
  ///
  /// In ru, this message translates to:
  /// **'Знака «Проверено» пока нет'**
  String get verificationOff;

  /// No description provided for @verificationRevoked.
  ///
  /// In ru, this message translates to:
  /// **'Администратор снял знак «Проверено»'**
  String get verificationRevoked;

  /// No description provided for @verificationRevokedHint.
  ///
  /// In ru, this message translates to:
  /// **'Вернуть знак может только администратор.'**
  String get verificationRevokedHint;

  /// No description provided for @socialsRequired.
  ///
  /// In ru, this message translates to:
  /// **'Укажите Instagram или Telegram'**
  String get socialsRequired;

  /// No description provided for @socialsSaved.
  ///
  /// In ru, this message translates to:
  /// **'Ссылки сохранены'**
  String get socialsSaved;

  /// No description provided for @skip.
  ///
  /// In ru, this message translates to:
  /// **'Пропустить'**
  String get skip;

  /// No description provided for @continueAction.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get continueAction;

  /// No description provided for @rejectionReason.
  ///
  /// In ru, this message translates to:
  /// **'Причина: {reason}'**
  String rejectionReason(String reason);

  /// No description provided for @verificationHintApproved.
  ///
  /// In ru, this message translates to:
  /// **'Клиенты видят в вашей анкете знак «Проверено».'**
  String get verificationHintApproved;

  /// No description provided for @cameraAccessDenied.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа к камере. Разрешите его в настройках телефона.'**
  String get cameraAccessDenied;

  /// No description provided for @photoAccessDenied.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа к фото. Разрешите его в настройках телефона.'**
  String get photoAccessDenied;

  /// No description provided for @photosLost.
  ///
  /// In ru, this message translates to:
  /// **'Фото больше нет в памяти телефона. Добавьте их заново.'**
  String get photosLost;

  /// No description provided for @chatsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Чаты'**
  String get chatsTitle;

  /// No description provided for @noChats.
  ///
  /// In ru, this message translates to:
  /// **'Чатов пока нет. Чат появляется после отклика на заказ'**
  String get noChats;

  /// No description provided for @chatEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Сообщений пока нет. Напишите первым.'**
  String get chatEmpty;

  /// No description provided for @messageHint.
  ///
  /// In ru, this message translates to:
  /// **'Сообщение…'**
  String get messageHint;

  /// No description provided for @chatMine.
  ///
  /// In ru, this message translates to:
  /// **'Вы'**
  String get chatMine;

  /// No description provided for @attachPhoto.
  ///
  /// In ru, this message translates to:
  /// **'Прикрепить фото'**
  String get attachPhoto;

  /// No description provided for @photoMessage.
  ///
  /// In ru, this message translates to:
  /// **'Фото'**
  String get photoMessage;

  /// No description provided for @photoSending.
  ///
  /// In ru, this message translates to:
  /// **'Отправляем фото…'**
  String get photoSending;

  /// No description provided for @photoNotSent.
  ///
  /// In ru, this message translates to:
  /// **'Фото не отправлено'**
  String get photoNotSent;

  /// No description provided for @unreadCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} новое сообщение} few{{count} новых сообщения} many{{count} новых сообщений} other{{count} новых сообщения}}'**
  String unreadCount(int count);

  /// No description provided for @chatsUnread.
  ///
  /// In ru, this message translates to:
  /// **'есть новые сообщения'**
  String get chatsUnread;

  /// No description provided for @notificationsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления'**
  String get notificationsTitle;

  /// No description provided for @notificationsBell.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, =0{Уведомления} one{Уведомления, {count} непрочитанное} other{Уведомления, {count} непрочитанных}}'**
  String notificationsBell(int count);

  /// No description provided for @notificationsReadAll.
  ///
  /// In ru, this message translates to:
  /// **'Прочитать все'**
  String get notificationsReadAll;

  /// No description provided for @notificationNew.
  ///
  /// In ru, this message translates to:
  /// **'Новое'**
  String get notificationNew;

  /// No description provided for @notificationsEmptyClient.
  ///
  /// In ru, this message translates to:
  /// **'Здесь появятся отклики мастеров и новости по вашим заказам.'**
  String get notificationsEmptyClient;

  /// No description provided for @notificationsEmptySpecialist.
  ///
  /// In ru, this message translates to:
  /// **'Здесь мы сообщим, что клиент выбрал вас или открыл контакты, а анкета или оплата проверены.'**
  String get notificationsEmptySpecialist;

  /// No description provided for @notificationForSpecialistTitle.
  ///
  /// In ru, this message translates to:
  /// **'Уведомление для мастера'**
  String get notificationForSpecialistTitle;

  /// No description provided for @notificationForSpecialistMessage.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас вы в режиме заказчика. Перейти в режим мастера и открыть его?'**
  String get notificationForSpecialistMessage;

  /// No description provided for @notificationForClientTitle.
  ///
  /// In ru, this message translates to:
  /// **'Уведомление для заказчика'**
  String get notificationForClientTitle;

  /// No description provided for @notificationForClientMessage.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас вы в режиме мастера. Перейти в режим заказчика и открыть его?'**
  String get notificationForClientMessage;

  /// No description provided for @notificationSwitchRole.
  ///
  /// In ru, this message translates to:
  /// **'Перейти'**
  String get notificationSwitchRole;

  /// No description provided for @dateToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get dateToday;

  /// No description provided for @dateYesterday.
  ///
  /// In ru, this message translates to:
  /// **'Вчера'**
  String get dateYesterday;

  /// No description provided for @profileTitle.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get profileTitle;

  /// No description provided for @specialistProfileTitle.
  ///
  /// In ru, this message translates to:
  /// **'Анкета мастера'**
  String get specialistProfileTitle;

  /// No description provided for @roleClient.
  ///
  /// In ru, this message translates to:
  /// **'Я заказчик'**
  String get roleClient;

  /// No description provided for @roleSpecialist.
  ///
  /// In ru, this message translates to:
  /// **'Я специалист'**
  String get roleSpecialist;

  /// No description provided for @switchRoleTitle.
  ///
  /// In ru, this message translates to:
  /// **'Кто вы'**
  String get switchRoleTitle;

  /// No description provided for @roleSpecialistOn.
  ///
  /// In ru, this message translates to:
  /// **'Теперь вы мастер. Заказы — на первой вкладке, услуги и цены — в анкете ниже'**
  String get roleSpecialistOn;

  /// No description provided for @becomeSpecialistPromo.
  ///
  /// In ru, this message translates to:
  /// **'Умеете чинить, убирать или учить? Выберите «{role}» выше и находите заказы. Отклик платный, цену видно заранее'**
  String becomeSpecialistPromo(String role);

  /// No description provided for @editName.
  ///
  /// In ru, this message translates to:
  /// **'Изменить имя'**
  String get editName;

  /// No description provided for @editProfile.
  ///
  /// In ru, this message translates to:
  /// **'Услуги, цены, фото работ'**
  String get editProfile;

  /// No description provided for @settingsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get settingsTitle;

  /// No description provided for @languageSetting.
  ///
  /// In ru, this message translates to:
  /// **'Язык'**
  String get languageSetting;

  /// No description provided for @themeSetting.
  ///
  /// In ru, this message translates to:
  /// **'Оформление'**
  String get themeSetting;

  /// No description provided for @themeLight.
  ///
  /// In ru, this message translates to:
  /// **'Светлая'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ru, this message translates to:
  /// **'Тёмная'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In ru, this message translates to:
  /// **'Авто'**
  String get themeSystem;

  /// No description provided for @deleteAccount.
  ///
  /// In ru, this message translates to:
  /// **'Удалить аккаунт'**
  String get deleteAccount;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Телефон, имя, ссылки на Instagram и Telegram удалятся, сообщения и отклики сотрутся, активные заказы отменятся. Оставшиеся отклики пропадут. Вернуть аккаунт нельзя.'**
  String get deleteAccountConfirm;

  /// No description provided for @accountDeleted.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт удалён'**
  String get accountDeleted;

  /// No description provided for @privacyPolicy.
  ///
  /// In ru, this message translates to:
  /// **'Политика конфиденциальности'**
  String get privacyPolicy;

  /// No description provided for @linkOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть ссылку'**
  String get linkOpenFailed;

  /// No description provided for @nameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Имя'**
  String get nameLabel;

  /// No description provided for @nameInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Введите имя: от 2 букв, без номера телефона'**
  String get nameInvalid;

  /// No description provided for @bioLabel.
  ///
  /// In ru, this message translates to:
  /// **'О себе'**
  String get bioLabel;

  /// No description provided for @experienceLabel.
  ///
  /// In ru, this message translates to:
  /// **'Опыт, лет'**
  String get experienceLabel;

  /// No description provided for @radiusLabel.
  ///
  /// In ru, this message translates to:
  /// **'Как далеко выезжаете, км'**
  String get radiusLabel;

  /// No description provided for @baseLocationLabel.
  ///
  /// In ru, this message translates to:
  /// **'Откуда выезжаете'**
  String get baseLocationLabel;

  /// No description provided for @baseLocationHint.
  ///
  /// In ru, this message translates to:
  /// **'От этого места считаем расстояние до заказа'**
  String get baseLocationHint;

  /// No description provided for @baseLocationSet.
  ///
  /// In ru, this message translates to:
  /// **'Место указано'**
  String get baseLocationSet;

  /// No description provided for @baseLocationAtCity.
  ///
  /// In ru, this message translates to:
  /// **'Центр города: {city}'**
  String baseLocationAtCity(String city);

  /// No description provided for @baseLocationUnset.
  ///
  /// In ru, this message translates to:
  /// **'Не указано. Подобрать заказы рядом мы не сможем'**
  String get baseLocationUnset;

  /// No description provided for @baseLocationCityCenter.
  ///
  /// In ru, this message translates to:
  /// **'Взять центр города'**
  String get baseLocationCityCenter;

  /// No description provided for @baseLocationNoCity.
  ///
  /// In ru, this message translates to:
  /// **'Сначала выберите город'**
  String get baseLocationNoCity;

  /// No description provided for @baseLocationNoCenter.
  ///
  /// In ru, this message translates to:
  /// **'Для этого города центр пока не задан'**
  String get baseLocationNoCenter;

  /// No description provided for @availabilityLabel.
  ///
  /// In ru, this message translates to:
  /// **'Принимаю заказы'**
  String get availabilityLabel;

  /// No description provided for @availabilityHint.
  ///
  /// In ru, this message translates to:
  /// **'Выключите, если сейчас заняты: клиенты увидят «Не принимает заказы»'**
  String get availabilityHint;

  /// No description provided for @cityLabel.
  ///
  /// In ru, this message translates to:
  /// **'Город'**
  String get cityLabel;

  /// No description provided for @myServices.
  ///
  /// In ru, this message translates to:
  /// **'Мои услуги'**
  String get myServices;

  /// No description provided for @noServicesHint.
  ///
  /// In ru, this message translates to:
  /// **'Услуг пока нет. Добавьте хотя бы одну: без услуг заказы в ленту не приходят.'**
  String get noServicesHint;

  /// No description provided for @allServicesAdded.
  ///
  /// In ru, this message translates to:
  /// **'Все услуги уже добавлены'**
  String get allServicesAdded;

  /// No description provided for @serviceCategoryOff.
  ///
  /// In ru, this message translates to:
  /// **'Услуга отключена'**
  String get serviceCategoryOff;

  /// No description provided for @addService.
  ///
  /// In ru, this message translates to:
  /// **'Добавить услугу'**
  String get addService;

  /// No description provided for @deleteService.
  ///
  /// In ru, this message translates to:
  /// **'Удалить услугу'**
  String get deleteService;

  /// No description provided for @deleteServiceConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить услугу «{name}»? Заказы на неё перестанут приходить в ленту.'**
  String deleteServiceConfirm(String name);

  /// No description provided for @serviceCategory.
  ///
  /// In ru, this message translates to:
  /// **'Услуга'**
  String get serviceCategory;

  /// No description provided for @servicePriceFrom.
  ///
  /// In ru, this message translates to:
  /// **'Цена от, сомони'**
  String get servicePriceFrom;

  /// No description provided for @servicePriceInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Укажите цену цифрами, больше нуля'**
  String get servicePriceInvalid;

  /// No description provided for @servicePriceUnit.
  ///
  /// In ru, this message translates to:
  /// **'За что цена'**
  String get servicePriceUnit;

  /// No description provided for @priceUnitProject.
  ///
  /// In ru, this message translates to:
  /// **'за работу'**
  String get priceUnitProject;

  /// No description provided for @priceUnitHour.
  ///
  /// In ru, this message translates to:
  /// **'в час'**
  String get priceUnitHour;

  /// No description provided for @priceUnitM2.
  ///
  /// In ru, this message translates to:
  /// **'за м²'**
  String get priceUnitM2;

  /// No description provided for @priceUnitItem.
  ///
  /// In ru, this message translates to:
  /// **'за штуку'**
  String get priceUnitItem;

  /// No description provided for @myPortfolio.
  ///
  /// In ru, this message translates to:
  /// **'Фото моих работ'**
  String get myPortfolio;

  /// No description provided for @noPortfolioHint.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте фото своих работ: по ним клиенты выбирают мастера.'**
  String get noPortfolioHint;

  /// No description provided for @portfolioLimit.
  ///
  /// In ru, this message translates to:
  /// **'Уже 10 фото. Удалите одно, чтобы добавить новое.'**
  String get portfolioLimit;

  /// No description provided for @deletePhotoConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить это фото из анкеты?'**
  String get deletePhotoConfirm;

  /// No description provided for @profileSaved.
  ///
  /// In ru, this message translates to:
  /// **'Анкета сохранена'**
  String get profileSaved;

  /// No description provided for @profileUnsavedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Анкета не сохранена'**
  String get profileUnsavedTitle;

  /// No description provided for @profileUnsavedMessage.
  ///
  /// In ru, this message translates to:
  /// **'Если выйти сейчас, изменения пропадут.'**
  String get profileUnsavedMessage;

  /// No description provided for @profileUnsavedStay.
  ///
  /// In ru, this message translates to:
  /// **'Остаться'**
  String get profileUnsavedStay;

  /// No description provided for @profileUnsavedLeave.
  ///
  /// In ru, this message translates to:
  /// **'Выйти без сохранения'**
  String get profileUnsavedLeave;

  /// No description provided for @numberRange.
  ///
  /// In ru, this message translates to:
  /// **'Число от {min} до {max}'**
  String numberRange(int min, int max);

  /// No description provided for @guestProfileTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вы ещё не вошли'**
  String get guestProfileTitle;

  /// No description provided for @guestProfileMessage.
  ///
  /// In ru, this message translates to:
  /// **'Войдите по номеру телефона, чтобы публиковать заказы и писать мастерам. Пароль не нужен.'**
  String get guestProfileMessage;

  /// No description provided for @reportTitle.
  ///
  /// In ru, this message translates to:
  /// **'Пожаловаться'**
  String get reportTitle;

  /// No description provided for @reportReasonLabel.
  ///
  /// In ru, this message translates to:
  /// **'Причина'**
  String get reportReasonLabel;

  /// No description provided for @reportReasonSpam.
  ///
  /// In ru, this message translates to:
  /// **'Спам'**
  String get reportReasonSpam;

  /// No description provided for @reportReasonFraud.
  ///
  /// In ru, this message translates to:
  /// **'Мошенничество'**
  String get reportReasonFraud;

  /// No description provided for @reportReasonAbuse.
  ///
  /// In ru, this message translates to:
  /// **'Оскорбления'**
  String get reportReasonAbuse;

  /// No description provided for @reportReasonOther.
  ///
  /// In ru, this message translates to:
  /// **'Другое'**
  String get reportReasonOther;

  /// No description provided for @reportCommentLabel.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий (необязательно)'**
  String get reportCommentLabel;

  /// No description provided for @reportSubmit.
  ///
  /// In ru, this message translates to:
  /// **'Отправить жалобу'**
  String get reportSubmit;

  /// No description provided for @reportSubmitted.
  ///
  /// In ru, this message translates to:
  /// **'Жалоба отправлена. Мы её проверим.'**
  String get reportSubmitted;

  /// No description provided for @errorNetwork.
  ///
  /// In ru, this message translates to:
  /// **'Нет связи. Проверьте интернет'**
  String get errorNetwork;

  /// No description provided for @errorRateLimit.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много попыток. Подождите минуту.'**
  String get errorRateLimit;

  /// No description provided for @errorRateLimitMinutes.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много попыток. Повторите через {minutes} мин.'**
  String errorRateLimitMinutes(int minutes);

  /// No description provided for @errorRateLimitHours.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много попыток. Повторите через {hours} ч.'**
  String errorRateLimitHours(int hours);

  /// No description provided for @errorValidation.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте введённые данные'**
  String get errorValidation;

  /// No description provided for @errorNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Здесь ничего нет. Возможно, это уже удалили'**
  String get errorNotFound;

  /// No description provided for @errorUnauthorized.
  ///
  /// In ru, this message translates to:
  /// **'Вход больше не действует. Войдите снова.'**
  String get errorUnauthorized;

  /// No description provided for @errorUnknown.
  ///
  /// In ru, this message translates to:
  /// **'Не получилось. Попробуйте ещё раз'**
  String get errorUnknown;

  /// No description provided for @errorServer.
  ///
  /// In ru, this message translates to:
  /// **'Сервис временно не отвечает. Попробуйте чуть позже.'**
  String get errorServer;

  /// No description provided for @errorOtpUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас не можем отправить код, вход временно недоступен. Попробуйте позже. Каталог и мастера доступны без входа.'**
  String get errorOtpUnavailable;

  /// No description provided for @errorForbidden.
  ///
  /// In ru, this message translates to:
  /// **'Это действие вам недоступно'**
  String get errorForbidden;

  /// No description provided for @errorAccountBlocked.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт заблокирован.'**
  String get errorAccountBlocked;

  /// No description provided for @errorPhotoPick.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть фото. Проверьте доступ к камере и галерее.'**
  String get errorPhotoPick;

  /// No description provided for @actionNotDone.
  ///
  /// In ru, this message translates to:
  /// **'Не получилось: «{action}». {reason}'**
  String actionNotDone(String action, String reason);

  /// No description provided for @errorConflict.
  ///
  /// In ru, this message translates to:
  /// **'Это уже сделано. Обновите экран.'**
  String get errorConflict;

  /// No description provided for @errorRequestId.
  ///
  /// In ru, this message translates to:
  /// **'Код запроса: {code}'**
  String errorRequestId(Object code);

  /// No description provided for @ordersFeedCardClient.
  ///
  /// In ru, this message translates to:
  /// **'Клиент: {name}'**
  String ordersFeedCardClient(String name);

  /// No description provided for @distanceKm.
  ///
  /// In ru, this message translates to:
  /// **'{km} км'**
  String distanceKm(String km);

  /// No description provided for @splashPlumbing.
  ///
  /// In ru, this message translates to:
  /// **'Сантехники'**
  String get splashPlumbing;

  /// No description provided for @splashElectric.
  ///
  /// In ru, this message translates to:
  /// **'Электрики'**
  String get splashElectric;

  /// No description provided for @splashCleaning.
  ///
  /// In ru, this message translates to:
  /// **'Уборка'**
  String get splashCleaning;

  /// No description provided for @splashTutors.
  ///
  /// In ru, this message translates to:
  /// **'Репетиторы'**
  String get splashTutors;

  /// No description provided for @splashAppliances.
  ///
  /// In ru, this message translates to:
  /// **'Бытовая техника'**
  String get splashAppliances;

  /// No description provided for @splashRepair.
  ///
  /// In ru, this message translates to:
  /// **'Мелкий ремонт'**
  String get splashRepair;

  /// No description provided for @tabResponses.
  ///
  /// In ru, this message translates to:
  /// **'Отклики'**
  String get tabResponses;

  /// No description provided for @errorPaymentRequired.
  ///
  /// In ru, this message translates to:
  /// **'Сначала нужна оплата'**
  String get errorPaymentRequired;

  /// No description provided for @responsesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отклики'**
  String get responsesTitle;

  /// No description provided for @responsesHint.
  ///
  /// In ru, this message translates to:
  /// **'Один заказ стоит один отклик. Чат и контакты после отклика бесплатные.'**
  String get responsesHint;

  /// No description provided for @plansTitle.
  ///
  /// In ru, this message translates to:
  /// **'Пакеты откликов'**
  String get plansTitle;

  /// No description provided for @buyPlan.
  ///
  /// In ru, this message translates to:
  /// **'Купить'**
  String get buyPlan;

  /// No description provided for @openPlans.
  ///
  /// In ru, this message translates to:
  /// **'Посмотреть пакеты'**
  String get openPlans;

  /// No description provided for @paymentsUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Оплата временно недоступна. Попробуйте позже.'**
  String get paymentsUnavailable;

  /// No description provided for @companyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Тариф для компаний'**
  String get companyTitle;

  /// No description provided for @companyHint.
  ///
  /// In ru, this message translates to:
  /// **'Отклики без лимита. Цена договорная: оставьте заявку, и мы позвоним.'**
  String get companyHint;

  /// No description provided for @companyRequest.
  ///
  /// In ru, this message translates to:
  /// **'Оставить заявку'**
  String get companyRequest;

  /// No description provided for @companyComment.
  ///
  /// In ru, this message translates to:
  /// **'Название компании и чем занимаетесь'**
  String get companyComment;

  /// No description provided for @companySent.
  ///
  /// In ru, this message translates to:
  /// **'Заявка отправлена. Мы позвоним'**
  String get companySent;

  /// No description provided for @purchasesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Мои оплаты'**
  String get purchasesTitle;

  /// No description provided for @purchaseChat.
  ///
  /// In ru, this message translates to:
  /// **'Чат с мастером'**
  String get purchaseChat;

  /// No description provided for @purchasePending.
  ///
  /// In ru, this message translates to:
  /// **'Ждёт подтверждения'**
  String get purchasePending;

  /// No description provided for @purchasePaid.
  ///
  /// In ru, this message translates to:
  /// **'Оплачено'**
  String get purchasePaid;

  /// No description provided for @purchaseRejected.
  ///
  /// In ru, this message translates to:
  /// **'Отклонено'**
  String get purchaseRejected;

  /// No description provided for @purchaseSent.
  ///
  /// In ru, this message translates to:
  /// **'Заявка создана. Переведите деньги по реквизитам'**
  String get purchaseSent;

  /// No description provided for @paymentTransferTitle.
  ///
  /// In ru, this message translates to:
  /// **'Переведите деньги по реквизитам'**
  String get paymentTransferTitle;

  /// No description provided for @paymentTransferHint.
  ///
  /// In ru, this message translates to:
  /// **'Мы увидим перевод и подтвердим оплату. Придёт уведомление.'**
  String get paymentTransferHint;

  /// No description provided for @chatPaymentTitle.
  ///
  /// In ru, this message translates to:
  /// **'Написать мастеру'**
  String get chatPaymentTitle;

  /// No description provided for @chatPaymentPending.
  ///
  /// In ru, this message translates to:
  /// **'Ждём ваш перевод. После подтверждения чат откроется.'**
  String get chatPaymentPending;

  /// No description provided for @noResponsesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отклики закончились'**
  String get noResponsesTitle;

  /// No description provided for @noResponsesMessage.
  ///
  /// In ru, this message translates to:
  /// **'Купите пакет, чтобы откликнуться. Текст отклика сохранится.'**
  String get noResponsesMessage;

  /// No description provided for @bidCostNotice.
  ///
  /// In ru, this message translates to:
  /// **'Спишется 1 отклик из пакета. Он не возвращается.'**
  String get bidCostNotice;

  /// No description provided for @bidHintRejected.
  ///
  /// In ru, this message translates to:
  /// **'Клиент выбрал другого мастера. Отклик не возвращается'**
  String get bidHintRejected;

  /// No description provided for @bidHintRefunded.
  ///
  /// In ru, this message translates to:
  /// **'Оплата за отклик возвращена'**
  String get bidHintRefunded;

  /// No description provided for @responsesLeft.
  ///
  /// In ru, this message translates to:
  /// **'Осталось откликов: {count}'**
  String responsesLeft(int count);

  /// No description provided for @companyActive.
  ///
  /// In ru, this message translates to:
  /// **'Тариф компании до {date}'**
  String companyActive(String date);

  /// No description provided for @paymentTransferAmount.
  ///
  /// In ru, this message translates to:
  /// **'Переведите {amount} сомони'**
  String paymentTransferAmount(String amount);

  /// No description provided for @chatPaymentIntro.
  ///
  /// In ru, this message translates to:
  /// **'Чтобы написать этому мастеру, заплатите {amount} сомони один раз. Дальше переписка бесплатная.'**
  String chatPaymentIntro(String amount);

  /// No description provided for @chatPaymentAction.
  ///
  /// In ru, this message translates to:
  /// **'Оплатить {amount} сомони'**
  String chatPaymentAction(String amount);

  /// No description provided for @planTerms.
  ///
  /// In ru, this message translates to:
  /// **'Откликов: {count}. Цена: {amount} сомони'**
  String planTerms(int count, String amount);

  /// No description provided for @bidCostCompany.
  ///
  /// In ru, this message translates to:
  /// **'Тариф компании действует: отклик из пакета не спишется.'**
  String get bidCostCompany;

  /// No description provided for @bidResponsesUnknown.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось узнать, сколько откликов осталось. Повторите, чтобы отправить отклик.'**
  String get bidResponsesUnknown;

  /// No description provided for @chatPaymentPaid.
  ///
  /// In ru, this message translates to:
  /// **'Оплата подтверждена, чат открыт.'**
  String get chatPaymentPaid;

  /// No description provided for @chatPaymentRejected.
  ///
  /// In ru, this message translates to:
  /// **'Прошлую оплату не подтвердили.'**
  String get chatPaymentRejected;

  /// No description provided for @approvalPendingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Анкета на проверке'**
  String get approvalPendingTitle;

  /// No description provided for @approvalPendingHint.
  ///
  /// In ru, this message translates to:
  /// **'Когда её одобрят, клиенты увидят вас и вы сможете откликаться. Придёт уведомление.'**
  String get approvalPendingHint;

  /// No description provided for @approvalDeclinedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Анкету не одобрили'**
  String get approvalDeclinedTitle;

  /// No description provided for @approvalDeclinedHint.
  ///
  /// In ru, this message translates to:
  /// **'Исправьте анкету и сохраните её: мы проверим снова. До одобрения откликаться нельзя.'**
  String get approvalDeclinedHint;

  /// No description provided for @approvalMissing.
  ///
  /// In ru, this message translates to:
  /// **'Мы проверяем услуги, раздел «О себе» и фото работ. Ещё не заполнено: {items}.'**
  String approvalMissing(String items);

  /// No description provided for @packsUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Купить пакет сейчас нельзя: оплата временно недоступна. Попробуйте позже.'**
  String get packsUnavailable;
}

class _AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const _AppL10nDelegate();

  @override
  Future<AppL10n> load(Locale locale) {
    return SynchronousFuture<AppL10n>(lookupAppL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ru', 'tg'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppL10nDelegate old) => false;
}

AppL10n lookupAppL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ru':
      return AppL10nRu();
    case 'tg':
      return AppL10nTg();
  }

  throw FlutterError(
    'AppL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
