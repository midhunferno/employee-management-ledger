<?php

namespace App\Models;

use Carbon\Carbon;
use Carbon\CarbonInterface;
use Database\Factories\EmployeeFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Employee extends Model
{
    /** @use HasFactory<EmployeeFactory> */
    use HasFactory;

    /**
     * Only real database columns are mass-assignable.
     * Computed fields (tenure_years, tenure_months, is_highlighted) are never accepted from clients.
     *
     * @var list<string>
     */
    protected $fillable = [
        'name',
        'email',
        'designation',
        'department',
        'joining_date',
        'is_active',
    ];

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'joining_date' => 'date',
            'is_active' => 'boolean',
        ];
    }

    /**
     * @return BelongsTo<Organisation, $this>
     */
    public function organisation(): BelongsTo
    {
        return $this->belongsTo(Organisation::class);
    }

    /**
     * Calculate completed calendar years and months between joining_date and referenceDate.
     * Uses PHP's calendar diff rather than dividing days by 365.
     *
     * @return array{years: int, months: int}
     */
    public function tenureParts(?CarbonInterface $referenceDate = null): array
    {
        $today = ($referenceDate ? Carbon::instance($referenceDate) : Carbon::today())->copy()->startOfDay();
        $joiningDate = $this->joining_date->copy()->startOfDay();

        if ($joiningDate->gt($today)) {
            return ['years' => 0, 'months' => 0];
        }

        $diff = $joiningDate->diff($today);

        return [
            'years' => $diff->y,
            'months' => $diff->m,
        ];
    }

    /**
     * Highlight rule: active AND joining_date is strictly earlier than (today - 5 years).
     */
    public function isHighlighted(?CarbonInterface $referenceDate = null): bool
    {
        if (! $this->is_active) {
            return false;
        }

        $today = ($referenceDate ? Carbon::instance($referenceDate) : Carbon::today())->copy()->startOfDay();
        $joiningDate = $this->joining_date->copy()->startOfDay();

        return $joiningDate->lt($today->copy()->subYears(5));
    }
}
