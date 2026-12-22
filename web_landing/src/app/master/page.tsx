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

export default function MasterPage() {
  return (
    <>
      <section className="bg-navy text-white">
        <div className="mx-auto max-w-6xl px-4 py-16 sm:px-6">
          <h1 className="max-w-3xl text-3xl font-bold leading-tight tracking-tight sm:text-4xl">
            Станьте проверенным усто в Душанбе{" "}
            <span className="text-accent">и получайте заказы рядом</span>
          </h1>
          <p className="mt-4 max-w-2xl text-slate-300">
            Profi TJ запускается в Душанбе, Худжанде, Бохтаре, Кулябе, Канибадаме и Истаравшане.
            Оставьте анкету сейчас. При запуске мы активируем ваш профиль.
          </p>
        </div>
      </section>

      <section className="mx-auto grid max-w-6xl gap-10 px-4 py-14 sm:px-6 lg:grid-cols-2">
        <div>
          <h2 className="text-2xl font-bold tracking-tight text-navy">Почему выгодно быть на Profi TJ</h2>
          <ul className="mt-6 flex flex-col gap-4">
            {BENEFITS.map((benefit) => (
              <li key={benefit.title} className="rounded-xl border border-line bg-white p-5">
                <h3 className="font-semibold text-navy">{benefit.title}</h3>
                <p className="mt-1.5 text-sm text-muted">{benefit.text}</p>
              </li>
            ))}
          </ul>
          <p className="mt-6 rounded-lg bg-primary-light p-4 text-sm text-navy">
            Как это работает: клиент публикует заявку → вы откликаетесь (с баланса списывается
            3–8 сомони, бонусные тратятся первыми) → клиент открывает контакты или выбирает мастера
            (списывается ещё 8–13 сомони) → вы выполняете заказ и получаете отзыв. Если контакты с
            вами не открыли, деньги за отклик возвращаются, когда заказ отменён или завершён; заказ
            без выбранного мастера закрывается сам через 7 дней.
          </p>
        </div>
        <div>
          <div className="rounded-2xl border border-line bg-white p-6 shadow-sm sm:p-8">
            <h2 className="text-xl font-bold text-navy">Анкета мастера</h2>
            <p className="mt-1 text-sm text-muted">
              Предрегистрация до запуска сервиса. Это займёт минуту.
            </p>
            <div className="mt-6">
              <MasterLeadForm />
            </div>
          </div>
        </div>
      </section>
    </>
  );
}