/**
 * Словари интерфейса. Структура заложена под ru/tg:
 * для добавления таджикского расширить UiLocale до "ru" | "tg"
 * и добавить словарь tg (строки tg пока не пишем).
 */

import type { Locale } from "./catalog";

export type UiLocale = Locale;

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
    notice: "Примеры анкет — сервис запускается",
    notLaunched: "Сервис ещё не запущен — напишите нам в Telegram",
    notLaunchedNoLink: "Сервис ещё не запущен. Следите за обновлениями — мы скоро откроемся.",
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
    ctaBonus: "и получите 100 сомони на первые заказы",
  },
} as const;

export type Dictionary = typeof ru;

const dictionaries: Record<UiLocale, Dictionary> = { ru };

export function getDictionary(locale: UiLocale = "ru"): Dictionary {
  return dictionaries[locale];
}