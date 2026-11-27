import type { Metadata } from "next";
import Link from "next/link";
import SearchBar from "@/components/SearchBar";
import CategoryCard from "@/components/CategoryCard";
import Reveal from "@/components/Reveal";
import { ButtonLink } from "@/components/ui/Button";
import { CITIES, ROOT_CATEGORIES } from "@/lib/catalog";
import { getSiteUrl } from "@/lib/config";
import { serializeJsonLd } from "@/lib/seo";

const MIN_LEAD_PRICE = Math.min(...ROOT_CATEGORIES.map((c) => Number(c.leadPriceTjs)));

const FACTS = [
  { value: String(CITIES.length), label: "городов Таджикистана" },
  { value: String(ROOT_CATEGORIES.length), label: "категорий услуг" },
  { value: `от ${MIN_LEAD_PRICE}`, label: "сомони за отклик мастера" },
  { value: "100", label: "сомони бонус на старт" },
];

function CheckIcon() {
  return (
    <svg
      aria-hidden="true"
      viewBox="0 0 20 20"
      fill="currentColor"
      className="mt-0.5 h-5 w-5 shrink-0 text-success"
    >
      <path
        fillRule="evenodd"
        d="M10 18a8 8 0 100-16 8 8 0 000 16zm3.857-9.809a.75.75 0 00-1.214-.882l-3.483 4.79-1.88-1.88a.75.75 0 10-1.06 1.061l2.5 2.5a.75.75 0 001.137-.089l4-5.5z"
        clipRule="evenodd"
      />
    </svg>
  );
}

export const metadata: Metadata = {
  title: "Profi TJ — проверенные мастера в Душанбе и по всему Таджикистану",
  description:
    "Сантехники, электрики, ремонт техники и кондиционеров, клининг, «Усто на час», репетиторы и автоинструкторы. Мастера с проверенным паспортом, рейтингами и отзывами. Душанбе, Худжанд, Бохтар, Куляб.",
  alternates: { canonical: "/" },
  openGraph: {
    title: "Profi TJ — проверенные мастера в Таджикистане",
    description:
      "Оставьте заявку, и проверенные мастера сами откликнутся и предложат цену. Выберите усто по рейтингу и отзывам.",
    url: "/",
  },
};

const STEPS = [
  {
    title: "Оставьте заявку",
    text: "Опишите задачу за минуту: «Починить кондиционер в 103 мкр», «Репетитор по математике». Это бесплатно.",
  },
  {
    title: "Получите отклики мастеров",
    text: "Подходящие усто сами откликнутся и предложат свою цену. Никаких обзвонов досок объявлений.",
  },
  {
    title: "Выберите по рейтингу",
    text: "Сравните рейтинги и отзывы по реальным заказам, проверьте бейдж «Паспорт проверен» и выберите мастера.",
  },
];

const FAQ = [
  {
    q: "Сколько стоит оставить заявку?",
    a: "Для заказчика всё бесплатно: заявка, отклики мастеров и выбор исполнителя. Мастера платят небольшую сумму за отклик: от 3 до 10 сомони в зависимости от категории.",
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
    a: "Оставьте анкету на странице «Мастерам». При запуске сервиса и активации профиля вы получите 100 сомони на бонусный баланс: этого хватит на первые отклики.",
  },
];

export default function HomePage() {
  const faqJsonLd = {
    "@context": "https://schema.org",
    "@type": "FAQPage",
    mainEntity: FAQ.map((item) => ({
      "@type": "Question",
      name: item.q,
      acceptedAnswer: { "@type": "Answer", text: item.a },
    })),
  };
  const organizationJsonLd = {
    "@context": "https://schema.org",
    "@type": "Organization",
    name: "Profi TJ",
    url: getSiteUrl(),
    areaServed: { "@type": "Country", name: "Таджикистан" },
  };

  return (
    <>
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: serializeJsonLd([faqJsonLd, organizationJsonLd]) }}
      />

      {/* Hero */}
      <section className="bg-blueprint bg-primary-light">
        <div className="mx-auto max-w-6xl px-4 py-16 sm:px-6 sm:py-24">
          <h1 className="max-w-3xl text-3xl font-bold leading-tight tracking-tight text-navy sm:text-5xl">
            Проверенные мастера в Таджикистане
          </h1>
          <p className="mt-4 max-w-2xl text-base text-muted sm:text-lg">
            Оставьте заявку, и сантехники, электрики, мастера по ремонту техники, клинеры и
            репетиторы сами откликнутся и предложат цену. Вы выбираете по рейтингу и отзывам,
            без обзвонов досок объявлений.
          </p>
          <div className="mt-8 max-w-3xl">
            <SearchBar />
          </div>
          <p className="mt-3 text-sm text-muted">
            Например: «починить стиральную машину», «репетитор по математике», «уборка квартиры».
          </p>
        </div>
      </section>

      {/* Факты о сервисе */}
      <section aria-label="Ключевые факты о Profi TJ" className="border-b border-line bg-white">
        <div className="mx-auto grid max-w-6xl grid-cols-2 gap-y-2 px-4 py-6 sm:grid-cols-4 sm:px-6">
          {FACTS.map((fact, index) => (
            <Reveal
              key={fact.label}
              delay={index * 50}
              className="flex flex-col items-center gap-1 px-4 py-4 text-center"
            >
              <span className="text-3xl font-bold tabular-nums tracking-tight text-primary">
                {fact.value}
              </span>
              <span className="text-sm text-muted">{fact.label}</span>
            </Reveal>
          ))}
        </div>
      </section>

      {/* Категории */}
      <section id="categories" className="mx-auto max-w-6xl scroll-mt-20 px-4 py-14 sm:px-6">
        <h2 className="text-2xl font-bold tracking-tight text-navy sm:text-3xl">Популярные услуги</h2>
        <p className="mt-2 text-muted">
          На старте работаем в пяти востребованных категориях, без сотен пустых разделов.
        </p>
        <Reveal className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {ROOT_CATEGORIES.map((category) => (
            <CategoryCard key={category.slug} category={category} />
          ))}
        </Reveal>
      </section>

      {/* Как это работает */}
      <section id="how-it-works" className="scroll-mt-20 bg-slate-50">
        <div className="mx-auto max-w-6xl px-4 py-14 sm:px-6">
          <h2 className="text-2xl font-bold tracking-tight text-navy sm:text-3xl">Как это работает</h2>
          <ol className="relative mt-10 grid gap-8 sm:grid-cols-3 sm:gap-6">
            <div
              aria-hidden="true"
              className="absolute left-5 right-5 top-5 hidden h-px bg-line sm:block"
            />
            {STEPS.map((step, index) => (
              <li key={step.title} className="relative">
                <Reveal delay={index * 60}>
                  <div className="flex flex-col items-start">
                    <span
                      aria-hidden="true"
                      className="relative z-10 flex h-10 w-10 items-center justify-center rounded-full bg-primary text-lg font-bold tabular-nums text-white ring-4 ring-slate-50"
                    >
                      {index + 1}
                    </span>
                    <h3 className="mt-4 text-lg font-semibold text-navy">{step.title}</h3>
                    <p className="mt-2 text-sm text-muted">{step.text}</p>
                  </div>
                </Reveal>
              </li>
            ))}
          </ol>
        </div>
      </section>

      {/* Доверие */}
      <section className="mx-auto max-w-6xl px-4 py-14 sm:px-6">
        <Reveal className="grid items-start gap-8 lg:grid-cols-2">
          <div>
            <h2 className="text-2xl font-bold tracking-tight text-navy sm:text-3xl">
              Пускать в дом только проверенных
            </h2>
            <p className="mt-3 max-w-prose text-muted">
              Пускать незнакомого человека в квартиру страшно. Каждый мастер с бейджем
              «Паспорт проверен» загрузил фото паспорта РТ и селфи, а администрация проверила
              документы вручную.
            </p>
          </div>
          <ul className="flex flex-col divide-y divide-line text-sm text-navy">
            <li className="flex items-start gap-3 py-4 first:pt-0 last:pb-0">
              <CheckIcon />
              <span>
                KYC-фото хранятся в закрытом хранилище, доступ только у модератора по временной
                ссылке.
              </span>
            </li>
            <li className="flex items-start gap-3 py-4 first:pt-0 last:pb-0">
              <CheckIcon />
              <span>
                Рейтинги и отзывы только по завершённым заказам, без накруток «с улицы».
              </span>
            </li>
            <li className="flex items-start gap-3 py-4 first:pt-0 last:pb-0">
              <CheckIcon />
              <span>
                Жалобы на профили и отзывы рассматривает администрация. Кнопка «Пожаловаться»
                есть у каждой анкеты.
              </span>
            </li>
          </ul>
        </Reveal>
      </section>

      {/* Города */}
      <section id="cities" className="scroll-mt-20 bg-slate-50">
        <div className="mx-auto max-w-6xl px-4 py-14 sm:px-6">
          <h2 className="text-2xl font-bold tracking-tight text-navy sm:text-3xl">Города Таджикистана</h2>
          <p className="mt-2 text-muted">
            В Душанбе можно выбрать район: И. Сомони, Сино, Фирдавси, Шохмансур, 103 мкр.
          </p>
          <Reveal className="mt-8">
            <ul className="grid grid-cols-2 gap-4 sm:grid-cols-3 lg:grid-cols-6">
              {CITIES.map((city) => (
                <li key={city.slug}>
                  <Link
                    href={`/${city.slug}/santehnika-i-elektrika`}
                    className="block rounded-xl border border-line bg-white px-4 py-5 text-center font-semibold text-navy transition-all duration-200 hover:-translate-y-0.5 hover:border-primary/40 hover:text-primary hover:shadow-md"
                  >
                    {city.name.ru}
                  </Link>
                </li>
              ))}
            </ul>
          </Reveal>
        </div>
      </section>

      {/* CTA мастерам */}
      <section className="mx-auto max-w-6xl px-4 py-14 sm:px-6">
        <Reveal className="bg-blueprint-dark rounded-2xl bg-navy p-8 text-white sm:p-12">
          <h2 className="max-w-3xl text-2xl font-bold tracking-tight sm:text-3xl">
            Станьте проверенным усто в Душанбе{" "}
            <span className="text-accent">и получите 100 сомони на первые заказы</span>
          </h2>
          <p className="mt-3 max-w-2xl text-slate-300">
            Бонус начисляется на бонусный баланс при активации профиля мастера после запуска
            сервиса. Отклик на заказ стоит 3–10 сомони, бонуса хватит на старт.
          </p>
          <div className="mt-6">
            <ButtonLink href="/master" variant="accent" size="lg">
              Оставить анкету мастера
            </ButtonLink>
          </div>
        </Reveal>
      </section>

      {/* FAQ */}
      <section className="mx-auto max-w-3xl px-4 pb-16 sm:px-6">
        <h2 className="text-2xl font-bold tracking-tight text-navy sm:text-3xl">Частые вопросы</h2>
        <div className="mt-6 flex flex-col gap-3">
          {FAQ.map((item) => (
            <details key={item.q} className="group rounded-xl border border-line bg-white px-5 py-3">
              <summary className="flex cursor-pointer list-none items-center justify-between gap-3 py-2 text-base font-semibold text-navy marker:hidden [&::-webkit-details-marker]:hidden">
                {item.q}
                <svg
                  aria-hidden="true"
                  viewBox="0 0 20 20"
                  fill="currentColor"
                  className="h-5 w-5 shrink-0 text-muted transition-transform duration-200 group-open:rotate-180"
                >
                  <path
                    fillRule="evenodd"
                    d="M5.23 7.21a.75.75 0 011.06.02L10 11.168l3.71-3.938a.75.75 0 111.08 1.04l-4.25 4.5a.75.75 0 01-1.08 0l-4.25-4.5a.75.75 0 01.02-1.06z"
                    clipRule="evenodd"
                  />
                </svg>
              </summary>
              <p className="mt-2 text-sm text-muted">{item.a}</p>
            </details>
          ))}
        </div>
      </section>
    </>
  );
}