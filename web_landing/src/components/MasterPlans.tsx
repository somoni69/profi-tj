import { MASTER_PLANS } from "@/lib/plans";

interface MasterPlansProps {
  /** Принимает ли сервис оплату сейчас; null — неизвестно, тогда о ней молчим. */
  paymentsEnabled?: boolean | null;
}

/** Пакеты откликов и тариф для компаний. */
export default function MasterPlans({ paymentsEnabled = null }: MasterPlansProps) {
  return (
    <div className="@container rounded-3xl bg-navy p-5 text-white sm:p-8">
      <ul className="grid gap-4 @3xl:grid-cols-3">
        {MASTER_PLANS.map((plan) => (
          <li key={plan.code} className="rounded-2xl bg-white/10 p-5">
            <h3 className="text-xl font-bold">{plan.name}</h3>
            <p className="mt-4 flex items-baseline gap-2">
              <span className="text-5xl font-extrabold leading-none tracking-[-0.04em]">{plan.price}</span>
              <span className="text-lg font-bold">сомони</span>
            </p>
            <p className="mt-3 text-white/75">{plan.responses} откликов на заказы</p>
          </li>
        ))}
      </ul>
      <p className="mt-6 leading-snug text-white/75">
        Один заказ стоит один отклик. Контакты клиента и чат после отклика бесплатные. Потраченный отклик не
        возвращается.
      </p>
      {paymentsEnabled !== null && (
        <p className="mt-3 font-semibold leading-snug">
          {paymentsEnabled
            ? "Пакет оплачивают переводом. Оплату подтверждает администратор."
            : "Купить пакет пока нельзя: приём оплаты ещё не открыт. Анкету можно оставить уже сейчас, она бесплатная."}
        </p>
      )}
      <div className="mt-7 border-t border-white/15 pt-5">
        <h3 className="text-xl font-bold">Для компаний</h3>
        <p className="mt-1 leading-snug text-white/75">
          Разместите услуги компании и откликайтесь без лимита. Цена договорная: оставьте анкету, и мы позвоним.
        </p>
      </div>
    </div>
  );
}
