<?php

declare(strict_types=1);

namespace App\Modules\Chat\Http\Requests;

use App\Modules\Chat\Models\Chat;
use Illuminate\Foundation\Http\FormRequest;

class SendChatMessageRequest extends FormRequest
{
    public function authorize(): bool
    {
        /** @var Chat|null $chat */
        $chat = $this->route('chat');

        $userId = $this->user()?->id;

        // Чужой чат — как будто не существует: 404, а не 403 (B-L1).
        // Проверка до валидации тела, чтобы не-участник не получал 422
        // по существующему чату.
        abort_unless(
            $chat !== null && ($chat->client_id === $userId || $chat->specialist_id === $userId),
            404,
            'Чат не найден.',
        );

        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'body' => ['required', 'string', 'max:2000'],
        ];
    }
}
