import type { Metadata } from "next";
import MasterLeadForm from "@/components/MasterLeadForm";
import Badge from "@/components/ui/Badge";

export const metadata: Metadata = {
  title: "Мастерам — станьте проверенным усто и получите 100 сомони | Profi TJ",
  description:
    "Предрегистрация мастеров в Profi TJ: сантехники, электрики, ремонт техники, клининг, репетиторы. 100 сомони на бонусный баланс при активации профиля, отклики на заказы от 3 сомони.",
  alternates: { canonical: "/master" },
  openGraph: {
    title: "Станьте проверенным усто в Душанбе — 100 сомони на первые заказы",
    description:
      "Оставьте анкету до запуска сервиса и получите 100 сомони на бонусный баланс при активации профиля мастера.",
    url: "/master",
  },
};

const BENEFITS = [
  {
    title: "100 сомони на старт",
    text: "Бонус на бонусный баланс при активации профиля. Отклик стоит 3–10 сомони — хватит на первые 10–30 заказов.",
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
    text: "Отзывы только по завершённым заказам. Хорошая работа = высокий рейтинг = больше заказов.",
  },
];

export default function MasterPage() {
  return (
    <>
      <section className="bg-navy text-white">
        <div className="mx-auto max-w-6xl px-4 py-14 sm:px-6">
          <Badge variant="verified">Паспорт проверен администрацией</Badge>
          <h1 className="mt-4 max-w-3xl text-3xl font-bold leading-tight sm:text-4xl">
            Станьте проверенным усто в Душанбе{" "}
            <span className="text-accent">и получите 100 сомони на первые заказы</span>
          </h1>
          <p className="mt-4 max-w-2xl text-slate-300">
            Profi TJ запускается в Душанбе, Худжанде, Бохтаре, Кулябе, Канибадаме и Истаравшане.
            Оставьте анкету сейчас — при запуске мы активируем ваш профиль и начислим приветственный
            бонус 100 сомони.
          </p>
        </div>
      </section>

      <section className="mx-auto grid max-w-6xl gap-10 px-4 py-14 sm:px-6 lg:grid-cols-2">
        <div>
          <h2 className="text-2xl font-bold text-navy">Почему выгодно быть на Profi TJ</h2>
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
            3–10 сомони, бонусные тратятся первыми) → клиент выбирает мастера → вы выполняете заказ
            и получаете отзыв. Если контакты не открыли в течение 48 часов — отклик возвращается.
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