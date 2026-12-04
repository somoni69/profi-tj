/**
 * Словари интерфейса ru/tg (AGENTS.md п.7). Таджикские строки каталога
 * (name_tg) приходят из сидера бэкенда через fixture контрактного теста.
 */

import type { Locale } from "./catalog";

export type UiLocale = Locale;

/**
 * Текущая локаль интерфейса лендинга. Страницы публикуются только на русском
 * (маршрутов /tg нет), поэтому UI-словарь и заголовок Accept-Language — ru.
 * Таджикский словарь заготовлен по AGENTS.md п.7 и включается вместе с
 * появлением tg-маршрутов: заявлять tg в SEO раньше времени нельзя.
 */
export const UI_LOCALE: UiLocale = "ru";

/** Локаль для Open Graph (формат OG/BCP-47 с подрегионом). */
export const OG_LOCALE = "ru_RU";

/**
 * Альтернативные локали для Open Graph. Пусто: tg-версий страниц не
 * существует, и объявлять их поисковику — ложный сигнал (аудит B-M12).
 */
export const OG_ALTERNATE_LOCALES: string[] = [];

const ru = {
  brand: "Profi TJ",
  tagline: "Проверенные мастера Таджикистана",
  nav: {
    categories: "Категории",
    howItWorks: "Как это работает",
    cities: "Города",
    forMasters: "Мастерам",
    privacy: "Конфиденциальность",
  },
  badge: {
    passportVerified: "Паспорт проверен",
    passportVerifiedFull: "Паспорт проверен администрацией",
  },
  demo: {
    notice: "Примеры анкет: сервис запускается",
    notLaunched: "Сервис ещё не запущен. Напишите нам в Telegram",
    notLaunchedNoLink: "Сервис ещё не запущен. Следите за обновлениями: мы скоро откроемся.",
  },
  common: {
    search: "Найти услугу",
    searchPlaceholder: "Например: починить стиральную машину",
    from: "от",
    currency: "сомони",
    reviews: "отзывов",
    yearsExperience: "лет опыта",
    ordersDone: "заказов выполнено",
    becomeMaster: "Стать мастером",
    leaveRequest: "Оставить заявку",
    send: "Отправить",
    sending: "Отправляем…",
  },
  master: {
    ctaTitle: "Станьте проверенным усто в Душанбе",
    ctaBonus: "и откликайтесь на заказы в своём городе",
  },
} as const;

type Widen<T> = T extends string ? string : { [K in keyof T]: Widen<T[K]> };

export type Dictionary = Widen<typeof ru>;

const tg: Dictionary = {
  brand: "Profi TJ",
  tagline: "Устодони санҷидашудаи Тоҷикистон",
  nav: {
    categories: "Категорияҳо",
    howItWorks: "Чӣ тавр кор мекунад",
    cities: "Шаҳрҳо",
    forMasters: "Ба устоҳо",
    privacy: "Махфият",
  },
  badge: {
    passportVerified: "Шиноснома санҷида шуд",
    passportVerifiedFull: "Шиноснома аз ҷониби маъмурият санҷида шуд",
  },
  demo: {
    notice: "Намунаи анкетаҳо: хизматрасонӣ оғоз мешавад",
    notLaunched: "Хизматрасонӣ ҳанӯз оғоз нашудааст. Ба мо дар Telegram нависед",
    notLaunchedNoLink: "Хизматрасонӣ ҳанӯз оғоз нашудааст. Навигариҳоро пайгирӣ кунед: мо ба зудӣ кушода мешавем.",
  },
  common: {
    search: "Ёфтани хизматрасонӣ",
    searchPlaceholder: "Масалан: таъмири мошини ҷомашӯӣ",
    from: "аз",
    currency: "сомонӣ",
    reviews: "шарҳҳо",
    yearsExperience: "сол таҷриба",
    ordersDone: "фармоиш иҷро шуд",
    becomeMaster: "Усто шудан",
    leaveRequest: "Дархост гузоштан",
    send: "Фиристодан",
    sending: "Фиристода истодаем…",
  },
  master: {
    ctaTitle: "Устои санҷидашуда дар Душанбе шавед",
    ctaBonus: "ва ба фармоишҳои шаҳри худ посух диҳед",
  },
};

const dictionaries: Record<UiLocale, Dictionary> = { ru, tg };

export function getDictionary(locale: UiLocale = "ru"): Dictionary {
  return dictionaries[locale];
}