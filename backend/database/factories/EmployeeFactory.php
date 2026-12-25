<?php

namespace Database\Factories;

use App\Models\Employee;
use App\Models\Organisation;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Employee>
 */
class EmployeeFactory extends Factory
{
    protected $model = Employee::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'organisation_id' => Organisation::factory(),
            'name' => fake()->name(),
            'email' => fake()->unique()->safeEmail(),
            'designation' => fake()->jobTitle(),
            'department' => fake()->randomElement([
                'Engineering',
                'Product',
                'Design',
                'People',
                'Finance',
                'Sales',
                'Operations',
                'Customer Success',
            ]),
            'joining_date' => Carbon::today()->subDays(fake()->numberBetween(30, 3000))->toDateString(),
            'is_active' => true,
        ];
    }

    public function inactive(): static
    {
        return $this->state(fn () => [
            'is_active' => false,
        ]);
    }
}
