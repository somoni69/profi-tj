import type { Metadata } from "next";
import MasterScene from "@/components/MasterScene";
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
    "Сантехники, электрики, ремонт техники и кондиционеров, клининг, «Усто на час», репетиторы и автоинструкторы. Опишите задачу: подберём мастера и позвоним. Душанбе, Худжанд, Бохтар, Куляб.",
  path: "/",
  siteUrl: getSiteUrl(),
  ogTitle: "Profi TJ — проверенные мастера в Таджикистане",
  ogDescription:
    "Опишите, что случилось: подберём мастера и позвоним вам. Заявка бесплатная.",
});

const TRUST = [
  {
    term: "Бейдж «Паспорт проверен»",
    text: "Администратор сам сверил паспорт мастера с его селфи. Нет бейджа, значит, проверки ещё не было.",
  },
  {
    term: "Отзыв только после заказа",
    text: "Оценить мастера может лишь тот, кто закрыл с ним заказ.",
  },
  {
    term: "Жалоба без регистрации",
    text: "Кнопка есть в каждой анкете, разбирает администратор.",
  },
];

const FAQ = [
  {
    q: "Сколько стоит заявка?",
    a: "Нисколько. Вы платите только за работу, прямо мастеру.",
  },
  {
    q: "Сколько стоит работа?",
    a: "Цену называет мастер, когда узнает задачу. Соглашаться или нет, решаете вы.",
  },
  {
    q: "Все ли мастера проверены?",
    a: "Проверенных видно по бейджу «Паспорт проверен». Фото документов видит только администратор.",
  },
  {
    q: "Кто отвечает за качество?",
    a: "Сам мастер. Мы помогаем его найти, а отзывы помогают выбрать надёжного.",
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
            <br />
            Есть Profi<span className="text-primary">.tj</span>
          </h1>
          <div className="mt-7 grid items-center gap-6 lg:mt-10 lg:grid-cols-[minmax(0,7fr)_minmax(0,5fr)] lg:gap-12">
            <SearchBar />
            <p className="max-w-md text-pretty text-lg leading-snug text-navy">
              Напишите, что случилось, или нажмите на сломанную вещь в доме. Подберём мастера и
              позвоним вам.
            </p>
          </div>
        </div>
        <House />
      </section>

      <section id="how-it-works" className="scroll-mt-4">
        <div className={`${WRAP} py-16 sm:py-24`}>
          <h2 className={`${HEADING} text-navy`}>Одна заявка, один звонок</h2>
          <div className="mt-10 sm:mt-14">
            <RequestTalk />
          </div>
        </div>
      </section>

      <section id="categories" className="scroll-mt-4 border-t border-line">
        <div className={`${WRAP} py-16 sm:py-24`}>
          <h2 className={`${HEADING} max-w-4xl text-navy`}>Чиним, моем, собираем и учим</h2>
          <div className="mt-10 sm:mt-14">
            <ServiceDirectory categories={ROOT_CATEGORIES} />
          </div>
        </div>
      </section>

      <section className="overflow-hidden bg-navy text-white">
        <div className={`${WRAP} grid items-center gap-10 py-16 sm:py-20 lg:grid-cols-2 lg:gap-20`}>
          <div className="mx-auto w-full max-w-[30rem]">
            <Peephole />
          </div>
          <div>
            <h2 className={HEADING}>Вы знаете, кто за дверью</h2>
            <dl className="mt-8 flex flex-col gap-6">
              {TRUST.map((item) => (
                <div key={item.term}>
                  <dt className="text-xl font-bold tracking-tight">{item.term}</dt>
                  <dd className="mt-1.5 max-w-lg leading-snug text-white/70">{item.text}</dd>
                </div>
              ))}
            </dl>
          </div>
        </div>
      </section>

      <section className="overflow-hidden bg-sky">
        <div className={`${WRAP} grid gap-x-12 gap-y-10 pt-16 sm:pt-20 lg:grid-cols-2`}>
          <div className="self-center lg:pb-20">
            <h2 className="text-4xl font-bold leading-[1.02] tracking-[-0.035em] text-navy sm:text-6xl lg:text-[3.4rem] xl:text-[4rem]">
              Вы сами мастер?
              <br />
              Заказы найдут вас
            </h2>
            <p className="mt-5 max-w-md text-lg leading-snug text-navy">
              Анкета займёт минуту. Позвоним, когда сервис запустится.
            </p>
            <ButtonLink href="/master" size="lg" className="mt-7">
              Оставить анкету мастера
            </ButtonLink>
          </div>
          <div className="self-end">
            <MasterScene />
          </div>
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
