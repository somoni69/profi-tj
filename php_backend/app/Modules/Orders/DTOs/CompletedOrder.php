<?php

declare(strict_types=1);

namespace App\Modules\Orders\DTOs;

final readonly class CompletedOrder
{
    public function __construct(
        public string $id,
        public string $clientId,
        public string $status,
        public ?string $chosenSpecialistId,
    ) {}
}
