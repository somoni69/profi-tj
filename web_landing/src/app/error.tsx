"use client";

import Link from "next/link";
import { useEffect } from "react";
import { getTelegramUrl } from "@/lib/config";

export default function Error({
  error,
  retry,
}: {
  error: Error & { digest?: string };
  /** Заново запрашивает страницу у сервера. `reset` только перерисовал бы ту же ошибку. */
  retry: () => void;
}) {
  useEffect(() => {
    // Без лога сбой страницы в проде не оставляет следа: ни текста, ни digest.
    console.error(error);
  }, [error]);

  const telegramUrl = getTelegramUrl();

  return (
    <div className="mx-auto flex max-w-xl flex-col items-center gap-4 px-4 py-20 text-center">
      <h1 className="text-3xl font-semibold tracking-tight text-navy">Что-то пошло не так</h1>
      <p className="text-muted">
        Не удалось загрузить страницу. Проверьте интернет и попробуйте ещё раз.
        {telegramUrl && (
          <>
            {" "}
            Если ошибка повторяется, напишите нам в{" "}
            <a
              href={telegramUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="font-semibold text-primary underline"
            >
              Telegram
            </a>
            .
          </>
        )}
      </p>
      <button
        onClick={retry}
        className="rounded-xl bg-primary px-5 py-2.5 font-semibold text-white transition-colors hover:bg-primary-dark"
      >
        Попробовать снова
      </button>
      <Link href="/" className="font-semibold text-primary underline">
        На главную
      </Link>
    </div>
  );
}