import Badge from "@/components/ui/Badge";

function Note({ title, children }: { title: string; children: string }) {
  return (
    <div className="lg:pt-2">
      <h3 className="text-xl font-bold leading-tight tracking-tight text-navy">{title}</h3>
      <p className="mt-1.5 max-w-xs leading-snug text-muted">{children}</p>
    </div>
  );
}

const STEP = "grid gap-4 lg:grid-cols-[17rem_1fr] lg:gap-12";
const OURS =
  "w-fit max-w-3xl rounded-[1.75rem] rounded-bl-md bg-navy px-6 py-5 text-2xl font-semibold leading-snug tracking-tight text-white sm:px-9 sm:py-6 sm:text-4xl";

/**
 * Путь заявки с сайта: форма → администратор подбирает мастера и звонит →
 * клиент соглашается. Отклики нескольких мастеров есть только в приложении,
 * поэтому здесь их нет. Имя и цена вымышлены, это сказано прямо.
 */
export default function RequestTalk() {
  return (
    <ol className="flex flex-col gap-9 lg:gap-10">
      <li className={STEP}>
        <Note title="Вы пишете, что случилось">Два поля: что нужно и телефон.</Note>
        <p className={OURS}>Кондиционер гудит и не холодит. Лучше вечером.</p>
      </li>

      <li className={STEP}>
        <Note title="Мы находим мастера и звоним">Называем цену и время.</Note>
        <div className="flex w-full max-w-3xl flex-col gap-4 rounded-[1.75rem] rounded-br-md bg-surface px-6 py-5 sm:flex-row sm:items-center sm:justify-between sm:px-9 sm:py-6 lg:justify-self-end">
          <div>
            <p className="flex flex-wrap items-center gap-x-3 gap-y-1 text-lg font-bold text-navy">
              Далер
              <Badge />
            </p>
            <p className="mt-1 text-xl leading-snug text-navy sm:text-2xl">
              Приедет сегодня в половине седьмого
            </p>
          </div>
          <p className="whitespace-nowrap text-4xl font-bold tracking-tight text-navy">
            180<span className="ml-1.5 text-base font-medium text-muted">сомони</span>
          </p>
        </div>
      </li>

      <li className={STEP}>
        <Note title="Вы решаете">Подходит или нет, выбор за вами.</Note>
        <div>
          <p className={OURS}>Да, жду его сегодня.</p>
          <p className="mt-4 text-sm text-muted">Это пример: имя и цена вымышлены.</p>
        </div>
      </li>
    </ol>
  );
}
