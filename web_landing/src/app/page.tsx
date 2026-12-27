import type { Metadata } from "next";
import Image from "next/image";
import CityRoute from "@/components/CityRoute";
import LeadReceipt from "@/components/LeadReceipt";
import Peephole from "@/components/Peephole";
import RequestTalk from "@/components/RequestTalk";
import SearchBar from "@/components/SearchBar";
import ServiceDirectory from "@/components/ServiceDirectory";
import House from "@/components/house/House";
import { ButtonLink } from "@/components/ui/Button";
import { ROOT_CATEGORIES } from "@/lib/catalog";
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

const TRUST = [
  {
    term: "Паспорт сверяет человек",
    text: "Мастер загружает фото паспорта РТ и селфи, администрация проверяет их вручную. Фото лежат в закрытом хранилище, их видит только модератор.",
  },
  {
    term: "Отзыв только после заказа",
    text: "Оценку ставит тот, кому мастер закончил работу. Написать отзыв «с улицы» не получится.",
  },
  {
    term: "На любого можно пожаловаться",
    text: "Кнопка есть в каждой анкете, регистрация не нужна. Жалобы разбирает администрация.",
  },
];

const FAQ = [
  {
    q: "Сколько стоит оставить заявку?",
    a: "Нисколько. Платят мастера: 3–8 сомони за отклик и ещё 8–13, если вы открыли контакты или выбрали мастера.",
  },
  {
    q: "Что значит «Паспорт проверен»?",
    a: "Администрация сверила паспорт мастера с его селфи. Фото видит только модератор.",
  },
  {
    q: "В каких городах вы работаете?",
    a: "Душанбе, Худжанд, Бохтар, Куляб, Канибадам и Истаравшан. Город выбирается вверху страницы.",
  },
  {
    q: "Кто отвечает за качество?",
    a: "Сам мастер. Мы помогаем его найти, а отзывы помогают выбрать надёжного.",
  },
  {
    q: "Я мастер. Как получать заказы?",
    a: "Оставьте анкету. При запуске активируем профиль, и вы сможете откликаться на заявки.",
  },
];

const HEADING =
  "text-balance text-4xl font-bold leading-[1.02] tracking-[-0.035em] sm:text-6xl lg:text-7xl";
const WRAP = "mx-auto max-w-7xl px-4 sm:px-6";

export default function HomePage() {
  return (
    <>
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: serializeJsonLd(buildHomeJsonLd(getSiteUrl(), FAQ)) }}
      />

      {/* Небо заходит под плавающую шапку (её высота — 5rem). */}
      <section className="-mt-20 bg-sky pt-20">
        <div className={`${WRAP} pt-8 sm:pt-12`}>
          <h1 className="text-[min(2.75rem,12.5vw)] font-extrabold leading-[0.95] tracking-[-0.045em] text-navy sm:text-7xl lg:text-[7.25rem]">
            Что-то сломалось?
            {/* Высота и сдвиг подогнаны по файлу логотипа: «P» ростом с прописную
                букву заголовка и стоит на той же линии. */}
            <span className="-mb-[0.12em] -mt-[0.08em] block whitespace-nowrap">
              Есть{" "}
              <Image
                src="/brand/profi_tj_logo_light.svg"
                alt="Profi.tj"
                width={1102}
                height={386}
                unoptimized
                priority
                className="-ml-[0.04em] inline-block h-[1.535em] w-auto max-w-none align-[-0.408em]"
              />
            </span>
          </h1>
          <div className="mt-7 grid items-center gap-6 lg:mt-10 lg:grid-cols-[minmax(0,7fr)_minmax(0,5fr)] lg:gap-12">
            <SearchBar />
            <p className="max-w-md text-pretty text-lg leading-snug text-navy">
              Проверенные мастера в Душанбе и ещё пяти городах Таджикистана. Напишите, что случилось, или
              нажмите на сломанную вещь в доме.
            </p>
          </div>
        </div>
        <House />
      </section>

      <section id="categories" className="scroll-mt-4">
        <div className={`${WRAP} py-20 sm:py-28`}>
          <h2 className={`${HEADING} max-w-4xl text-navy`}>Чиним, моем, собираем и учим</h2>
          <div className="mt-12 sm:mt-16">
            <ServiceDirectory categories={ROOT_CATEGORIES} />
          </div>
        </div>
      </section>

      <section id="how-it-works" className="scroll-mt-4 border-t border-line">
        <div className={`${WRAP} py-20 sm:py-28`}>
          <h2 className={`${HEADING} text-navy`}>Как это работает</h2>
          <div className="mt-12 sm:mt-20">
            <RequestTalk />
          </div>
        </div>
      </section>

      <section className="overflow-hidden bg-navy text-white">
        <div className={`${WRAP} grid items-center gap-12 py-20 sm:py-28 lg:grid-cols-2 lg:gap-20`}>
          <div className="mx-auto w-full max-w-[36rem]">
            <Peephole />
          </div>
          <div>
            <h2 className={HEADING}>Вы знаете, кто за дверью</h2>
            <dl className="mt-10 flex flex-col gap-7">
              {TRUST.map((item) => (
                <div key={item.term}>
                  <dt className="text-xl font-bold tracking-tight">{item.term}</dt>
                  <dd className="mt-1.5 max-w-lg leading-relaxed text-white/70">{item.text}</dd>
                </div>
              ))}
            </dl>
          </div>
        </div>
      </section>

      <section id="cities" className="scroll-mt-4">
        <div className={`${WRAP} py-20 sm:py-28`}>
          <h2 className={`${HEADING} max-w-3xl text-navy`}>По обе стороны перевала</h2>
          <div className="mt-10 lg:mt-4">
            <CityRoute />
          </div>
        </div>
      </section>

      <section className="bg-sky">
        <div className={`${WRAP} grid items-center gap-12 py-20 sm:py-28 lg:grid-cols-[minmax(0,7fr)_minmax(0,5fr)]`}>
          <div>
            <h2 className={`${HEADING} text-navy`}>Вы сами мастер? Заказы найдут вас</h2>
            <p className="mt-6 max-w-lg text-lg leading-relaxed text-navy">
              Оставьте анкету сейчас. Когда сервис запустится, мы активируем профиль, и заявки по
              вашему делу и городу начнут приходить вам.
            </p>
            <ButtonLink href="/master" size="lg" className="mt-8">
              Оставить анкету мастера
            </ButtonLink>
          </div>
          <LeadReceipt />
        </div>
      </section>

      <section
        className={`${WRAP} grid gap-x-12 gap-y-6 py-12 sm:py-16 lg:grid-cols-[minmax(0,1fr)_minmax(0,3fr)]`}
      >
        <h2 className="text-3xl font-bold leading-[1.02] tracking-[-0.035em] text-navy sm:text-4xl">
          Частые вопросы
        </h2>
        <dl className="grid gap-x-10 gap-y-6 sm:grid-cols-2">
          {FAQ.map((item) => (
            <div key={item.q}>
              <dt className="font-bold leading-snug text-navy">{item.q}</dt>
              <dd className="mt-1 text-[0.95rem] leading-snug text-muted">{item.a}</dd>
            </div>
          ))}
        </dl>
      </section>
    </>
  );
}
