/**
 * Demo-данные для работы лендинга без бэкенда (docs/api-contract.md, «Demo-режим»).
 * ВСЕ анкеты вымышленные — это примеры. В UI обязательно помечается:
 * «Примеры анкет — сервис запускается».
 */

import { CITIES, ROOT_CATEGORIES, categoryLeafSlugs, findCategory } from "./catalog";
import type {
  Category,
  City,
  SpecialistCard,
  SpecialistProfile,
} from "./types";

/** Детерминированный UUID-подобный id для demo-сущностей (не реальные UUID бэкенда). */
export function demoId(kind: string, slug: string): string {
  const input = `${kind}:${slug}`;
  let h1 = 0x811c9dc5;
  let h2 = 0x01000193;
  for (let i = 0; i < input.length; i++) {
    h1 = Math.imul(h1 ^ input.charCodeAt(i), 0x01000193) >>> 0;
    h2 = Math.imul(h2 + input.charCodeAt(i), 0x85ebca6b) >>> 0;
  }
  const hex = (n: number) => n.toString(16).padStart(8, "0");
  const raw = hex(h1) + hex(h2) + hex(h1 ^ h2) + hex((h1 + h2) >>> 0);
  return `${raw.slice(0, 8)}-${raw.slice(8, 12)}-7${raw.slice(13, 16)}-8${raw.slice(17, 20)}-${raw.slice(20, 32)}`;
}

const cityRef = (slug: string) => {
  const city = CITIES.find((c) => c.slug === slug)!;
  return { id: demoId("city", slug), slug, name_ru: city.name.ru };
};

const svc = (categorySlug: string, priceFrom: string, unit: "project" | "hour" | "m2" | "item" = "project") => ({
  category_id: demoId("category", categorySlug),
  category_slug: categorySlug,
  price_from_tjs: priceFrom,
  price_unit: unit,
});

const review = (n: number, specialistKey: string, rating: number, comment: string, clientName: string, date: string) => ({
  id: demoId("review", `${specialistKey}-${n}`),
  rating,
  comment,
  client_name: clientName,
  created_at: date,
});

/**
 * 12 вымышленных анкет. Имена — обычные таджикские/русские,
 * совпадения с реальными людьми случайны.
 */
export const DEMO_SPECIALISTS: SpecialistProfile[] = [
  {
    id: demoId("specialist", "daler-rahimov"),
    name: "Далер Рахимов",
    avatar_url: null,
    bio: "Сантехник с 12-летним стажем. Устраняю течи, меняю смесители и трубы, устанавливаю водонагреватели. Работаю по всему Душанбе, приезжаю в день заявки.",
    experience_years: 12,
    is_verified_passport: true,
    rating_avg: "4.90",
    reviews_count: 87,
    completed_orders_count: 154,
    is_available: true,
    city: cityRef("dushanbe"),
    services: [
      svc("santekhniki", "50.00"),
      svc("ustanovka-vodonagrevateley", "150.00"),
      svc("prochistka-kanalizatsii", "100.00"),
    ],
    portfolio: [],
    reviews: [
      review(1, "daler", 5, "Приехал через час, быстро заменил смеситель, всё аккуратно. Рекомендую!", "Азиза", "2025-11-12T10:00:00Z"),
      review(2, "daler", 5, "Установил бойлер, объяснил как пользоваться. Цена как договаривались.", "Виктор", "2025-10-28T14:30:00Z"),
    ],
  },
  {
    id: demoId("specialist", "firdavs-nazarov"),
    name: "Фирдавс Назаров",
    avatar_url: null,
    bio: "Электрик. Розетки, выключатели, щитки, проводка в квартирах и домах. Нахожу причины замыканий, работаю с материалом заказчика или своим.",
    experience_years: 8,
    is_verified_passport: true,
    rating_avg: "4.80",
    reviews_count: 64,
    completed_orders_count: 120,
    is_available: true,
    city: cityRef("dushanbe"),
    services: [svc("elektriki", "40.00")],
    portfolio: [],
    reviews: [
      review(1, "firdavs", 5, "Сделал проводку на кухне, всё работает, убрал за собой.", "Мадина", "2025-11-02T09:00:00Z"),
    ],
  },
  {
    id: demoId("specialist", "rustam-aminov"),
    name: "Рустам Аминов",
    avatar_url: null,
    bio: "Ремонт стиральных машин и холодильников всех марок. Диагностика бесплатно при ремонте. Гарантия на работу 3 месяца.",
    experience_years: 10,
    is_verified_passport: true,
    rating_avg: "4.90",
    reviews_count: 112,
    completed_orders_count: 230,
    is_available: true,
    city: cityRef("dushanbe"),
    services: [svc("stiralnye-mashiny", "80.00"), svc("holodilniki", "100.00")],
    portfolio: [],
    reviews: [
      review(1, "rustam", 5, "Машинка не отжимала — заменил насос за час. Спасибо!", "Зарина", "2025-11-20T16:00:00Z"),
      review(2, "rustam", 5, "Холодильник снова морозит. Честная цена, без навязанных услуг.", "Олег", "2025-10-15T11:00:00Z"),
    ],
  },
  {
    id: demoId("specialist", "sergey-ivanov"),
    name: "Сергей Иванов",
    avatar_url: null,
    bio: "Установка и обслуживание кондиционеров, ремонт телевизоров и мелкой техники. Заправка фреоном, чистка сплит-систем.",
    experience_years: 9,
    is_verified_passport: true,
    rating_avg: "4.70",
    reviews_count: 58,
    completed_orders_count: 96,
    is_available: true,
    city: cityRef("dushanbe"),
    services: [svc("konditsionery", "200.00"), svc("televizory-i-melkaya-tehnika", "60.00")],
    portfolio: [],
    reviews: [
      review(1, "sergey", 5, "Почистил кондиционер, стало тихо и холодно. Приехал вовремя.", "Дильноза", "2025-09-30T12:00:00Z"),
    ],
  },
  {
    id: demoId("specialist", "manizha-saidova"),
    name: "Манижа Саидова",
    avatar_url: null,
    bio: "Уборка квартир и домов: поддерживающая, генеральная, после ремонта. Мойка окон, химчистка диванов и ковров. Свои средства и инвентарь.",
    experience_years: 5,
    is_verified_passport: true,
    rating_avg: "4.90",
    reviews_count: 73,
    completed_orders_count: 140,
    is_available: true,
    city: cityRef("dushanbe"),
    services: [
      svc("uborka-kvartir", "100.00"),
      svc("generalnaya-uborka", "250.00"),
      svc("moyka-okon", "15.00", "item"),
      svc("himchistka-mebeli", "120.00"),
    ],
    portfolio: [],
    reviews: [
      review(1, "manizha", 5, "Квартира блестит! Генеральная уборка на 5+", "Наталья", "2025-11-18T08:00:00Z"),
      review(2, "manizha", 5, "Отмыла диван от пятен, как новый.", "Фаррух", "2025-10-05T15:00:00Z"),
    ],
  },
  {
    id: demoId("specialist", "bahrom-karimov"),
    name: "Бахром Каримов",
    avatar_url: null,
    bio: "Усто на час: сборка мебели, навеска полок и карнизов, установка дверей и замков, любой мелкий ремонт по дому. Свой инструмент.",
    experience_years: 7,
    is_verified_passport: true,
    rating_avg: "4.80",
    reviews_count: 49,
    completed_orders_count: 88,
    is_available: true,
    city: cityRef("dushanbe"),
    services: [
      svc("sborka-mebeli", "80.00"),
      svc("melkiy-remont", "50.00", "hour"),
      svc("naveshka-polok-i-karnizov", "30.00", "item"),
      svc("ustanovka-dverey", "200.00"),
    ],
    portfolio: [],
    reviews: [
      review(1, "bahrom", 5, "Собрал шкаф-купе и кухню за день. Мастер золотые руки.", "Ирина", "2025-11-08T13:00:00Z"),
    ],
  },
  {
    id: demoId("specialist", "shahnoza-yusupova"),
    name: "Шахноза Юсупова",
    avatar_url: null,
    bio: "Репетитор по математике, русскому и английскому языкам. Подготовка к экзаменам, олимпиадам и поступлению. Занятия у себя, у ученика или онлайн.",
    experience_years: 6,
    is_verified_passport: true,
    rating_avg: "5.00",
    reviews_count: 41,
    completed_orders_count: 60,
    is_available: true,
    city: cityRef("dushanbe"),
    services: [
      svc("matematika", "60.00", "hour"),
      svc("russkiy-yazyk", "50.00", "hour"),
      svc("angliyskiy-yazyk", "60.00", "hour"),
    ],
    portfolio: [],
    reviews: [
      review(1, "shahnoza", 5, "Дочь подтянула математику с тройки до пятёрки за два месяца.", "Сабина", "2025-11-25T17:00:00Z"),
      review(2, "shahnoza", 5, "Отличный преподаватель английского, ребёнок занимается с удовольствием.", "Дмитрий", "2025-10-20T18:00:00Z"),
    ],
  },
  {
    id: demoId("specialist", "jamshed-kurbonov"),
    name: "Джамшед Курбонов",
    avatar_url: null,
    bio: "Автоинструктор, стаж вождения 14 лет. Подготовка к экзамену в ГАИ, вождение по городу, механика и автомат. Спокойный, терпеливый.",
    experience_years: 14,
    is_verified_passport: true,
    rating_avg: "4.90",
    reviews_count: 66,
    completed_orders_count: 130,
    is_available: true,
    city: cityRef("dushanbe"),
    services: [svc("avtoinstruktory", "100.00", "hour")],
    portfolio: [],
    reviews: [
      review(1, "jamshed", 5, "Сдала на права с первого раза! Джамшед очень спокойный инструктор.", "Нигора", "2025-11-10T10:00:00Z"),
    ],
  },
  {
    id: demoId("specialist", "alexey-smirnov"),
    name: "Алексей Смирнов",
    avatar_url: null,
    bio: "Сантехник-электрик в Худжанде. Универсальный мастер: и кран поменять, и розетку подключить. Работаю по городу и пригороду.",
    experience_years: 11,
    is_verified_passport: true,
    rating_avg: "4.80",
    reviews_count: 52,
    completed_orders_count: 97,
    is_available: true,
    city: cityRef("khujand"),
    services: [svc("santekhniki", "45.00"), svc("elektriki", "40.00")],
    portfolio: [],
    reviews: [
      review(1, "alexey", 5, "Быстро устранил течь под ванной, взял недорого.", "Гульнора", "2025-11-01T09:30:00Z"),
    ],
  },
  {
    id: demoId("specialist", "nigina-mirzoeva"),
    name: "Нигина Мирзоева",
    avatar_url: null,
    bio: "Уборка квартир и химчистка мебели в Худжанде. Аккуратная, пунктуальная. Проверка паспорта на модерации.",
    experience_years: 4,
    is_verified_passport: false,
    rating_avg: "4.60",
    reviews_count: 23,
    completed_orders_count: 40,
    is_available: true,
    city: cityRef("khujand"),
    services: [svc("uborka-kvartir", "80.00"), svc("himchistka-mebeli", "100.00")],
    portfolio: [],
    reviews: [
      review(1, "nigina", 5, "Хорошо убрала двушку, приехала со своими средствами.", "Тимур", "2025-10-12T12:00:00Z"),
    ],
  },
  {
    id: demoId("specialist", "umed-sangov"),
    name: "Умед Сангов",
    avatar_url: null,
    bio: "Мастер по кондиционерам и холодильникам в Худжанде. Установка сплит-систем, заправка, ремонт. Гарантия на монтаж 6 месяцев.",
    experience_years: 8,
    is_verified_passport: true,
    rating_avg: "4.70",
    reviews_count: 35,
    completed_orders_count: 71,
    is_available: true,
    city: cityRef("khujand"),
    services: [svc("konditsionery", "180.00"), svc("holodilniki", "90.00")],
    portfolio: [],
    reviews: [
      review(1, "umed", 5, "Установил два кондиционера за день, всё чисто и аккуратно.", "Парвиз", "2025-09-18T14:00:00Z"),
    ],
  },
  {
    id: demoId("specialist", "olga-petrova"),
    name: "Ольга Петрова",
    avatar_url: null,
    bio: "Репетитор английского и русского языков в Бохтаре. Школьная программа, разговорный английский, подготовка к экзаменам.",
    experience_years: 9,
    is_verified_passport: true,
    rating_avg: "4.90",
    reviews_count: 38,
    completed_orders_count: 55,
    is_available: true,
    city: cityRef("bokhtar"),
    services: [svc("angliyskiy-yazyk", "50.00", "hour"), svc("russkiy-yazyk", "45.00", "hour")],
    portfolio: [],
    reviews: [
      review(1, "olga", 5, "Сын стал уверенно говорить по-английски. Спасибо!", "Лола", "2025-11-05T16:30:00Z"),
    ],
  },
];

export interface DemoSpecialistFilter {
  citySlug?: string;
  categorySlug?: string;
}

export function getDemoSpecialists(filter: DemoSpecialistFilter = {}): SpecialistCard[] {
  const leafSlugs = filter.categorySlug
    ? (() => {
        const category = findCategory(filter.categorySlug);
        return category ? categoryLeafSlugs(category) : null;
      })()
    : null;
  if (filter.categorySlug && !leafSlugs) return [];

  return DEMO_SPECIALISTS.filter((specialist) => {
    if (filter.citySlug && specialist.city?.slug !== filter.citySlug) return false;
    if (leafSlugs) {
      return specialist.services.some(
        (service) => service.category_slug && leafSlugs.includes(service.category_slug),
      );
    }
    return true;
  }).sort((a, b) => Number(b.rating_avg) - Number(a.rating_avg));
}

export function getDemoSpecialist(id: string): SpecialistProfile | undefined {
  return DEMO_SPECIALISTS.find((specialist) => specialist.id === id);
}

/** Каталог городов в формате API-контракта (GET /catalog/cities). */
export function demoCities(): City[] {
  return CITIES.map((city) => ({
    id: demoId("city", city.slug),
    slug: city.slug,
    name_ru: city.name.ru,
    center_lat: city.centerLat,
    center_lng: city.centerLng,
    districts: city.districts.map((district) => ({
      id: demoId("district", `${city.slug}/${district.slug}`),
      name_ru: district.name.ru,
    })),
  }));
}

/** Дерево категорий в формате API-контракта (GET /catalog/categories). */
export function demoCategories(): Category[] {
  const map = (category: (typeof ROOT_CATEGORIES)[number], parentId: string | null, sortOrder: number): Category => {
    const id = demoId("category", category.slug);
    const lead = Number(category.leadPriceTjs);
    return {
      id,
      parent_id: parentId,
      slug: category.slug,
      name_ru: category.name.ru,
      icon_svg: null,
      lead_price_tjs: category.leadPriceTjs,
      contact_open_price_tjs: (lead + 2).toFixed(2),
      sort_order: sortOrder,
      children: category.children.map((child, index) => map(child, id, index)),
    };
  };
  return ROOT_CATEGORIES.map((root, index) => map(root, null, index));
}