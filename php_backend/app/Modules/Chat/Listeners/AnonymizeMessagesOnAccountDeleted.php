<?php

declare(strict_types=1);

namespace App\Modules\Chat\Listeners;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Chat\Models\ChatMessage;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Throwable;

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

        $this->deletePublicMedia($keys);

        ChatMessage::query()->where('sender_id', $userId)->update([
            'body' => '[сообщение удалено]',
            'attachment_s3_key' => null,
        ]);
    }

    /**
     * Сбой диска не должен оставлять номер в теле сообщения.
     *
     * @param  list<string>  $keys
     */
    private function deletePublicMedia(array $keys): void
    {
        if ($keys === []) {
            return;
        }

        try {
            Storage::disk('public_media')->delete($keys);
        } catch (Throwable $exception) {
            Log::warning('account deletion could not delete public_media files', [
                'listener' => self::class,
                'exception' => $exception::class,
            ]);
        }
    }
}
