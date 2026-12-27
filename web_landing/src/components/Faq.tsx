import type { FaqItem } from "@/lib/service-content";

/**
 * Частые вопросы раскрывающимся списком. Ответы всегда есть в разметке:
 * их читают поисковики и ИИ-ассистенты, а раскрывает сам браузер, без скриптов.
 */
export default function Faq({ items }: { items: FaqItem[] }) {
  return (
    <div className="divide-y divide-line border-y border-line">
      {items.map((item) => (
        <details key={item.q} className="faq group">
          <summary className="flex cursor-pointer items-center justify-between gap-6 py-5 text-lg font-bold leading-snug tracking-tight text-navy transition-colors hover:text-primary sm:text-xl">
            {item.q}
            <span
              aria-hidden="true"
              className="relative h-5 w-5 shrink-0 before:absolute before:left-0 before:top-1/2 before:h-0.5 before:w-5 before:-translate-y-1/2 before:rounded-full before:bg-current after:absolute after:left-1/2 after:top-0 after:h-5 after:w-0.5 after:-translate-x-1/2 after:rounded-full after:bg-current after:transition-transform after:duration-200 group-open:after:scale-y-0 motion-reduce:after:transition-none"
            />
          </summary>
          <p className="max-w-2xl pb-6 pr-10 leading-relaxed text-muted">{item.a}</p>
        </details>
      ))}
    </div>
  );
}
