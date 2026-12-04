import type { Metadata } from "next";
import Link from "next/link";
import ReportForm from "@/components/ReportForm";
import { getSiteUrl } from "@/lib/config";
import { isReportableType } from "@/lib/report";
import { buildStaticMetadata } from "@/lib/seo";

export const metadata: Metadata = {
  ...buildStaticMetadata({
    title: "Пожаловаться — Profi TJ",
    description:
      "Подать жалобу на анкету мастера, заказ или отзыв. Без регистрации и без номера телефона — жалобу рассматривает администрация.",
    path: "/report",
    siteUrl: getSiteUrl(),
  }),
  // Служебная страница: в поиск не нужна.
  robots: { index: false, follow: false },
};

interface ReportPageProps {
  searchParams: Promise<{ type?: string; id?: string }>;
}

/**
 * Страница жалобы для гостя (без авторизации).
 * Приходит с анкеты мастера: /report?type=user&id=<uuid>.
 */
export default async function ReportPage({ searchParams }: ReportPageProps) {
  const params = await searchParams;
  const type = isReportableType(params.type) ? params.type : "user";
  const id = typeof params.id === "string" ? params.id : "";

  return (
    <div className="mx-auto max-w-2xl px-4 py-12 sm:px-6">
      <nav aria-label="Хлебные крошки">
        <ol className="flex flex-wrap items-center gap-1.5 text-sm text-muted">
          <li>
            <Link href="/" className="hover:text-primary">
              Главная
            </Link>
          </li>
          <li aria-hidden="true">/</li>
          <li aria-current="page" className="font-medium text-navy">
            Пожаловаться
          </li>
        </ol>
      </nav>

      <h1 className="mt-6 text-3xl font-bold tracking-tight text-navy">Пожаловаться</h1>
      <p className="mt-2 text-sm text-muted">
        Сообщите о мошенничестве, спаме или оскорблениях. Регистрация и номер телефона не нужны —
        жалобу рассматривает администрация сервиса.
      </p>

      <div className="mt-8 rounded-2xl border border-line bg-white p-6 shadow-sm sm:p-8">
        <ReportForm initialType={type} initialId={id} />
      </div>

      <p className="mt-6 text-xs text-muted">
        Ложные и злонамеренные жалобы сами могут повлечь ограничения. Описания ситуации без
        лишних данных о третьих лицах помогают разобраться быстрее.
      </p>
    </div>
  );
}
