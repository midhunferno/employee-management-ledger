<?php

namespace App\Http\Requests;

use Carbon\Carbon;
use Illuminate\Contracts\Validation\ValidationRule;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateEmployeeRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $normalized = [];

        foreach (['name', 'designation', 'department'] as $field) {
            if ($this->has($field) && is_string($this->input($field))) {
                $normalized[$field] = trim($this->input($field));
            }
        }

        if ($this->has('email') && is_string($this->input('email'))) {
            $normalized['email'] = strtolower(trim($this->input('email')));
        }

        if ($normalized !== []) {
            $this->merge($normalized);
        }
    }

    /**
     * @return array<string, ValidationRule|array<mixed>|string>
     */
    public function rules(): array
    {
        $presence = $this->isMethod('patch') ? ['sometimes', 'required'] : ['required'];
        $employee = $this->route('employee');

        return [
            'name' => [...$presence, 'string', 'max:120'],
            'email' => [
                ...$presence,
                'email:rfc',
                'max:255',
                'regex:/^[a-z0-9.!#$%&\'*+\/=?^_`{|}~-]+@[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)*\.[a-z]{2,}$/i',
                Rule::unique('employees', 'email')
                    ->where('organisation_id', $this->user()->organisation_id)
                    ->ignore($employee),
            ],
            'designation' => [...$presence, 'string', 'max:120'],
            'department' => [...$presence, 'string', 'max:120'],
            'joining_date' => [
                ...$presence,
                'date_format:Y-m-d',
                'before_or_equal:'.Carbon::today()->toDateString(),
            ],
            'is_active' => [...$presence, 'boolean'],
        ];
    }
}
