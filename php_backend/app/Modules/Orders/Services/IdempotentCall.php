<?php

declare(strict_types=1);

namespace App\Modules\Orders\Services;

/**
 * Результат IdempotencyStore::once().
 *
 * @phpstan-type ResponseBody array<string, mixed>
 */
final class IdempotentCall
{
    /**
     * @param  array<string, mixed>  $body
     */
    public function __construct(
        public bool $replay,
        public int $status,
        public array $body,
    ) {}
}
