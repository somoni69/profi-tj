<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Http\Requests;

use App\Enums\ReportReason;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class StoreReportRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'reportable_type' => ['required', 'string', Rule::in(['user', 'order', 'review'])],
            'reportable_id' => ['required', 'uuid'],
            'reason' => ['required', Rule::enum(ReportReason::class)],
            'comment' => ['nullable', 'string', 'max:2000'],
        ];
    }

    /**
     * Morph-цель должна существовать; жаловаться на себя/свой контент нельзя.
     */
    public function after(): array
    {
        return [
            function (Validator $validator): void {
                if ($validator->errors()->isNotEmpty()) {
                    return;
                }

                $type = (string) $this->input('reportable_type');
                $id = (string) $this->input('reportable_id');

                /** @var class-string<Model>|null $model */
                $model = Relation::getMorphedModel($type);

                if ($model === null) {
                    $validator->errors()->add('reportable_type', 'Неизвестный тип объекта жалобы.');

                    return;
                }

                $query = $model::query();

                if (in_array(SoftDeletes::class, class_uses_recursive($model), true)) {
                    $query->withTrashed();
                }

                $target = $query->find($id);

                if ($target === null) {
                    $validator->errors()->add('reportable_id', 'Объект жалобы не найден.');

                    return;
                }

                $ownerId = match ($type) {
                    'user' => $target->id,
                    'order' => $target->client_id,
                    'review' => $target->client_id,
                };

                if ($ownerId === $this->user()?->id) {
                    $validator->errors()->add('reportable_id', 'Нельзя пожаловаться на себя или свой контент.');
                }
            },
        ];
    }
}
