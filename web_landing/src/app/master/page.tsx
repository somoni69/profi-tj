import type { Metadata } from "next";
import MasterLeadForm from "@/components/MasterLeadForm";
import MasterPath from "@/components/MasterPath";
import MasterPlans from "@/components/MasterPlans";
import MasterScene from "@/components/MasterScene";
import { getPaymentsEnabled } from "@/lib/api";
import { getSiteUrl } from "@/lib/config";
import { buildStaticMetadata } from "@/lib/seo";

export const metadata: Metadata = buildStaticMetadata({
  title: "Мастерам — заказы рядом с домом | Profi TJ",
  description:
    "Предрегистрация мастеров в Profi TJ: сантехники, электрики, ремонт техники, клининг, репетиторы. 10 откликов на заказы за 100 сомони.",
  path: "/master",
  siteUrl: getSiteUrl(),
  ogTitle: "Вы мастер? Заказы найдут вас",
  ogDescription:
    "Анкета займёт минуту и ничего не стоит. Мы вам позвоним.",
});

// Приём оплаты включают на бэкенде: страница узнаёт об этом без редеплоя.
export const revalidate = 3600;

export default async function MasterPage() {
  const paymentsEnabled = await getPaymentsEnabled();

  return (
    <>
      {/* Небо заходит под плавающую шапку, как на главной. */}
      <section className="-mt-20 overflow-hidden bg-sky pt-20">
        <div className="mx-auto grid max-w-7xl gap-x-16 gap-y-6 px-4 pt-3 sm:px-6 sm:pt-12 lg:grid-cols-[minmax(0,7fr)_minmax(0,5fr)] lg:grid-rows-[auto_1fr]">
          <h1 className="text-balance text-4xl font-extrabold leading-[0.95] tracking-[-0.045em] text-navy sm:text-7xl lg:text-[5.75rem] xl:text-[6.5rem]">
            Вы мастер? Заказы найдут вас
          </h1>

          {/* В разметке анкета идёт раньше рисунка: на телефоне она должна быть первой. */}
          <div className="lg:col-start-2 lg:row-span-2 lg:row-start-1 lg:pb-16">
            <h2 className="text-2xl font-bold tracking-tight text-navy">Анкета на минуту</h2>
            <p className="mt-1 text-sm leading-snug text-muted">
              Это бесплатно. Мы вам позвоним.
            </p>
            <div className="mt-5">
              <MasterLeadForm />
            </div>
          </div>

          <div className="self-end max-lg:mt-6">
            <MasterScene />
          </div>
        </div>
      </section>

      <section className="mx-auto max-w-7xl px-4 pt-14 sm:px-6 sm:pt-20">
        <h2 className="sr-only">Как начать</h2>
        <MasterPath />
      </section>

      <section className="mx-auto max-w-7xl px-4 py-14 sm:px-6 sm:py-20">
        <h2 className="text-balance text-4xl font-bold leading-[1.02] tracking-[-0.035em] text-navy sm:text-6xl">
          Сколько стоят отклики
        </h2>
        <div className="mt-8 sm:mt-10">
          <MasterPlans paymentsEnabled={paymentsEnabled} />
        </div>
      </section>
    </>
  );
}
