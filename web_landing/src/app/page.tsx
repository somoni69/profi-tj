import type { Metadata } from "next";
import Link from "next/link";
import SearchBar from "@/components/SearchBar";
import ServiceDirectory from "@/components/ServiceDirectory";
import RequestExample from "@/components/RequestExample";
import { ButtonLink } from "@/components/ui/Button";
import { CITIES, ROOT_CATEGORIES, findCategory, leadPriceFrom } from "@/lib/catalog";
import { getSiteUrl } from "@/lib/config";
import { buildHomeJsonLd, buildStaticMetadata, serializeJsonLd } from "@/lib/seo";

export const metadata: Metadata = buildStaticMetadata({
  title: "Profi TJ — проверенные мастера в Душанбе и по всему Таджикистану",
  description:
    "Сантехники, электрики, ремонт техники и кондиционеров, клининг, «Усто на час», репетиторы и автоинструкторы. Мастера с проверенным паспортом, рейтингами и отзывами. Душанбе, Худжанд, Бохтар, Куляб.",
  path: "/",
  siteUrl: getSiteUrl(),
  ogTitle: "Profi TJ — проверенные мастера в Таджикистане",
  ogDescription:
    "Оставьте заявку, и проверенные мастера сами откликнутся и предложат цену. Выберите усто по рейтингу и отзывам.",
});

/** Частые запросы под строкой поиска: берём названия из каталога, а не дублируем их. */
const QUICK_LINKS = ["santekhniki", "elektriki", "konditsionery", "uborka-kvartir", "matematika"]
  .map(findCategory)
  .filter((category) => category !== undefined);

const STEPS = [
  {
    title: "Опишите задачу",
    text: "Что сломалось или чему научить, в каком городе и когда удобно. Это бесплатно и занимает около минуты.",
  },
  {
    title: "Дождитесь откликов",
    text: "Мастера вашего города видят заявку и предлагают свою цену. Обзванивать объявления не нужно.",
  },
  {
    title: "Выберите одного",
    text: "Сравните цены, рейтинг и отзывы по завершённым заказам. Телефон мастера откроется, когда вы решите связаться.",
  },
];

const TRUST = [
  {
    term: "Паспорт и селфи",
    text: "Для бейджа «Паспорт проверен» мастер загружает фото паспорта РТ и селфи, а администрация сверяет их вручную. Фото лежат в закрытом хранилище, модератор открывает их по временной ссылке.",
  },
  {
    term: "Отзывы после заказа",
    text: "Оценку можно поставить только по завершённому заказу. Написать отзыв «с улицы» не получится.",
  },
  {
    term: "Жалобы",
    text: "Кнопка «Пожаловаться» есть у каждой анкеты. Жалобы на профили и отзывы разбирает администрация.",
  },
];

const FAQ = [
  {
    q: "Сколько стоит оставить заявку?",
    a: "Для заказчика всё бесплатно: заявка, отклики мастеров и выбор исполнителя. Мастера платят за отклик от 3 до 8 сомони, а когда клиент открывает контакты или выбирает мастера — ещё от 8 до 13 сомони, в зависимости от категории.",
  },
  {
    q: "Что значит «Паспорт проверен»?",
    a: "Мастер загрузил фото паспорта РТ и селфи, а администрация сервиса проверила документы. Фото хранятся в закрытом хранилище и доступны только модератору.",
  },
  {
    q: "В каких городах работает Profi TJ?",
    a: "На старте: Душанбе, Худжанд, Бохтар, Куляб, Канибадам и Истаравшан. В Душанбе можно выбрать район: И. Сомони, Сино, Фирдавси, Шохмансур, 103 мкр.",
  },
  {
    q: "Кто отвечает за качество работы?",
    a: "Profi TJ помогает найти проверенного мастера. Работу выполняет и гарантирует сам мастер; отзывы по завершённым заказам помогают выбрать надёжного.",
  },
  {
    q: "Я мастер. Как получать заказы?",
    a: "Оставьте анкету на странице «Мастерам». При запуске сервиса мы активируем профиль, и вы сможете откликаться на заказы в своём городе.",
  },
];

const HEADING = "text-balance text-3xl font-semibold tracking-tight text-navy sm:text-4xl";

export default function HomePage() {
  return (
    <>
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: serializeJsonLd(buildHomeJsonLd(getSiteUrl(), FAQ)) }}
      />

      <section className="mx-auto grid max-w-6xl items-center gap-12 px-4 pb-16 pt-10 sm:px-6 sm:pt-16 lg:grid-cols-[minmax(0,7fr)_minmax(0,5fr)] lg:pb-24">
        <div>
          <h1 className="text-balance text-[2.5rem] font-semibold leading-[1.05] tracking-[-0.03em] text-navy sm:text-6xl">
            Проверенные мастера в&nbsp;Таджикистане
          </h1>
          <p className="mt-5 max-w-xl text-pretty text-lg leading-relaxed text-muted">
            Напишите, что нужно сделать. Мастера из вашего города сами откликнутся и назовут цену,
            а вы выберете по рейтингу и отзывам.
          </p>
          <div className="mt-8">
            <SearchBar />
          </div>
          <ul aria-label="Частые запросы" className="mt-4 flex flex-wrap gap-2">
            {QUICK_LINKS.map((category) => (
              <li key={category.slug}>
                <Link
                  href={`/dushanbe/${category.slug}`}
                  className="inline-block rounded-full bg-surface px-3.5 py-1.5 text-sm text-navy transition-colors hover:bg-primary-light hover:text-primary"
                >
                  {category.name.ru}
                </Link>
              </li>
            ))}
          </ul>
        </div>
        <RequestExample />
      </section>

      <section id="categories" className="scroll-mt-20 border-t border-line">
        <div className="mx-auto max-w-6xl px-4 py-16 sm:px-6 sm:py-24">
          <h2 className={HEADING}>Услуги</h2>
          <p className="mt-3 max-w-xl text-muted">
            Начинаем с пяти направлений, в которых мастер нужен чаще всего.
          </p>
          <ServiceDirectory categories={ROOT_CATEGORIES} />
        </div>
      </section>

      <section id="how-it-works" className="scroll-mt-20 bg-surface">
        <div className="mx-auto grid max-w-6xl gap-10 px-4 py-16 sm:px-6 sm:py-24 lg:grid-cols-[minmax(0,5fr)_minmax(0,7fr)]">
          <h2 className={`${HEADING} lg:sticky lg:top-28 lg:self-start`}>Как это работает</h2>
          <ol className="flex flex-col gap-3">
            {STEPS.map((step) => (
              <li key={step.title} className="rounded-2xl bg-white p-6 sm:p-8">
                <h3 className="text-xl font-semibold tracking-tight text-navy">{step.title}</h3>
                <p className="mt-2 max-w-prose leading-relaxed text-muted">{step.text}</p>
              </li>
            ))}
          </ol>
        </div>
      </section>

      <section className="mx-auto grid max-w-6xl gap-10 px-4 py-16 sm:px-6 sm:py-24 lg:grid-cols-[minmax(0,5fr)_minmax(0,7fr)]">
        <div>
          <h2 className={HEADING}>Кого вы пускаете домой</h2>
          <p className="mt-3 max-w-sm text-muted">
            Что сервис проверяет сам и что остаётся видно вам.
          </p>
        </div>
        <dl className="divide-y divide-line border-y border-line">
          {TRUST.map((item) => (
            <div key={item.term} className="grid gap-2 py-6 sm:grid-cols-[12rem_1fr] sm:gap-6">
              <dt className="font-semibold text-navy">{item.term}</dt>
              <dd className="leading-relaxed text-muted">{item.text}</dd>
            </div>
          ))}
        </dl>
      </section>

      <section id="cities" className="scroll-mt-20 border-t border-line">
        <div className="mx-auto max-w-6xl px-4 py-16 sm:px-6 sm:py-24">
          <h2 className={HEADING}>Города</h2>
          <p className="mt-3 max-w-xl text-muted">
            В Душанбе можно выбрать район: И. Сомони, Сино, Фирдавси, Шохмансур, 103 мкр.
          </p>
          <ul className="mt-8 flex flex-wrap gap-x-10 gap-y-3">
            {CITIES.map((city) => (
              <li key={city.slug}>
                <Link
                  href={`/${city.slug}/santehnika-i-elektrika`}
                  className="text-3xl font-semibold tracking-tight text-navy underline decoration-line decoration-2 underline-offset-8 transition-colors hover:text-primary hover:decoration-primary sm:text-5xl"
                >
                  {city.name.ru}
                </Link>
              </li>
            ))}
          </ul>
        </div>
      </section>

      <section className="bg-navy text-white">
        <div className="mx-auto grid max-w-6xl gap-12 px-4 py-16 sm:px-6 sm:py-24 lg:grid-cols-2">
          <div>
            <h2 className="text-balance text-3xl font-semibold tracking-tight sm:text-4xl">
              Вы мастер? Берите заказы рядом с домом
            </h2>
            <p className="mt-4 max-w-md leading-relaxed text-white/70">
              Оставьте анкету сейчас. Когда сервис запустится, мы активируем профиль, и заявки по
              вашей категории и городу начнут приходить вам.
            </p>
            <ButtonLink href="/master" variant="light" size="lg" className="mt-8">
              Оставить анкету мастера
            </ButtonLink>
          </div>
          <div>
            <table className="w-full text-left">
              <caption className="pb-3 text-left text-sm text-white/70">
                Сколько стоит отклик, в сомони
              </caption>
              <thead className="sr-only">
                <tr>
                  <th scope="col">Направление</th>
                  <th scope="col">Цена отклика</th>
                </tr>
              </thead>
              <tbody>
                {ROOT_CATEGORIES.map((category) => (
                  <tr key={category.slug} className="border-t border-white/15">
                    <th scope="row" className="py-3.5 pr-4 font-normal">
                      {category.name.ru}
                    </th>
                    <td className="whitespace-nowrap py-3.5 text-right text-lg font-semibold tabular-nums">
                      от {leadPriceFrom(category)}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
            <p className="border-t border-white/15 pt-4 text-sm leading-relaxed text-white/70">
              Ещё 8–13 сомони списывается, когда клиент открывает ваши контакты или выбирает вас.
              Если контакты не открыли, деньги за отклик возвращаются после отмены или завершения
              заказа. Заказ без выбранного мастера закрывается сам через 7 дней.
            </p>
          </div>
        </div>
      </section>

      <section className="mx-auto grid max-w-6xl gap-10 px-4 py-16 sm:px-6 sm:py-24 lg:grid-cols-[minmax(0,5fr)_minmax(0,7fr)]">
        <h2 className={`${HEADING} lg:self-start`}>Частые вопросы</h2>
        <div className="divide-y divide-line border-y border-line">
          {FAQ.map((item) => (
            <details key={item.q} className="group">
              <summary className="flex cursor-pointer list-none items-center justify-between gap-4 py-5 text-lg font-medium text-navy transition-colors hover:text-primary [&::-webkit-details-marker]:hidden">
                {item.q}
                <svg
                  aria-hidden="true"
                  viewBox="0 0 20 20"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.6"
                  strokeLinecap="round"
                  className="h-5 w-5 shrink-0 transition-transform duration-200 group-open:rotate-45"
                >
                  <path d="M10 4v12M4 10h12" />
                </svg>
              </summary>
              <p className="max-w-prose pb-6 leading-relaxed text-muted">{item.a}</p>
            </details>
          ))}
        </div>
      </section>
    </>
  );
}
