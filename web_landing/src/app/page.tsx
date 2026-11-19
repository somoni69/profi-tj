import type { Metadata } from "next";
import Link from "next/link";
import SearchBar from "@/components/SearchBar";
import CategoryCard from "@/components/CategoryCard";
import Badge from "@/components/ui/Badge";
import { ButtonLink } from "@/components/ui/Button";
import { CITIES, ROOT_CATEGORIES } from "@/lib/catalog";
import { getSiteUrl } from "@/lib/config";
import { serializeJsonLd } from "@/lib/seo";

export const metadata: Metadata = {
  title: "Profi TJ — проверенные мастера в Душанбе и по всему Таджикистану",
  description:
    "Сантехники, электрики, ремонт техники и кондиционеров, клининг, «Усто на час», репетиторы и автоинструкторы. Мастера с проверенным паспортом, рейтингами и отзывами. Душанбе, Худжанд, Бохтар, Куляб.",
  alternates: { canonical: "/" },
  openGraph: {
    title: "Profi TJ — проверенные мастера в Таджикистане",
    description:
      "Оставьте заявку — проверенные мастера сами откликнутся и предложат цену. Выберите усто по рейтингу и отзывам.",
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
    text: "Сравните рейтинги, отзывы по реальным заказам и бейдж «Паспорт проверен» — и выберите мастера.",
  },
];

const FAQ = [
  {
    q: "Сколько стоит оставить заявку?",
    a: "Для заказчика всё бесплатно: заявка, отклики мастеров и выбор исполнителя. Мастера платят небольшую сумму за отклик — от 3 до 10 сомони в зависимости от категории.",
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
    a: "Profi TJ — информационная площадка: она помогает найти проверенного мастера. Работу выполняет и гарантирует сам мастер; отзывы по завершённым заказам помогают выбрать надёжного.",
  },
  {
    q: "Я мастер. Как получать заказы?",
    a: "Оставьте анкету на странице «Мастерам». При запуске сервиса и активации профиля вы получите 100 сомони на бонусный баланс — этого хватит на первые отклики.",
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
      <section className="bg-primary-light">
        <div className="mx-auto max-w-6xl px-4 py-14 sm:px-6 sm:py-20">
          <Badge variant="verified">Паспорт проверен администрацией</Badge>
          <h1 className="mt-4 max-w-3xl text-3xl font-bold leading-tight text-navy sm:text-5xl">
            Проверенные мастера в Таджикистане — без обзвонов и риска
          </h1>
          <p className="mt-4 max-w-2xl text-base text-muted sm:text-lg">
            Оставьте заявку — сантехники, электрики, мастера по ремонту техники, клинеры и
            репетиторы сами откликнутся и предложат цену. Вы выбираете по рейтингу и отзывам.
          </p>
          <div className="mt-8 max-w-3xl">
            <SearchBar />
          </div>
          <p className="mt-3 text-sm text-muted">
            Например: «починить стиральную машину», «репетитор по математике», «уборка квартиры».
          </p>
        </div>
      </section>

      {/* Категории */}
      <section id="categories" className="mx-auto max-w-6xl scroll-mt-20 px-4 py-14 sm:px-6">
        <h2 className="text-2xl font-bold text-navy sm:text-3xl">5 горячих ниш на старте</h2>
        <p className="mt-2 text-muted">
          Мы не распыляемся на сотни пустых категорий — только востребованные услуги.
        </p>
        <div className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {ROOT_CATEGORIES.map((category) => (
            <CategoryCard key={category.slug} category={category} />
          ))}
        </div>
      </section>

      {/* Как это работает */}
      <section id="how-it-works" className="scroll-mt-20 bg-slate-50">
        <div className="mx-auto max-w-6xl px-4 py-14 sm:px-6">
          <h2 className="text-2xl font-bold text-navy sm:text-3xl">Как это работает</h2>
          <ol className="mt-8 grid gap-6 sm:grid-cols-3">
            {STEPS.map((step, index) => (
              <li key={step.title} className="rounded-xl border border-line bg-white p-6">
                <span
                  aria-hidden="true"
                  className="flex h-10 w-10 items-center justify-center rounded-full bg-primary text-lg font-bold text-white"
                >
                  {index + 1}
                </span>
                <h3 className="mt-4 text-lg font-semibold text-navy">{step.title}</h3>
                <p className="mt-2 text-sm text-muted">{step.text}</p>
              </li>
            ))}
          </ol>
        </div>
      </section>

      {/* Доверие */}
      <section className="mx-auto max-w-6xl px-4 py-14 sm:px-6">
        <div className="grid items-center gap-8 rounded-2xl border border-line bg-success-light p-8 lg:grid-cols-2">
          <div>
            <Badge variant="verified">Паспорт проверен администрацией</Badge>
            <h2 className="mt-4 text-2xl font-bold text-navy sm:text-3xl">
              Пускать в дом только проверенных
            </h2>
            <p className="mt-3 text-muted">
              Главная боль — пускать незнакомого человека в квартиру. Каждый мастер с бейджем
              «Паспорт проверен» загрузил фото паспорта РТ и селфи, а администрация проверила
              документы вручную.
            </p>
          </div>
          <ul className="flex flex-col gap-3 text-sm text-navy">
            <li className="rounded-lg bg-white p-4">
              KYC-фото хранятся в закрытом хранилище — доступ только у модератора по временной
              ссылке.
            </li>
            <li className="rounded-lg bg-white p-4">
              Рейтинги и отзывы — только по завершённым заказам, без накруток «с улицы».
            </li>
            <li className="rounded-lg bg-white p-4">
              Жалобы на профили и отзывы рассматривает администрация — кнопка «Пожаловаться» есть
              у каждой анкеты.
            </li>
          </ul>
        </div>
      </section>

      {/* Города */}
      <section id="cities" className="scroll-mt-20 bg-slate-50">
        <div className="mx-auto max-w-6xl px-4 py-14 sm:px-6">
          <h2 className="text-2xl font-bold text-navy sm:text-3xl">Города Таджикистана</h2>
          <p className="mt-2 text-muted">
            В Душанбе — с выбором района: И. Сомони, Сино, Фирдавси, Шохмансур, 103 мкр.
          </p>
          <ul className="mt-8 grid grid-cols-2 gap-4 sm:grid-cols-3 lg:grid-cols-6">
            {CITIES.map((city) => (
              <li key={city.slug}>
                <Link
                  href={`/${city.slug}/santekhniki-i-elektriki`}
                  className="block rounded-xl border border-line bg-white px-4 py-5 text-center font-semibold text-navy transition-shadow hover:shadow-md hover:text-primary"
                >
                  {city.name.ru}
                </Link>
              </li>
            ))}
          </ul>
        </div>
      </section>

      {/* CTA мастерам */}
      <section className="mx-auto max-w-6xl px-4 py-14 sm:px-6">
        <div className="rounded-2xl bg-navy p-8 text-white sm:p-12">
          <h2 className="max-w-3xl text-2xl font-bold sm:text-3xl">
            Станьте проверенным усто в Душанбе{" "}
            <span className="text-accent">и получите 100 сомони на первые заказы</span>
          </h2>
          <p className="mt-3 max-w-2xl text-slate-300">
            Бонус начисляется на бонусный баланс при активации профиля мастера после запуска
            сервиса. Отклик на заказ стоит всего 3–10 сомони — бонуса хватит на старт.
          </p>
          <div className="mt-6">
            <ButtonLink href="/master" variant="accent" size="lg">
              Оставить анкету мастера
            </ButtonLink>
          </div>
        </div>
      </section>

      {/* FAQ */}
      <section className="mx-auto max-w-3xl px-4 pb-16 sm:px-6">
        <h2 className="text-2xl font-bold text-navy sm:text-3xl">Частые вопросы</h2>
        <div className="mt-6 flex flex-col gap-3">
          {FAQ.map((item) => (
            <details key={item.q} className="group rounded-xl border border-line bg-white p-5">
              <summary className="cursor-pointer list-none text-base font-semibold text-navy marker:hidden">
                {item.q}
              </summary>
              <p className="mt-3 text-sm text-muted">{item.a}</p>
            </details>
          ))}
        </div>
      </section>
    </>
  );
}