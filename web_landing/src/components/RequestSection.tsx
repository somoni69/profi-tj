import type { ReactNode } from "react";

/** Красный блок с формой заявки: главное действие страницы. */
export default function RequestSection({
  title,
  text,
  children,
}: {
  title: string;
  text: ReactNode;
  children: ReactNode;
}) {
  return (
    <section
      id="request"
      aria-labelledby="request-heading"
      className="bg-primary text-white"
    >
      <div className="mx-auto grid max-w-7xl gap-x-16 gap-y-8 px-4 pb-16 pt-24 sm:px-6 sm:pb-24 lg:grid-cols-2 lg:items-center">
        <div>
          <h2
            id="request-heading"
            className="text-balance text-4xl font-bold leading-[1.02] tracking-[-0.035em] sm:text-6xl xl:text-7xl"
          >
            {title}
          </h2>
          <div className="mt-5 max-w-md text-pretty text-lg leading-snug">{text}</div>
        </div>
        <div className="rounded-3xl bg-white p-5 text-navy sm:p-8">{children}</div>
      </div>
    </section>
  );
}
