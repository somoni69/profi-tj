<?php

declare(strict_types=1);

namespace App\Enums;

enum PurchaseKind: string
{
    /** Клиент открывает чат с одним мастером. */
    case Chat = 'chat';
    /** Мастер покупает пакет откликов. */
    case Responses = 'responses';
    /** Тариф компании: цену и срок назначает оператор. */
    case Company = 'company';
}
