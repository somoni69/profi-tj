import type { Metadata } from "next";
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
          <h1 className="text-[2.75rem] font-extrabold leading-[0.95] tracking-[-0.045em] text-navy sm:text-7xl lg:text-[7.25rem]">
            Что-то сломалось?
            <br />
            Есть усто.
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
            <h2 className={`${HEADING} text-navy`}>Вы сами усто? Заказы найдут вас</h2>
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

      <section className={`${WRAP} py-20 sm:py-28`}>
        <h2 className={`${HEADING} text-navy`}>Частые вопросы</h2>
        <dl className="mt-12 grid gap-x-12 gap-y-10 sm:mt-16 sm:grid-cols-2 lg:grid-cols-3">
          {FAQ.map((item) => (
            <div key={item.q}>
              <dt className="text-xl font-bold leading-snug tracking-tight text-navy">{item.q}</dt>
              <dd className="mt-2.5 leading-relaxed text-muted">{item.a}</dd>
            </div>
          ))}
        </dl>
      </section>
    </>
  );
}
