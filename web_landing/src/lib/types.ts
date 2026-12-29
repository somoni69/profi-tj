/**
 * Типы API-контракта v1 (docs/api-contract.md).
 * Деньги — строки decimal ("5.00", TJS). ID — UUID-строки. Даты — ISO 8601.
 */

export type PriceUnit = "project" | "hour" | "m2" | "item";

export interface District {
  id: string;
  name_ru: string;
  name_tg?: string;
}

export interface City {
  id: string;
  slug: string;
  name_ru: string;
  name_tg?: string;
  center_lat: number;
  center_lng: number;
  districts: District[];
}

export interface Category {
  id: string;
  parent_id: string | null;
  slug: string;
  name_ru: string;
  name_tg?: string;
  icon_svg: string | null;
  sort_order: number;
  children: Category[];
}

export interface SpecialistService {
  category_id: string;
  /** Слаг категории из каталога — для demo-фильтрации и SEO. */
  category_slug: string;
  price_from_tjs: string;
  price_unit: PriceUnit;
}

export interface SpecialistCityRef {
  id: string;
  slug: string;
  name_ru: string;
  name_tg?: string;
}

export interface SpecialistCard {
  id: string;
  name: string;
  avatar_url: string | null;
  /** У мастера поле необязательное — бэкенд отдаёт null. */
  bio: string | null;
  experience_years: number;
  is_verified_passport: boolean;
  rating_avg: string;
  reviews_count: number;
  completed_orders_count: number;
  is_available: boolean;
  city: SpecialistCityRef | null;
  services: SpecialistService[];
  distance_km?: number;
}

export interface Review {
  id: string;
  rating: number;
  comment: string | null;
  client_name: string;
  created_at: string;
}

export interface PortfolioItem {
  id: string;
  url: string;
}

export interface SpecialistProfile extends SpecialistCard {
  portfolio: PortfolioItem[];
  reviews: Review[];
}

export interface PaginationMeta {
  current_page: number;
  last_page: number;
  per_page: number;
  total: number;
}

export interface Paginated<T> {
  data: T[];
  meta: PaginationMeta;
}

/**
 * Признак усечения каталога: страниц в выдаче больше, чем мы успеваем
 * догрузить (потолок запросов). Молча обрезать список нельзя — UI обязан
 * сказать, что показана только часть анкет (аудит W-L4).
 */
export interface PaginationTruncation {
  /** Сколько анкет показали. */
  shown: number;
  /** Сколько анкет в каталоге всего (meta.total). */
  total: number;
  /** Сколько страниц догрузили. */
  loadedPages: number;
  /** Сколько страниц в каталоге всего (meta.last_page). */
  lastPage: number;
}

/** Заявка мастера с лендинга (предрегистрация до запуска сервиса). */
export interface MasterLead {
  name: string;
  phone: string; // +992XXXXXXXXX
  city_slug: string;
  category_slug: string;
  /** Опционально по контракту (аудит M27). */
  experience_years?: number;
  comment?: string;
}

/** Заявка заказчика с сайта. */
export interface ClientRequest {
  phone: string; // +992XXXXXXXXX
  city_slug: string;
  category_slug: string;
  description: string;
}

export type LeadSubmitStatus = "submitted" | "not_launched" | "error";

export interface LeadSubmitResult {
  status: LeadSubmitStatus;
  message?: string;
  /** Код ответа бэкенда (422/429) — для пробрасывания клиенту без подмены на 502. */
  httpStatus?: number;
  retryAfter?: string;
}

/** Результат запроса с указанием источника данных (API или demo). */
export interface ApiResult<T> {
  data: T;
  source: "api" | "demo";
  /** Заполняется, если список пришлось обрезать (см. PaginationTruncation). */
  truncated?: PaginationTruncation;
}