<?php

namespace App\Http\Resources;

use App\Models\Employee;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Employee
 */
class EmployeeResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        // Capture today once so tenure and highlight always evaluate against the same date.
        $today = Carbon::today();
        $tenure = $this->tenureParts($today);

        return [
            'id' => $this->id,
            'name' => $this->name,
            'email' => $this->email,
            'designation' => $this->designation,
            'department' => $this->department,
            'joining_date' => $this->joining_date->format('Y-m-d'),
            'is_active' => (bool) $this->is_active,
            'tenure_years' => $tenure['years'],
            'tenure_months' => $tenure['months'],
            'is_highlighted' => $this->isHighlighted($today),
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
