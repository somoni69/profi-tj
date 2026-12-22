import type { Metadata } from "next";
import MasterLeadForm from "@/components/MasterLeadForm";
import { getSiteUrl } from "@/lib/config";
import { buildStaticMetadata } from "@/lib/seo";

export const metadata: Metadata = buildStaticMetadata({
  title: "Мастерам — станьте проверенным усто | Profi TJ",
  description:
    "Предрегистрация мастеров в Profi TJ: сантехники, электрики, ремонт техники, клининг, репетиторы. Отклики на заказы от 3 сомони.",
  path: "/master",
  siteUrl: getSiteUrl(),
  ogTitle: "Станьте проверенным усто в Душанбе",
  ogDescription:
    "Оставьте анкету до запуска сервиса. После активации профиля вы сможете откликаться на заказы.",
});

const BENEFITS = [
  {
    title: "Отклики от 3 сомони",
    text: "Платите за отклик на конкретный заказ: 3–8 сомони в зависимости от категории. Открытие контакта, когда клиент вас выбрал или захотел связаться, — ещё 8–13 сомони. Сначала списывается бонусный баланс, если он есть.",
  },
  {
    title: "Заказы сами находят вас",
    text: "Клиенты оставляют заявки, вы получаете уведомления по вашей категории и городу и откликаетесь только на подходящие.",
  },
  {
    title: "Бейдж «Паспорт проверен»",
    text: "Проверка паспорта администрацией повышает доверие: клиенты охотнее пускают проверенного усто в дом.",
  },
  {
    title: "Честный рейтинг",
    text: "Отзывы только по завершённым заказам. Хорошая работа приносит высокий рейтинг и больше заказов.",
  },
];

const FLOW = [
  "Клиент публикует заявку, вы откликаетесь: с баланса списывается 3–8 сомони, бонусные тратятся первыми.",
  "Клиент открывает контакты или выбирает вас: списывается ещё 8–13 сомони.",
  "Вы выполняете заказ и получаете отзыв.",
];

export default function MasterPage() {
  return (
    <div className="mx-auto grid max-w-6xl items-start gap-12 px-4 pb-20 pt-10 sm:px-6 sm:pt-16 lg:grid-cols-[minmax(0,7fr)_minmax(0,5fr)]">
      <div>
        <h1 className="text-balance text-4xl font-semibold leading-[1.08] tracking-[-0.025em] text-navy sm:text-5xl">
          Станьте проверенным усто в Душанбе и получайте заказы рядом
        </h1>
        <p className="mt-5 max-w-xl text-pretty text-lg leading-relaxed text-muted">
          Profi TJ запускается в Душанбе, Худжанде, Бохтаре, Кулябе, Канибадаме и Истаравшане.
          Оставьте анкету сейчас. При запуске мы активируем ваш профиль.
        </p>

        <h2 className="mt-14 text-2xl font-semibold tracking-tight text-navy">
          Почему выгодно быть на Profi TJ
        </h2>
        <dl className="mt-5 divide-y divide-line border-y border-line">
          {BENEFITS.map((benefit) => (
            <div key={benefit.title} className="grid gap-2 py-5 sm:grid-cols-[12rem_1fr] sm:gap-6">
              <dt className="font-semibold text-navy">{benefit.title}</dt>
              <dd className="leading-relaxed text-muted">{benefit.text}</dd>
            </div>
          ))}
        </dl>

        <div className="mt-8 rounded-3xl bg-navy p-6 text-white sm:p-8">
          <h2 className="text-xl font-semibold tracking-tight">Как это работает</h2>
          <ol className="mt-4 flex list-decimal flex-col gap-3 pl-5 leading-relaxed marker:text-white/50">
            {FLOW.map((step) => (
              <li key={step}>{step}</li>
            ))}
          </ol>
          <p className="mt-5 border-t border-white/15 pt-4 text-sm leading-relaxed text-white/70">
            Если контакты с вами не открыли, деньги за отклик возвращаются, когда заказ отменён или
            завершён. Заказ без выбранного мастера закрывается сам через 7 дней.
          </p>
        </div>
      </div>

      <div className="rounded-3xl bg-surface p-3 sm:p-4 lg:sticky lg:top-24">
        <div className="rounded-2xl bg-white p-5 sm:p-7">
          <h2 className="text-2xl font-semibold tracking-tight text-navy">Анкета мастера</h2>
          <p className="mt-1 text-sm text-muted">
            Предрегистрация до запуска сервиса. Это займёт минуту.
          </p>
          <div className="mt-6">
            <MasterLeadForm />
          </div>
        </div>
      </div>
    </div>
  );
}
