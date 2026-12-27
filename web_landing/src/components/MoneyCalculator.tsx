"use client";

import { useId, useState, type CSSProperties } from "react";
import { contactPrice, findCategory } from "@/lib/catalog";

const SERVICES = [
  "santekhniki",
  "elektriki",
  "konditsionery",
  "uborka-kvartir",
  "sborka-mebeli",
  "matematika",
]
  .map(findCategory)
  .filter((category) => category !== undefined);

const MIN = 50;
const MAX = 1000;

function Fee({ swatch, children, value }: { swatch: string; children: string; value: number }) {
  return (
    <div className="flex items-start gap-3">
      <dt className="flex flex-1 items-start gap-3 leading-snug text-white/75">
        <span aria-hidden="true" className={`mt-1 h-3.5 w-3.5 shrink-0 rounded ${swatch}`} />
        {children}
      </dt>
      <dd className="text-xl font-bold leading-tight">{value}</dd>
    </div>
  );
}

/**
 * Цены для мастера живым расчётом: сумма заказа минус отклик и контакты.
 * Цены точные для выбранной услуги, сумму заказа задаёт сам мастер.
 */
export default function MoneyCalculator() {
  const rangeId = useId();
  const [service, setService] = useState(SERVICES[0]);
  const [order, setOrder] = useState(200);

  const lead = Number(service.leadPriceTjs);
  const contact = contactPrice(service);
  const rest = order - lead - contact;

  return (
    <div className="@container rounded-3xl bg-navy p-5 text-white sm:p-8">
      <div className="grid gap-8 @3xl:grid-cols-2 @3xl:gap-14">
        <div>
          <div role="group" aria-label="Услуга" className="flex flex-wrap gap-2">
            {SERVICES.map((item) => (
              <button
                key={item.slug}
                type="button"
                aria-pressed={item === service}
                onClick={() => setService(item)}
                className={`rounded-xl px-3.5 py-2 text-[0.95rem] font-semibold transition-colors ${
                  item === service
                    ? "bg-white text-navy"
                    : "bg-white/10 text-white hover:bg-white/20"
                }`}
              >
                {item.name.ru}
              </button>
            ))}
          </div>

          <label htmlFor={rangeId} className="mt-8 flex items-baseline justify-between gap-4">
            <span className="text-white/75">Заказ на</span>
            <span className="text-2xl font-bold">{order} сомони</span>
          </label>
          <input
            id={rangeId}
            type="range"
            min={MIN}
            max={MAX}
            step={10}
            value={order}
            aria-valuetext={`${order} сомони`}
            onChange={(event) => setOrder(Number(event.target.value))}
            className="money-range mt-1"
            style={{ "--fill": `${((order - MIN) / (MAX - MIN)) * 100}%` } as CSSProperties}
          />
        </div>

        <div>
          <p className="text-white/75">Вам остаётся</p>
          <output htmlFor={rangeId} className="mt-1 flex items-baseline gap-3">
            <span className="text-7xl font-extrabold leading-none tracking-[-0.05em] @3xl:text-8xl">
              {rest}
            </span>
            <span className="text-2xl font-bold">сомони</span>
          </output>

          {/* Полоса в масштабе: видно, какая часть заказа уходит сервису. */}
          <div aria-hidden="true" className="mt-6 flex h-5 gap-1">
            <span className="rounded-md bg-white" style={{ flexGrow: rest }} />
            <span className="min-w-2 rounded-md bg-[#8f979f]" style={{ flexGrow: lead }} />
            <span className="min-w-2 rounded-md bg-[#5d646c]" style={{ flexGrow: contact }} />
          </div>

          <dl className="mt-5 flex flex-col gap-3">
            <Fee swatch="bg-[#8f979f]" value={lead}>
              Отклик на заявку
            </Fee>
            <Fee swatch="bg-[#5d646c]" value={contact}>
              Клиент открыл контакты или выбрал вас
            </Fee>
          </dl>
        </div>
      </div>

      <p className="mt-7 border-t border-white/15 pt-5 leading-snug text-white/75">
        <span className="font-semibold text-white">Не выбрали? Отклик вернём.</span> Если контакты не
        открывали, деньги придут, когда заказ завершат или отменят.
      </p>
    </div>
  );
}
