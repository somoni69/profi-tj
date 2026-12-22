import Badge from "@/components/ui/Badge";

const OFFERS = [
  { name: "Далер", text: "Приеду сегодня в половине седьмого.", price: 180, verified: true },
  { name: "Сухроб", text: "Могу завтра с утра.", price: 150, verified: false },
  { name: "Мехрубон", text: "В субботу. Заправка фреоном входит.", price: 220, verified: true },
];

function Note({ title, children }: { title: string; children: string }) {
  return (
    <div className="lg:pt-2">
      <h3 className="text-xl font-bold tracking-tight text-navy">{title}</h3>
      <p className="mt-1.5 max-w-xs leading-relaxed text-muted">{children}</p>
    </div>
  );
}

/**
 * «Как это работает» показано разговором: заявка, три ответа, выбор.
 * Имена и цены вымышлены, под рисунком это сказано прямо.
 */
export default function RequestTalk() {
  return (
    <ol className="flex flex-col gap-12 lg:gap-16">
      <li className="grid gap-5 lg:grid-cols-[17rem_1fr] lg:gap-12">
        <Note title="Вы пишете, что случилось">
          Своими словами, как соседу. Это бесплатно.
        </Note>
        <p className="max-w-3xl justify-self-start rounded-[1.75rem] rounded-bl-md bg-navy px-6 py-5 text-2xl font-semibold leading-snug tracking-tight text-white sm:px-9 sm:py-7 sm:text-4xl">
          Кондиционер гудит и не холодит. 103&nbsp;мкр, лучше вечером после шести.
        </p>
      </li>

      <li className="grid gap-5 lg:grid-cols-[17rem_1fr] lg:gap-12">
        <Note title="Мастера называют цену">
          Отвечают те, кто работает в вашем городе. Обзванивать никого не нужно.
        </Note>
        <ul className="flex flex-col items-start gap-3 lg:items-end">
          {OFFERS.map((offer) => (
            <li
              key={offer.name}
              className="flex w-full max-w-2xl flex-col gap-3 rounded-[1.75rem] rounded-br-md bg-surface px-6 py-5 sm:flex-row sm:items-center sm:justify-between sm:px-8"
            >
              <div>
                <p className="flex flex-wrap items-center gap-x-3 gap-y-1 font-semibold text-navy">
                  {offer.name}
                  {offer.verified && <Badge />}
                </p>
                <p className="mt-1 text-lg text-navy">{offer.text}</p>
              </div>
              <p className="whitespace-nowrap text-3xl font-bold tracking-tight text-navy">
                {offer.price}
                <span className="ml-1.5 text-base font-medium text-muted">сомони</span>
              </p>
            </li>
          ))}
        </ul>
      </li>

      <li className="grid gap-5 lg:grid-cols-[17rem_1fr] lg:gap-12">
        <Note title="Вы выбираете одного">
          По цене, рейтингу и отзывам. Телефон мастера открывается, когда вы решили связаться.
        </Note>
        <div>
          <p className="max-w-3xl justify-self-start rounded-[1.75rem] rounded-bl-md bg-navy px-6 py-5 text-2xl font-semibold leading-snug tracking-tight text-white sm:px-9 sm:py-7 sm:text-4xl">
            Далер, жду вас сегодня.
          </p>
          <p className="mt-6 text-sm text-muted">
            Это пример переписки: имена и цены вымышлены.
          </p>
        </div>
      </li>
    </ol>
  );
}
