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

/** Всё, что мастеру важно знать про деньги до регистрации. */
const MONEY = [
  { value: "3–8", text: "сомони за отклик на заявку" },
  { value: "+8–13", text: "если клиент открыл ваши контакты или выбрал вас" },
  { value: "Вернём", text: "за отклик, если контакты не открыли, а заказ завершён или отменён" },
];

export default function MasterPage() {
  return (
    <div className="mx-auto grid max-w-7xl items-start gap-6 px-4 pb-20 pt-2 sm:px-6 sm:pt-12 lg:grid-cols-[minmax(0,7fr)_minmax(0,5fr)] lg:grid-rows-[auto_1fr] lg:gap-x-16 lg:gap-y-10">
      <div>
        <h1 className="text-balance text-4xl font-extrabold leading-[0.98] tracking-[-0.045em] text-navy sm:text-7xl">
          Вы усто? Заказы найдут вас
        </h1>
        <p className="mt-5 hidden max-w-md text-lg leading-snug text-muted lg:block">
          Оставьте анкету. Когда сервис запустится, мы активируем ваш профиль.
        </p>
      </div>

      {/* В разметке анкета идёт раньше цен: на телефоне она должна быть первой. */}
      <div className="rounded-3xl bg-sky p-3 sm:p-4 lg:col-start-2 lg:row-span-2 lg:row-start-1">
        <div className="rounded-2xl bg-white p-5 sm:p-7">
          <h2 className="text-2xl font-bold tracking-tight text-navy">Анкета на минуту</h2>
          <p className="mt-1 text-sm leading-snug text-muted lg:hidden">
            Активируем профиль, когда сервис запустится.
          </p>
          <div className="mt-5">
            <MasterLeadForm />
          </div>
        </div>
      </div>

      <dl className="border-t-[3px] border-navy max-lg:mt-8">
        {MONEY.map((item) => (
          <div
            key={item.value}
            className="grid items-center gap-x-6 gap-y-1 border-b border-line py-5 sm:grid-cols-[11rem_1fr]"
          >
            <dt className="text-4xl font-bold tracking-[-0.035em] text-navy">{item.value}</dt>
            <dd className="max-w-xs leading-snug text-muted">{item.text}</dd>
          </div>
        ))}
      </dl>
    </div>
  );
}
