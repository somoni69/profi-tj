import Badge from "@/components/ui/Badge";

const OFFERS = [
  { master: "Мастер А", note: "Сможет сегодня после 18:00", price: 180, chosen: true },
  { master: "Мастер Б", note: "Сможет завтра утром", price: 150, chosen: false },
  { master: "Мастер В", note: "Сможет в субботу", price: 220, chosen: false },
];

/**
 * Пример того, как заказчик видит отклики. Данные вымышленные и так и
 * подписаны: ни имён, ни рейтингов, чтобы их не приняли за настоящие анкеты.
 */
export default function RequestExample() {
  return (
    <figure className="rounded-3xl bg-surface p-3 sm:p-4">
      <div className="rounded-2xl bg-navy p-5 text-white sm:p-6">
        <p className="text-sm text-white/60">Заявка · Душанбе, 103 мкр</p>
        <p className="mt-1 text-xl font-semibold tracking-tight">
          Кондиционер гудит и не холодит
        </p>
      </div>
      <ul className="mt-3 flex flex-col gap-2">
        {OFFERS.map((offer) => (
          <li
            key={offer.master}
            className={`rounded-2xl bg-white p-4 sm:px-5 ${offer.chosen ? "ring-2 ring-primary" : ""}`}
          >
            <div className="flex items-baseline justify-between gap-3">
              <span className="font-semibold text-navy">{offer.master}</span>
              <span className="whitespace-nowrap text-lg font-semibold text-navy">
                {offer.price} сомони
              </span>
            </div>
            <p className="mt-0.5 text-sm text-muted">{offer.note}</p>
            {offer.chosen && (
              <div className="mt-3 flex flex-wrap items-center justify-between gap-2">
                <Badge />
                <span className="text-sm font-semibold text-primary">Выбран вами</span>
              </div>
            )}
          </li>
        ))}
      </ul>
      <figcaption className="px-2 pb-1 pt-3 text-sm text-muted">
        Пример: так выглядят отклики на заявку. Мастера и цены вымышлены.
      </figcaption>
    </figure>
  );
}
