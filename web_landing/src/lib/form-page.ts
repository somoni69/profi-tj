import type { LeadSubmitResult } from "./types";

const escapeHtml = (text: string) =>
  text.replace(/[&<>"']/g, (char) => `&#${char.charCodeAt(0)};`);

/**
 * Ответ на форму, отправленную до загрузки скриптов: браузер ждёт страницу, а не JSON.
 * Без React и внешних файлов, чтобы открыться на той же плохой связи.
 */
export function formResultPage(
  { status, message }: LeadSubmitResult,
  telegramUrl: string | null,
): string {
  const [title, text] =
    status === "submitted"
      ? ["Заявка отправлена", "Позвоним вам на указанный номер."]
      : status === "not_launched"
        ? ["Сервис ещё не запущен", "Заявка не сохранена."]
        : [
            "Заявка не отправлена",
            `${(message ?? "Сервис временно недоступен").replace(/\.$/, "")}. Вернитесь назад и отправьте форму ещё раз.`,
          ];
  const telegram =
    telegramUrl && status !== "submitted"
      ? `<p><a href="${escapeHtml(telegramUrl)}">Написать в Telegram</a></p>`
      : "";

  return `<!DOCTYPE html>
<html lang="ru">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
<title>${title} | Profi TJ</title>
<style>
body{max-width:32rem;margin:0 auto;padding:4rem 1rem;color:#17191d;font:1.125rem/1.5 system-ui,sans-serif}
h1{font-size:2rem;line-height:1.1}
a{color:#c8161d;font-weight:600}
</style>
</head>
<body>
<h1>${title}</h1>
<p>${escapeHtml(text)}</p>
${telegram}
<p><a href="/">На главную Profi TJ</a></p>
</body>
</html>`;
}
