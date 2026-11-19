<?php

declare(strict_types=1);

namespace App\Filament\Resources\PaymentInvoiceResource\Pages;

use App\Filament\Resources\PaymentInvoiceResource;
use Filament\Resources\Pages\ViewRecord;

class ViewPaymentInvoice extends ViewRecord
{
    protected static string $resource = PaymentInvoiceResource::class;
}
