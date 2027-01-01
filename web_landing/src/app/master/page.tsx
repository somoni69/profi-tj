import type { Metadata } from "next";
import MasterLeadForm from "@/components/MasterLeadForm";
import MasterPath from "@/components/MasterPath";
import MasterScene from "@/components/MasterScene";
import { getSiteUrl } from "@/lib/config";
import { buildStaticMetadata } from "@/lib/seo";

export const metadata: Metadata = buildStaticMetadata({
  title: "Мастерам — заказы рядом с домом | Profi TJ",
  description:
    "Предрегистрация мастеров в Profi TJ: сантехники, электрики, ремонт техники, клининг, репетиторы. Сейчас сервис бесплатный для мастеров и клиентов.",
  path: "/master",
  siteUrl: getSiteUrl(),
  ogTitle: "Вы мастер? Заказы найдут вас",
  ogDescription:
    "Анкета займёт минуту и ничего не стоит. Мы вам позвоним.",
});

export default function MasterPage() {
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
          Сейчас всё бесплатно
        </h2>
        <div className="mt-8 rounded-3xl bg-navy p-5 text-white sm:mt-10 sm:p-8">
          <p className="text-lg leading-snug text-white/90 sm:text-xl">
            Размещение анкеты, отклики на заказы, контакты клиентов и чаты сейчас бесплатные для мастеров, компаний и клиентов.
          </p>
          <p className="mt-3 leading-snug text-white/75">
            Оплачивать ничего не нужно: оставьте анкету, и мы позвоним.
          </p>
        </div>
      </section>
    </>
  );
}
