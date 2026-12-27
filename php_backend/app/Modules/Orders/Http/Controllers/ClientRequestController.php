<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Controllers;

use App\Modules\Orders\Http\Requests\StoreClientRequestRequest;
use App\Modules\Orders\Models\ClientRequest;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\RateLimiter;

/**
 * Приём заявки заказчика с сайта (public).
 *
 * Главный лимит — по телефону. Лимит по IP намеренно высокий: сайт шлёт
 * заявки со своего сервера, и разные заказчики могут прийти с одного адреса.
 */
class ClientRequestController
{
    private const DAILY_IP_LIMIT = 100;

    private const DAILY_PHONE_LIMIT = 5;

    private const WINDOW_SECONDS = 86400;

    public function store(StoreClientRequestRequest $request): JsonResponse
    {
        $data = $request->validated();

        $limits = [
            'client-request:ip:'.$request->ip() => self::DAILY_IP_LIMIT,
            'client-request:phone:'.$data['phone'] => self::DAILY_PHONE_LIMIT,
        ];

        foreach ($limits as $key => $limit) {
            if (RateLimiter::tooManyAttempts($key, $limit)) {
                return response()->json([
                    'message' => 'Слишком много заявок. Попробуйте завтра.',
                ], 429)->header('Retry-After', (string) RateLimiter::availableIn($key));
            }
        }

        foreach (array_keys($limits) as $key) {
            RateLimiter::hit($key, self::WINDOW_SECONDS);
        }

        // Повторный клик или обрыв ответа не должен создавать дубль в очереди.
        $existing = ClientRequest::query()
            ->where('phone', $data['phone'])
            ->where('city_slug', $data['city_slug'])
            ->where('category_slug', $data['category_slug'])
            ->where('description', $data['description'])
            ->where('created_at', '>=', now()->subDay())
            ->latest()
            ->first();

        $clientRequest = $existing ?? ClientRequest::query()->create([
            'phone' => $data['phone'],
            'city_slug' => $data['city_slug'],
            'category_slug' => $data['category_slug'],
            'description' => $data['description'],
            'status' => 'new',
        ]);

        return response()->json([
            'data' => ['id' => $clientRequest->id, 'status' => $clientRequest->status],
        ], 201);
    }
}
