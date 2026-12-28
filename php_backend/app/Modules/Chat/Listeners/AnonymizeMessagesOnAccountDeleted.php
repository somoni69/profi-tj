<?php

declare(strict_types=1);

namespace App\Modules\Chat\Listeners;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Chat\Models\ChatMessage;
use App\Support\Media\StoredFiles;

/**
 * Обезличивание сообщений удалённого пользователя: текст заменяется
 * заглушкой (в теле мог быть номер телефона), вложения удаляются.
 * Структура треда сохраняется для второго участника.
 */
class AnonymizeMessagesOnAccountDeleted
{
    public function handle(AccountDeleted $event): void
    {
        $userId = $event->user->id;

        $keys = ChatMessage::query()
            ->where('sender_id', $userId)
            ->whereNotNull('attachment_s3_key')
            ->pluck('attachment_s3_key')
            ->all();

        StoredFiles::delete('public_media', $keys);

        ChatMessage::query()->where('sender_id', $userId)->update([
            'body' => '[сообщение удалено]',
            'attachment_s3_key' => null,
        ]);
    }
}
