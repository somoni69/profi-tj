<?php

declare(strict_types=1);

use App\Filament\Resources\CategoryResource;
use App\Filament\Resources\MasterLeadResource;
use App\Filament\Resources\OrderResource;
use App\Filament\Resources\PaymentInvoiceResource;
use App\Filament\Resources\ReportResource;
use App\Filament\Resources\UserResource;
use App\Filament\Resources\WalletTransactionResource;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use App\Modules\Specialist\Models\MasterLead;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Рендер страниц list/create/edit/view всех ресурсов админки (HTTP 200).
*/

beforeEach(function () {
    $this->actingAs(User::factory()->admin()->create());
});

it('renders the list page of every resource', function (string $resource) {
    $this->get($resource::getUrl('index'))->assertOk();
})->with([
    'categories' => CategoryResource::class,
    'users' => UserResource::class,
    'orders' => OrderResource::class,
    'wallet transactions' => WalletTransactionResource::class,
    'payment invoices' => PaymentInvoiceResource::class,
    'master leads' => MasterLeadResource::class,
    'reports' => ReportResource::class,
]);

it('renders category create and edit pages', function () {
    $category = Category::factory()->create();

    $this->get(CategoryResource::getUrl('create'))->assertOk();
    $this->get(CategoryResource::getUrl('edit', ['record' => $category]))->assertOk();
});

it('renders user view and edit pages', function () {
    $user = User::factory()->create(['city_id' => City::factory()->create()->id]);

    $this->get(UserResource::getUrl('view', ['record' => $user]))->assertOk();
    $this->get(UserResource::getUrl('edit', ['record' => $user]))->assertOk();
});

it('shows the master instagram and telegram on the user page', function () {
    $profile = CreatesMasters::make(['instagram_username' => 'usto.ali', 'telegram_username' => 'usto_ali_tj']);

    $this->get(UserResource::getUrl('view', ['record' => $profile->user]))
        ->assertOk()
        ->assertSee('usto.ali')
        ->assertSee('usto_ali_tj');
});

it('renders order view page', function () {
    $order = Order::factory()->create();

    $this->get(OrderResource::getUrl('view', ['record' => $order]))
        ->assertOk()
        ->assertSee($order->title);
});

it('renders wallet transaction view page', function () {
    $transaction = WalletTransaction::factory()->create();

    $this->get(WalletTransactionResource::getUrl('view', ['record' => $transaction]))
        ->assertOk()
        ->assertSee('Операция ledger');
});

it('renders payment invoice view page', function () {
    $invoice = PaymentInvoice::factory()->create();

    $this->get(PaymentInvoiceResource::getUrl('view', ['record' => $invoice]))
        ->assertOk()
        ->assertSee('smartpay');
});

it('renders master lead view page', function () {
    $lead = MasterLead::factory()->create();

    $this->get(MasterLeadResource::getUrl('view', ['record' => $lead]))
        ->assertOk()
        ->assertSee($lead->phone);
});

it('renders report view page', function () {
    $report = Report::factory()->create();

    $this->get(ReportResource::getUrl('view', ['record' => $report]))
        ->assertOk()
        ->assertSee('Жалоба');
});
