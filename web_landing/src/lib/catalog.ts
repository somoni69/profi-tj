/**
 * Статический каталог Profi TJ — синхронизирован с сидером бэкенда
 * (TajikistanCatalogSeeder): 6 городов, районы Душанбе,
 * 5 корневых категорий по 5 подкатегорий, цены откликов (TJS).
 * Источник правды — бэкенд; расхождения ловит контрактный тест
 * (catalog.contract.test.ts + CatalogContractTest в php_backend).
 *
 * Локализация: структура словарей заложена под ru/tg.
 * Когда добавим таджикский — расширить Locale до "ru" | "tg"
 * и добавить tg-строки (сами tg-строки пока не пишем).
 */

export type Locale = "ru" | "tg";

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
    name: { ru: "Душанбе", tg: "Душанбе" },
    nameIn: { ru: "Душанбе", tg: "Душанбе" },
    centerLat: 38.5598,
    centerLng: 68.787,
    districts: [
      { slug: "i-somoni", name: { ru: "И. Сомони", tg: "И. Сомонӣ" } },
      { slug: "sino", name: { ru: "Сино", tg: "Сино" } },
      { slug: "firdavsi", name: { ru: "Фирдавси", tg: "Фирдавсӣ" } },
      { slug: "shohmansur", name: { ru: "Шохмансур", tg: "Шоҳмансур" } },
      { slug: "103-mkr", name: { ru: "103 мкр", tg: "103 мкр" } },
    ],
  },
  {
    slug: "khujand",
    name: { ru: "Худжанд", tg: "Хуҷанд" },
    nameIn: { ru: "Худжанде", tg: "Хуҷанд" },
    centerLat: 40.2833,
    centerLng: 69.6333,
    districts: [],
  },
  {
    slug: "bokhtar",
    name: { ru: "Бохтар", tg: "Бохтар" },
    nameIn: { ru: "Бохтаре", tg: "Бохтар" },
    centerLat: 37.8364,
    centerLng: 68.7803,
    districts: [],
  },
  {
    slug: "kulob",
    name: { ru: "Куляб", tg: "Кӯлоб" },
    nameIn: { ru: "Кулябе", tg: "Кӯлоб" },
    centerLat: 37.9131,
    centerLng: 69.7828,
    districts: [],
  },
  {
    slug: "kanibadam",
    name: { ru: "Канибадам", tg: "Конибодом" },
    nameIn: { ru: "Канибадаме", tg: "Конибодом" },
    centerLat: 40.2944,
    centerLng: 69.6313,
    districts: [],
  },
  {
    slug: "istaravshan",
    name: { ru: "Истаравшан", tg: "Истаравшан" },
    nameIn: { ru: "Истаравшане", tg: "Истаравшан" },
    centerLat: 39.9106,
    centerLng: 69.0064,
    districts: [],
  },
];

export const ROOT_CATEGORIES: CatalogCategory[] = [
  {
    slug: "santehnika-i-elektrika",
    name: { ru: "Сантехника и электрика", tg: "Сантехника ва барқ" },
    leadPriceTjs: "0.00",
    keywords: ["сантехн", "электр", "кран", "провод", "розетк", "свет"],
    children: [
      {
        slug: "santekhniki",
        name: { ru: "Сантехники", tg: "Сантехникҳо" },
        leadPriceTjs: "5.00",
        keywords: ["сантехн", "кран", "смесител", "унитаз", "труб", "потек", "раковин"],
        children: [],
      },
      {
        slug: "elektriki",
        name: { ru: "Электрики", tg: "Барқчиҳо" },
        leadPriceTjs: "5.00",
        keywords: ["электр", "розетк", "провод", "выключател", "щиток", "свет", "замыкан"],
        children: [],
      },
      {
        slug: "ustanovka-vodonagrevateley",
        name: { ru: "Установка водонагревателей", tg: "Насби обгармкунакҳо" },
        leadPriceTjs: "6.00",
        keywords: ["водонагревател", "бойлер", "горячая вода", "нагрев"],
        children: [],
      },
      {
        slug: "prochistka-kanalizatsii",
        name: { ru: "Прочистка канализации", tg: "Тозакунии канализатсия" },
        leadPriceTjs: "7.00",
        keywords: ["канализац", "засор", "прочистк", "слив", "труб"],
        children: [],
      },
      {
        slug: "zamena-smesiteley-i-trub",
        name: { ru: "Замена смесителей и труб", tg: "Иваз кардани кранҳо ва қубурҳо" },
        leadPriceTjs: "6.00",
        keywords: ["смесител", "кран", "труб", "замен", "потек"],
        children: [],
      },
    ],
  },
  {
    slug: "remont-bytovoy-tehniki",
    name: { ru: "Ремонт бытовой техники и кондиционеров", tg: "Таъмири техникаи маишӣ ва кондитсионерҳо" },
    leadPriceTjs: "0.00",
    keywords: ["техник", "ремонт", "кондиционер", "холодильник", "стиральн"],
    children: [
      {
        slug: "stiralnye-mashiny",
        name: { ru: "Стиральные машины", tg: "Мошинҳои ҷомашӯӣ" },
        leadPriceTjs: "7.00",
        keywords: ["стиральн", "машинк", "стирк", "отжим", "барабан"],
        children: [],
      },
      {
        slug: "holodilniki",
        name: { ru: "Холодильники", tg: "Яхдонҳо" },
        leadPriceTjs: "8.00",
        keywords: ["холодильник", "морозилк", "фреон", "не морозит"],
        children: [],
      },
      {
        slug: "konditsionery",
        name: { ru: "Кондиционеры", tg: "Кондитсионерҳо" },
        leadPriceTjs: "8.00",
        keywords: ["кондиционер", "сплит", "охлажд", "заправк", "gree"],
        children: [],
      },
      {
        slug: "televizory-i-melkaya-tehnika",
        name: { ru: "Телевизоры и мелкая техника", tg: "Телевизорҳо ва техникаи хурд" },
        leadPriceTjs: "5.00",
        keywords: ["телевизор", "тв", "микроволновк", "пылесос", "утюг", "чайник", "мелк"],
        children: [],
      },
      {
        slug: "mikrovolnovki-i-pylesosy",
        name: { ru: "Микроволновки и пылесосы", tg: "Микроволновкаҳо ва чангкашакҳо" },
        leadPriceTjs: "5.00",
        keywords: ["микроволновк", "пылесос", "свч", "не греет", "тянет"],
        children: [],
      },
    ],
  },
  {
    slug: "klining",
    name: { ru: "Клининг", tg: "Тозакунӣ (клининг)" },
    leadPriceTjs: "0.00",
    keywords: ["клининг", "уборк", "чистот", "мойк", "химчистк"],
    children: [
      {
        slug: "uborka-kvartir",
        name: { ru: "Уборка квартир", tg: "Тозакунии хонаҳо" },
        leadPriceTjs: "4.00",
        keywords: ["уборк", "квартир", "убрат", "клинер", "полы"],
        children: [],
      },
      {
        slug: "generalnaya-uborka",
        name: { ru: "Генеральная уборка", tg: "Тозакунии умумӣ" },
        leadPriceTjs: "6.00",
        keywords: ["генеральн", "уборк", "после ремонт", "глубок"],
        children: [],
      },
      {
        slug: "moyka-okon",
        name: { ru: "Мойка окон", tg: "Шустани тирезаҳо" },
        leadPriceTjs: "4.00",
        keywords: ["окн", "мойк", "стекл", "витраж"],
        children: [],
      },
      {
        slug: "himchistka-mebeli",
        name: { ru: "Химчистка мебели", tg: "Тозакунии кимиёвии мебел" },
        leadPriceTjs: "6.00",
        keywords: ["химчистк", "диван", "мебел", "ковр", "матрас", "пятн"],
        children: [],
      },
      {
        slug: "uborka-posle-remonta",
        name: { ru: "Уборка после ремонта", tg: "Тозакунӣ пас аз таъмир" },
        leadPriceTjs: "7.00",
        keywords: ["уборк", "после ремонт", "строительн", "пыль", "мусор"],
        children: [],
      },
    ],
  },
  {
    slug: "usto-na-chas",
    name: { ru: "Мелкий бытовой ремонт «Усто на час»", tg: "Таъмири хурди маишӣ «Усто барои як соат»" },
    leadPriceTjs: "0.00",
    keywords: ["усто", "муж на час", "мелк", "ремонт", "мастер на час"],
    children: [
      {
        slug: "sborka-mebeli",
        name: { ru: "Сборка мебели", tg: "Ҷамъоварии мебел" },
        leadPriceTjs: "4.00",
        keywords: ["сборк", "мебел", "шкаф", "кухн", "стол", "ikea"],
        children: [],
      },
      {
        slug: "melkiy-remont",
        name: { ru: "Мелкий ремонт", tg: "Таъмири хурд" },
        leadPriceTjs: "3.00",
        keywords: ["мелк", "ремонт", "починит", "усто", "муж на час"],
        children: [],
      },
      {
        slug: "naveshka-polok-i-karnizov",
        name: { ru: "Навеска полок и карнизов", tg: "Насби рафҳо ва карнизҳо" },
        leadPriceTjs: "3.00",
        keywords: ["полк", "полоч", "навес", "карниз", "зеркал", "повесит", "просверл"],
        children: [],
      },
      {
        slug: "ustanovka-dverey",
        name: { ru: "Установка дверей", tg: "Насби дарҳо" },
        leadPriceTjs: "6.00",
        keywords: ["двер", "замок", "ручк", "петл", "установк двер"],
        children: [],
      },
      {
        slug: "remont-okon-i-balkonov",
        name: { ru: "Ремонт окон и балконов", tg: "Таъмири тирезаҳо ва балконҳо" },
        leadPriceTjs: "5.00",
        keywords: ["окн", "балкон", "стеклопакет", "рама", "фурнитур", "продувает"],
        children: [],
      },
    ],
  },
  {
    slug: "repetitory-i-avtoinstruktory",
    name: { ru: "Репетиторы и автоинструкторы", tg: "Репетиторҳо ва мураббиёни мошинронӣ" },
    leadPriceTjs: "0.00",
    keywords: ["репетитор", "обучен", "урок", "инструктор", "вожден"],
    children: [
      {
        slug: "matematika",
        name: { ru: "Математика", tg: "Математика" },
        leadPriceTjs: "5.00",
        keywords: ["математик", "алгебр", "геометр", "репетитор", "егэ", "экзамен"],
        children: [],
      },
      {
        slug: "angliyskiy-yazyk",
        name: { ru: "Английский язык", tg: "Забони англисӣ" },
        leadPriceTjs: "5.00",
        keywords: ["английск", "english", "репетитор", "язык", "ielts"],
        children: [],
      },
      {
        slug: "russkiy-yazyk",
        name: { ru: "Русский язык", tg: "Забони русӣ" },
        leadPriceTjs: "5.00",
        keywords: ["русск", "репетитор", "язык", "грамот"],
        children: [],
      },
      {
        slug: "avtoinstruktory",
        name: { ru: "Автоинструкторы", tg: "Мураббиёни мошинронӣ" },
        leadPriceTjs: "8.00",
        keywords: ["автоинструктор", "вожден", "права", "автомобил", "механик", "автошкол"],
        children: [],
      },
      {
        slug: "fizika",
        name: { ru: "Физика", tg: "Физика" },
        leadPriceTjs: "5.00",
        keywords: ["физик", "репетитор", "егэ", "экзамен", "задач"],
        children: [],
      },
    ],
  },
];

/** Все категории плоским списком (корневые + подкатегории). */
export function allCategories(): CatalogCategory[] {
  return ROOT_CATEGORIES.flatMap((root) => [root, ...root.children]);
}

/**
 * Цена отклика ниши. У корня своей цены нет (бэкенд отдаёт 0.00, заказ
 * публикуется только в подкатегории) — показываем минимум подкатегорий.
 */
export function leadPriceFrom(category: CatalogCategory): number {
  if (category.children.length === 0) return Number(category.leadPriceTjs);
  return Math.min(...category.children.map(leadPriceFrom));
}

/** Доплата к цене отклика за открытие контактов (TajikistanCatalogSeeder: lead + 5). */
const CONTACT_SURCHARGE_TJS = 5;

/** Сколько мастер платит, когда клиент открыл его контакты или выбрал его, TJS. */
export function contactPrice(category: CatalogCategory): number {
  return Number(category.leadPriceTjs) + CONTACT_SURCHARGE_TJS;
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

  // Слово ещё печатают: «репет» должно находить «репетитор».
  const typing = q.split(/\s+/).pop() ?? "";

  const suggestions: SearchSuggestion[] = [];
  for (const root of ROOT_CATEGORIES) {
    for (const child of root.children) {
      let score = 0;
      for (const keyword of child.keywords) {
        if (q.includes(keyword)) score += keyword.length >= 5 ? 2 : 1;
        else if (typing.length >= 3 && keyword.startsWith(typing)) score += 1;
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