import type { PaginationTruncation } from "@/lib/types";

/**
 * Уведомление об усечённой выборке каталога.
 *
 * Список анкет ограничен потолком запросов (см. MAX_SPECIALIST_PAGES), и если
 * анкет больше — показываем только часть. Молчать об этом нельзя: страница
 * выглядит как полный каталог (аудит W-L4).
 */
export default function TruncationNotice({ truncation }: { truncation: PaginationTruncation }) {
  const { shown, total } = truncation;
  return (
    <p
      role="status"
      className="mt-4 rounded-xl border border-amber-200 bg-accent-light px-4 py-3 text-sm text-navy"
    >
      Показаны первые {shown} из {total} анкет — полный список не помещается в одну выборку.
      Уточните запрос (город, услуга) или посмотрите все анкеты в приложении Profi TJ.
    </p>
  );
}
