import { ROOT_CATEGORIES, leadPriceFrom } from "@/lib/catalog";

/** Сколько мастер платит сервису: чек вместо тарифной таблицы. */
export default function LeadReceipt() {
  return (
    <div className="receipt mx-auto w-full max-w-md bg-white px-7 pb-12 pt-8 sm:px-9">
      <p className="text-center text-xl font-bold tracking-tight text-navy">Отклик на заявку</p>
      <p className="mt-1 text-center text-sm text-muted">цена в сомони, зависит от услуги</p>
      <dl className="mt-6 border-t-2 border-dashed border-navy/25 pt-4">
        {ROOT_CATEGORIES.map((category) => (
          <div key={category.slug} className="flex items-baseline justify-between gap-5 py-2">
            <dt className="leading-snug text-navy">{category.name.ru}</dt>
            <dd className="whitespace-nowrap text-lg font-bold text-navy">
              от {leadPriceFrom(category)}
            </dd>
          </div>
        ))}
        <div className="mt-3 flex items-baseline justify-between gap-5 border-t-2 border-dashed border-navy/25 pt-5">
          <dt className="leading-snug text-navy">Клиент открыл контакты или выбрал вас</dt>
          <dd className="whitespace-nowrap text-lg font-bold text-navy">ещё 8–13</dd>
        </div>
      </dl>
      <p className="mt-5 border-t-2 border-dashed border-navy/25 pt-5 text-sm leading-relaxed text-muted">
        Контакты не открыли? Деньги за отклик вернутся после отмены или завершения заказа. Заказ
        без выбранного мастера закрывается сам через 7 дней.
      </p>
    </div>
  );
}
