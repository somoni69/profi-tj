/**
 * Статический каталог Profi TJ — идентичен сидеру бэкенда
 * (TajikistanCatalogSeeder): 6 городов, районы Душанбе,
 * 5 корневых категорий с подкатегориями и ценами откликов (TJS).
 *
 * Локализация: структура словарей заложена под ru/tg.
 * Когда добавим таджикский — расширить Locale до "ru" | "tg"
 * и добавить tg-строки (сами tg-строки пока не пишем).
 */

export type Locale = "ru"; // позже: "ru" | "tg"

export type LocalizedText = Record<Locale, string>;

export interface CatalogDistrict {
  slug: string;
  name: LocalizedText;
}

export interface CatalogCity {
  slug: string;
  name: LocalizedText;
  /** Название в предложном падеже: «в Душанбе» (для SEO-заголовков). */
  nameIn: LocalizedText;
  centerLat: number;
  centerLng: number;
  districts: CatalogDistrict[];
}

export interface CatalogCategory {
  slug: string;
  name: LocalizedText;
  /** Стоимость отклика для мастера, TJS, строка decimal как в API ("5.00"). */
  leadPriceTjs: string;
  /** Ключевые слова для поиска/автокомплита (основы слов, lowercase). */
  keywords: string[];
  children: CatalogCategory[];
}

export const CITIES: CatalogCity[] = [
  {
    slug: "dushanbe",
    name: { ru: "Душанбе" },
    nameIn: { ru: "Душанбе" },
    centerLat: 38.5598,
    centerLng: 68.787,
    districts: [
      { slug: "i-somoni", name: { ru: "И. Сомони" } },
      { slug: "sino", name: { ru: "Сино" } },
      { slug: "firdavsi", name: { ru: "Фирдавси" } },
      { slug: "shohmansur", name: { ru: "Шохмансур" } },
      { slug: "103-mkr", name: { ru: "103 мкр" } },
    ],
  },
  {
    slug: "khujand",
    name: { ru: "Худжанд" },
    nameIn: { ru: "Худжанде" },
    centerLat: 40.2833,
    centerLng: 69.6333,
    districts: [],
  },
  {
    slug: "bokhtar",
    name: { ru: "Бохтар" },
    nameIn: { ru: "Бохтаре" },
    centerLat: 37.8364,
    centerLng: 68.7803,
    districts: [],
  },
  {
    slug: "kulob",
    name: { ru: "Куляб" },
    nameIn: { ru: "Кулябе" },
    centerLat: 37.9146,
    centerLng: 69.7845,
    districts: [],
  },
  {
    slug: "kanibadam",
    name: { ru: "Канибадам" },
    nameIn: { ru: "Канибадаме" },
    centerLat: 40.2946,
    centerLng: 70.2404,
    districts: [],
  },
  {
    slug: "istaravshan",
    name: { ru: "Истаравшан" },
    nameIn: { ru: "Истаравшане" },
    centerLat: 39.9106,
    centerLng: 69.0035,
    districts: [],
  },
];

export const ROOT_CATEGORIES: CatalogCategory[] = [
  {
    slug: "santekhniki-i-elektriki",
    name: { ru: "Сантехника и электрика" },
    leadPriceTjs: "5.00",
    keywords: ["сантехн", "электр", "кран", "провод", "розетк", "свет"],
    children: [
      {
        slug: "santekhniki",
        name: { ru: "Сантехники" },
        leadPriceTjs: "5.00",
        keywords: ["сантехн", "кран", "смесител", "унитаз", "труб", "потек", "раковин"],
        children: [],
      },
      {
        slug: "elektriki",
        name: { ru: "Электрики" },
        leadPriceTjs: "5.00",
        keywords: ["электр", "розетк", "провод", "выключател", "щиток", "свет", "замыкан"],
        children: [],
      },
      {
        slug: "ustanovka-vodonagrevateley",
        name: { ru: "Установка водонагревателей" },
        leadPriceTjs: "6.00",
        keywords: ["водонагревател", "бойлер", "горячая вода", "нагрев"],
        children: [],
      },
      {
        slug: "prochistka-kanalizatsii",
        name: { ru: "Прочистка канализации" },
        leadPriceTjs: "7.00",
        keywords: ["канализац", "засор", "прочистк", "слив", "труб"],
        children: [],
      },
    ],
  },
  {
    slug: "remont-tehniki",
    name: { ru: "Ремонт бытовой техники и кондиционеров" },
    leadPriceTjs: "5.00",
    keywords: ["техник", "ремонт", "кондиционер", "холодильник", "стиральн"],
    children: [
      {
        slug: "stiralnye-mashiny",
        name: { ru: "Стиральные машины" },
        leadPriceTjs: "7.00",
        keywords: ["стиральн", "машинк", "стирк", "отжим", "барабан"],
        children: [],
      },
      {
        slug: "holodilniki",
        name: { ru: "Холодильники" },
        leadPriceTjs: "8.00",
        keywords: ["холодильник", "морозилк", "фреон", "не морозит"],
        children: [],
      },
      {
        slug: "konditsionery",
        name: { ru: "Кондиционеры" },
        leadPriceTjs: "8.00",
        keywords: ["кондиционер", "сплит", "охлажд", "заправк", "gree"],
        children: [],
      },
      {
        slug: "tv-i-melkaya-tehnika",
        name: { ru: "ТВ и мелкая техника" },
        leadPriceTjs: "5.00",
        keywords: ["телевизор", "тв", "микроволновк", "пылесос", "утюг", "чайник", "мелк"],
        children: [],
      },
    ],
  },
  {
    slug: "klining",
    name: { ru: "Клининг" },
    leadPriceTjs: "4.00",
    keywords: ["клининг", "уборк", "чистот", "мойк", "химчистк"],
    children: [
      {
        slug: "uborka-kvartir",
        name: { ru: "Уборка квартир" },
        leadPriceTjs: "4.00",
        keywords: ["уборк", "квартир", "убрат", "клинер", "полы"],
        children: [],
      },
      {
        slug: "generalnaya-uborka",
        name: { ru: "Генеральная уборка" },
        leadPriceTjs: "6.00",
        keywords: ["генеральн", "уборк", "после ремонт", "глубок"],
        children: [],
      },
      {
        slug: "moyka-okon",
        name: { ru: "Мойка окон" },
        leadPriceTjs: "4.00",
        keywords: ["окн", "мойк", "стекл", "витраж"],
        children: [],
      },
      {
        slug: "himchistka-mebeli",
        name: { ru: "Химчистка мебели" },
        leadPriceTjs: "6.00",
        keywords: ["химчистк", "диван", "мебел", "ковр", "матрас", "пятн"],
        children: [],
      },
    ],
  },
  {
    slug: "usto-na-chas",
    name: { ru: "Мелкий ремонт «Усто на час»" },
    leadPriceTjs: "3.00",
    keywords: ["усто", "муж на час", "мелк", "ремонт", "мастер на час"],
    children: [
      {
        slug: "sborka-mebeli",
        name: { ru: "Сборка мебели" },
        leadPriceTjs: "4.00",
        keywords: ["сборк", "мебел", "шкаф", "кухн", "стол", "ikea"],
        children: [],
      },
      {
        slug: "melkiy-remont",
        name: { ru: "Мелкий ремонт" },
        leadPriceTjs: "3.00",
        keywords: ["мелк", "ремонт", "починит", "усто", "муж на час"],
        children: [],
      },
      {
        slug: "naveska-polok",
        name: { ru: "Навеска полок" },
        leadPriceTjs: "3.00",
        keywords: ["полк", "полоч", "навес", "карниз", "зеркал", "повесит", "просверл"],
        children: [],
      },
      {
        slug: "ustanovka-dverey",
        name: { ru: "Установка дверей" },
        leadPriceTjs: "6.00",
        keywords: ["двер", "замок", "ручк", "петл", "установк двер"],
        children: [],
      },
    ],
  },
  {
    slug: "repetitory",
    name: { ru: "Репетиторы и автоинструкторы" },
    leadPriceTjs: "5.00",
    keywords: ["репетитор", "обучен", "урок", "инструктор", "вожден"],
    children: [
      {
        slug: "matematika",
        name: { ru: "Математика" },
        leadPriceTjs: "5.00",
        keywords: ["математик", "алгебр", "геометр", "репетитор", "егэ", "экзамен"],
        children: [],
      },
      {
        slug: "angliyskiy",
        name: { ru: "Английский язык" },
        leadPriceTjs: "5.00",
        keywords: ["английск", "english", "репетитор", "язык", "ielts"],
        children: [],
      },
      {
        slug: "russkiy",
        name: { ru: "Русский язык" },
        leadPriceTjs: "5.00",
        keywords: ["русск", "репетитор", "язык", "грамот"],
        children: [],
      },
      {
        slug: "avtoinstruktory",
        name: { ru: "Автоинструкторы" },
        leadPriceTjs: "8.00",
        keywords: ["автоинструктор", "вожден", "права", "автомобил", "механик", "автошкол"],
        children: [],
      },
    ],
  },
];

/** Все категории плоским списком (корневые + подкатегории). */
export function allCategories(): CatalogCategory[] {
  return ROOT_CATEGORIES.flatMap((root) => [root, ...root.children]);
}

export function findCity(slug: string): CatalogCity | undefined {
  return CITIES.find((city) => city.slug === slug);
}

/** Ищет категорию по слагу среди корневых и подкатегорий. */
export function findCategory(slug: string): CatalogCategory | undefined {
  return allCategories().find((category) => category.slug === slug);
}

export interface CategoryWithParent {
  category: CatalogCategory;
  parent: CatalogCategory | null;
}

export function findCategoryWithParent(slug: string): CategoryWithParent | undefined {
  for (const root of ROOT_CATEGORIES) {
    if (root.slug === slug) return { category: root, parent: null };
    const child = root.children.find((c) => c.slug === slug);
    if (child) return { category: child, parent: root };
  }
  return undefined;
}

/** Слаги подкатегорий корня (или сам слаг, если это лист). */
export function categoryLeafSlugs(category: CatalogCategory): string[] {
  return category.children.length > 0
    ? category.children.map((child) => child.slug)
    : [category.slug];
}

function normalizeQuery(query: string): string {
  return query.toLowerCase().replace(/ё/g, "е").trim();
}

export interface SearchSuggestion {
  category: CatalogCategory;
  parent: CatalogCategory | null;
  score: number;
}

/**
 * Поиск услуг для автокомплита: «Починить стиральную машину» →
 * «Стиральные машины», «Репетитор по математике» → «Математика».
 * Матч по основам ключевых слов и по вхождению в название.
 */
export function searchServices(query: string, limit = 8): SearchSuggestion[] {
  const q = normalizeQuery(query);
  if (q.length < 2) return [];

  const suggestions: SearchSuggestion[] = [];
  for (const root of ROOT_CATEGORIES) {
    for (const child of root.children) {
      let score = 0;
      for (const keyword of child.keywords) {
        if (q.includes(keyword)) score += keyword.length >= 5 ? 2 : 1;
      }
      const name = normalizeQuery(child.name.ru);
      if (name.includes(q) || q.includes(name)) score += 3;
      // отдельные слова названия («стиральные машины» → «стиральную машину» не сматчится,
      // но ключевые основы покрывают такие случаи)
      for (const word of name.split(/\s+/)) {
        if (word.length >= 4 && q.includes(word.slice(0, Math.max(4, word.length - 2)))) {
          score += 1;
        }
      }
      if (score > 0) suggestions.push({ category: child, parent: root, score });
    }
  }

  return suggestions
    .sort((a, b) => b.score - a.score || a.category.name.ru.localeCompare(b.category.name.ru, "ru"))
    .slice(0, limit);
}