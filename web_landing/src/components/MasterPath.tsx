/** Путь мастера к заказам: так устроено приложение, без лишних обещаний. */
const STOPS = [
  { title: "Анкета", text: "Имя, телефон и ваше дело. Мы вам позвоним." },
  { title: "Проверка", text: "Мы смотрим анкету. После одобрения вас видят клиенты в приложении и на сайте." },
  {
    title: "Заказы и чаты",
    text: "Бесплатно откликаетесь на заявки города, предлагаете свою цену и общаетесь в чате.",
  },
];

export default function MasterPath() {
  return (
    <ol className="grid gap-0 border-l-[5px] border-navy pl-6 sm:grid-cols-3 sm:gap-8 sm:border-l-0 sm:border-t-[5px] sm:pl-0">
      {STOPS.map((stop) => (
        <li
          key={stop.title}
          className="relative pb-7 before:absolute before:-left-[2.35rem] before:top-1 before:size-5 before:rounded-full before:border-[5px] before:border-navy before:bg-white last:pb-0 sm:pb-0 sm:pt-8 sm:before:-top-[0.8rem] sm:before:left-0"
        >
          <h3 className="text-2xl font-bold leading-none tracking-tight text-navy sm:text-3xl">
            {stop.title}
          </h3>
          <p className="mt-2 max-w-xs leading-snug text-muted">{stop.text}</p>
        </li>
      ))}
    </ol>
  );
}
