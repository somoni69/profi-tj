"use client";

import { useEffect } from "react";

export default function AdminError({
  error,
  reset,
}: {
  error: Error & { digest?: string };
  reset: () => void;
}) {
  useEffect(() => {
    console.error(error);
  }, [error]);

  return (
    <div className="mx-auto flex max-w-xl flex-col items-center gap-4 px-4 py-20 text-center">
      <h1 className="text-2xl font-bold text-navy">Что-то пошло не так</h1>
      <p className="text-muted">
        Не удалось загрузить раздел админки. Попробуйте ещё раз — если ошибка повторяется,
        проверьте доступность API.
      </p>
      <button
        onClick={reset}
        className="rounded-lg bg-primary px-5 py-2.5 font-semibold text-white transition-colors hover:bg-primary-dark"
      >
        Попробовать снова
      </button>
    </div>
  );
}
