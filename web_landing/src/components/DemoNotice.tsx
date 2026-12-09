import { getDictionary } from "@/lib/i18n";

/** Честная пометка demo-режима: «Примеры анкет — сервис запускается». */
export default function DemoNotice() {
  const t = getDictionary();
  return (
    <p
      role="note"
      className="rounded-lg border border-amber-200 bg-accent-light px-4 py-3 text-sm font-medium text-accent-text"
    >
      {t.demo.notice}. Анкеты ниже вымышленные, реальные мастера появятся после запуска
      сервиса.
    </p>
  );
}