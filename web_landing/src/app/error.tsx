"use client";

export default function Error({
  reset,
}: {
  error: Error & { digest?: string };
  reset: () => void;
}) {
  return (
    <div className="mx-auto flex max-w-xl flex-col items-center gap-4 px-4 py-20 text-center">
      <h1 className="text-2xl font-bold text-navy">Что-то пошло не так</h1>
      <p className="text-muted">
        Не удалось загрузить страницу. Попробуйте ещё раз — если ошибка повторяется,
        напишите нам в Telegram.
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