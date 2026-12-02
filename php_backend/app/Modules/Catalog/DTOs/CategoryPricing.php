<?php

declare(strict_types=1);

namespace App\Modules\Catalog\DTOs;

final readonly class CategoryPricing
{
    public function __construct(
        public string $id,
        public ?string $parentId,
        public string $leadPriceTjs,
        public string $contactOpenPriceTjs,
        public string $nameRu,
        public string $nameTg,
    ) {}
}
