<?php

namespace Tests\Feature;

use App\Models\Employee;
use App\Models\Organisation;
use App\Models\User;
use Carbon\Carbon;
use Database\Seeders\EmployeeSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class EmployeeApiTest extends TestCase
{
    use RefreshDatabase;

    private Organisation $organisation;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();

        // Freeze "today" at 2026-12-25 so every tenure/highlight assertion is deterministic.
        Carbon::setTestNow(Carbon::create(2026, 12, 25, 10, 30, 0, 'UTC'));

        $this->organisation = Organisation::factory()->create([
            'name' => 'Demo Organisation',
            'code' => 'demo-org',
        ]);
        $this->user = User::factory()->create([
            'organisation_id' => $this->organisation->id,
        ]);
        Sanctum::actingAs($this->user);
    }

    /**
     * @param  array<string, mixed>  $attributes
     */
    private function createEmployee(array $attributes = []): Employee
    {
        return Employee::factory()->create([
            'organisation_id' => $this->organisation->id,
            ...$attributes,
        ]);
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();

        parent::tearDown();
    }

    public function test_index_returns_expected_json_structure_types_and_order(): void
    {
        $older = $this->createEmployee([
            'name' => 'Zoe Older',
            'joining_date' => '2019-06-15',
            'is_active' => true,
        ]);
        $tieB = $this->createEmployee([
            'name' => 'Beta Tie',
            'joining_date' => '2024-01-10',
            'is_active' => true,
        ]);
        $tieA = $this->createEmployee([
            'name' => 'Alpha Tie',
            'joining_date' => '2024-01-10',
            'is_active' => false,
        ]);

        $response = $this->getJson('/api/employees');

        $response->assertOk()
            ->assertJsonCount(3, 'data')
            ->assertJsonStructure([
                'data' => [
                    '*' => [
                        'id',
                        'name',
                        'email',
                        'designation',
                        'department',
                        'joining_date',
                        'is_active',
                        'tenure_years',
                        'tenure_months',
                        'is_highlighted',
                        'created_at',
                        'updated_at',
                    ],
                ],
            ]);

        $items = $response->json('data');

        $this->assertSame([$older->id, $tieA->id, $tieB->id], array_column($items, 'id'));
        $this->assertSame('2019-06-15', $items[0]['joining_date']);
        $this->assertSame(true, $items[0]['is_active']);
        $this->assertSame(true, $items[0]['is_highlighted']);
        $this->assertSame(false, $items[1]['is_active']);
        $this->assertSame(false, $items[1]['is_highlighted']);
        $response->assertJsonPath('meta.five_year_cutoff', '2021-12-25');
    }

    public function test_index_returns_empty_data_array_when_no_employees_exist(): void
    {
        $this->getJson('/api/employees')
            ->assertOk()
            ->assertExactJson([
                'data' => [],
                'meta' => [
                    'five_year_cutoff' => '2021-12-25',
                ],
            ]);
    }

    #[DataProvider('highlightEdgeCasesProvider')]
    public function test_highlight_and_tenure_edge_cases(
        string $joiningDate,
        bool $isActive,
        int $expectedYears,
        int $expectedMonths,
        bool $expectedHighlighted,
    ): void {
        $this->createEmployee([
            'joining_date' => $joiningDate,
            'is_active' => $isActive,
        ]);

        $response = $this->getJson('/api/employees');

        $response->assertOk()->assertJsonCount(1, 'data');

        $item = $response->json('data.0');

        $this->assertSame($expectedYears, $item['tenure_years']);
        $this->assertSame($expectedMonths, $item['tenure_months']);
        $this->assertSame($expectedHighlighted, $item['is_highlighted']);
    }

    /**
     * All dates evaluated against frozen today = 2026-12-25.
     * Note: 2021-12-25 to 2026-12-25 spans 1826 days due to leap year 2024;
     * dividing days by 365 would falsely treat it as > 5 years.
     *
     * @return array<string, array{string, bool, int, int, bool}>
     */
    public static function highlightEdgeCasesProvider(): array
    {
        return [
            'active 8 years' => ['2018-12-25', true, 8, 0, true],
            'active 5 years + 1 day' => ['2021-12-24', true, 5, 0, true],
            'active exactly 5 years' => ['2021-12-25', true, 5, 0, false],
            'active 5 years - 1 day' => ['2021-12-26', true, 4, 11, false],
            'inactive 9 years' => ['2017-12-25', false, 9, 0, false],
            'active joined last month' => ['2026-11-25', true, 0, 1, false],
            'calendar tenure across leap years (6y 3m)' => ['2020-09-25', true, 6, 3, true],
            'future joining date clamped defensively' => ['2027-02-01', true, 0, 0, false],
        ];
    }

    public function test_leap_day_joining_date_and_leap_day_today_boundaries(): void
    {
        $leapHire = $this->createEmployee([
            'joining_date' => '2020-02-29',
            'is_active' => true,
        ]);

        // Non-leap year boundary before March 1
        Carbon::setTestNow(Carbon::create(2025, 2, 28, 0, 0, 0, 'UTC'));
        $before = $this->getJson("/api/employees/{$leapHire->id}")->assertOk()->json('data');
        $this->assertSame(4, $before['tenure_years']);
        $this->assertSame(11, $before['tenure_months']);
        $this->assertSame(false, $before['is_highlighted']);

        // Non-leap year boundary on March 1
        Carbon::setTestNow(Carbon::create(2025, 3, 1, 0, 0, 0, 'UTC'));
        $after = $this->getJson("/api/employees/{$leapHire->id}")->assertOk()->json('data');
        $this->assertSame(5, $after['tenure_years']);
        $this->assertSame(0, $after['tenure_months']);
        $this->assertSame(true, $after['is_highlighted']);

        // Leap day "today": 2028-02-29 - 5 years resolves to 2023-03-01
        $feb28Hire = $this->createEmployee([
            'joining_date' => '2023-02-28',
            'is_active' => true,
        ]);
        Carbon::setTestNow(Carbon::create(2028, 2, 29, 0, 0, 0, 'UTC'));
        $leapToday = $this->getJson("/api/employees/{$feb28Hire->id}")->assertOk()->json('data');
        $this->assertSame(5, $leapToday['tenure_years']);
        $this->assertSame(0, $leapToday['tenure_months']);
        $this->assertSame(true, $leapToday['is_highlighted']);
    }

    public function test_show_returns_single_employee_or_404(): void
    {
        $employee = $this->createEmployee([
            'joining_date' => '2018-12-25',
            'is_active' => true,
        ]);

        $this->getJson("/api/employees/{$employee->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $employee->id)
            ->assertJsonPath('data.tenure_years', 8)
            ->assertJsonPath('data.is_highlighted', true);

        $this->getJson('/api/employees/9999')->assertNotFound();
    }

    public function test_store_creates_employee_normalizes_input_and_ignores_spoofed_computed_fields(): void
    {
        $response = $this->postJson('/api/employees', [
            'name' => '  Maya Lin  ',
            'email' => '  MAYA.LIN@TENURELEDGER.EXAMPLE  ',
            'designation' => '  Staff Engineer  ',
            'department' => '  Engineering  ',
            'joining_date' => '2020-06-25',
            'is_active' => true,
            // Spoofed values that must be ignored by the backend:
            'id' => 999,
            'tenure_years' => 0,
            'tenure_months' => 0,
            'is_highlighted' => false,
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.name', 'Maya Lin')
            ->assertJsonPath('data.email', 'maya.lin@tenureledger.example')
            ->assertJsonPath('data.designation', 'Staff Engineer')
            ->assertJsonPath('data.department', 'Engineering')
            ->assertJsonPath('data.joining_date', '2020-06-25')
            ->assertJsonPath('data.is_active', true)
            ->assertJsonPath('data.tenure_years', 6)
            ->assertJsonPath('data.tenure_months', 6)
            ->assertJsonPath('data.is_highlighted', true);

        $this->assertNotSame(999, $response->json('data.id'));
        $this->assertDatabaseHas('employees', [
            'email' => 'maya.lin@tenureledger.example',
            'name' => 'Maya Lin',
        ]);
    }

    public function test_store_rejects_invalid_duplicate_and_future_dated_payloads(): void
    {
        $this->createEmployee(['email' => 'existing@tenureledger.example']);

        // Missing / whitespace-only fields
        $this->postJson('/api/employees', [
            'name' => '   ',
            'email' => 'not-an-email',
            'designation' => '',
            'department' => '',
            'joining_date' => '2026-02-30',
            'is_active' => 'yes',
        ])->assertUnprocessable()
            ->assertJsonValidationErrors([
                'name',
                'email',
                'designation',
                'department',
                'joining_date',
                'is_active',
            ]);

        // Case-insensitive duplicate email + future date (tomorrow vs frozen 2026-12-25)
        $this->postJson('/api/employees', [
            'name' => 'Duplicate Person',
            'email' => 'EXISTING@TENURELEDGER.EXAMPLE',
            'designation' => 'Analyst',
            'department' => 'Finance',
            'joining_date' => '2026-12-26',
            'is_active' => true,
        ])->assertUnprocessable()
            ->assertJsonValidationErrors(['email', 'joining_date']);
    }

    public function test_put_update_recomputes_highlight_and_allows_keeping_own_email(): void
    {
        $employee = $this->createEmployee([
            'name' => 'Jordan Lee',
            'email' => 'jordan@tenureledger.example',
            'joining_date' => '2021-12-25', // exactly 5y -> not highlighted
            'is_active' => true,
        ]);

        // Moving joining_date back by 1 day flips is_highlighted -> true
        $this->putJson("/api/employees/{$employee->id}", [
            'name' => 'Jordan Lee',
            'email' => 'JORDAN@tenureledger.example',
            'designation' => 'Lead Designer',
            'department' => 'Design',
            'joining_date' => '2021-12-24',
            'is_active' => true,
        ])->assertOk()
            ->assertJsonPath('data.email', 'jordan@tenureledger.example')
            ->assertJsonPath('data.designation', 'Lead Designer')
            ->assertJsonPath('data.tenure_years', 5)
            ->assertJsonPath('data.tenure_months', 0)
            ->assertJsonPath('data.is_highlighted', true);

        // Toggling inactive flips is_highlighted -> false
        $this->putJson("/api/employees/{$employee->id}", [
            'name' => 'Jordan Lee',
            'email' => 'jordan@tenureledger.example',
            'designation' => 'Lead Designer',
            'department' => 'Design',
            'joining_date' => '2021-12-24',
            'is_active' => false,
        ])->assertOk()
            ->assertJsonPath('data.is_active', false)
            ->assertJsonPath('data.is_highlighted', false);
    }

    public function test_patch_supports_partial_update_and_validates_conflicts_and_missing_records(): void
    {
        $this->createEmployee(['email' => 'other@tenureledger.example']);
        $employee = $this->createEmployee([
            'email' => 'alice@tenureledger.example',
            'joining_date' => '2018-01-01',
            'is_active' => true,
        ]);

        $this->patchJson("/api/employees/{$employee->id}", [
            'is_active' => false,
        ])->assertOk()
            ->assertJsonPath('data.email', 'alice@tenureledger.example')
            ->assertJsonPath('data.is_active', false)
            ->assertJsonPath('data.is_highlighted', false);

        // Email belonging to someone else -> 422
        $this->patchJson("/api/employees/{$employee->id}", [
            'email' => 'other@tenureledger.example',
        ])->assertUnprocessable()
            ->assertJsonValidationErrors(['email']);

        // Future joining date or null required value -> 422
        $this->patchJson("/api/employees/{$employee->id}", [
            'joining_date' => '2027-01-01',
            'is_active' => null,
        ])->assertUnprocessable()
            ->assertJsonValidationErrors(['joining_date', 'is_active']);

        $this->patchJson('/api/employees/9999', [
            'name' => 'Ghost',
        ])->assertNotFound();
    }

    public function test_destroy_deletes_employee_and_returns_404_when_missing(): void
    {
        $employee = $this->createEmployee();

        $this->deleteJson("/api/employees/{$employee->id}")
            ->assertNoContent();

        $this->assertDatabaseMissing('employees', ['id' => $employee->id]);

        $this->deleteJson("/api/employees/{$employee->id}")
            ->assertNotFound();
    }

    public function test_cors_allows_local_flutter_web_origins_for_crud_methods_and_blocks_external_origins(): void
    {
        $allowedOrigin = 'http://localhost:54321';

        $preflight = $this->call('OPTIONS', '/api/employees', [], [], [], [
            'HTTP_ORIGIN' => $allowedOrigin,
            'HTTP_ACCESS_CONTROL_REQUEST_METHOD' => 'POST',
        ]);

        $preflight->assertNoContent();
        $this->assertSame($allowedOrigin, $preflight->headers->get('Access-Control-Allow-Origin'));

        $allowedMethods = strtoupper((string) $preflight->headers->get('Access-Control-Allow-Methods'));
        foreach (['GET', 'POST', 'PUT', 'PATCH', 'DELETE'] as $method) {
            $this->assertStringContainsString($method, $allowedMethods);
        }

        $blockedPreflight = $this->call('OPTIONS', '/api/employees', [], [], [], [
            'HTTP_ORIGIN' => 'https://untrusted.example',
            'HTTP_ACCESS_CONTROL_REQUEST_METHOD' => 'GET',
        ]);

        $this->assertNull($blockedPreflight->headers->get('Access-Control-Allow-Origin'));
    }

    public function test_employee_seeder_is_idempotent_and_includes_all_required_edge_cases(): void
    {
        $this->seed(EmployeeSeeder::class);
        $this->seed(EmployeeSeeder::class);

        $this->assertDatabaseCount('employees', 45);

        $items = collect($this->getJson('/api/employees')->assertOk()->json('data'))
            ->keyBy('name');

        $this->assertSame(33, $items->where('is_active', true)->count());
        $this->assertSame(14, $items->where('is_highlighted', true)->count());

        // Meera Kulkarni: active 8 years
        $this->assertSame(8, $items['Meera Kulkarni']['tenure_years']);
        $this->assertSame(true, $items['Meera Kulkarni']['is_highlighted']);

        // Priya Nair: active 5 years + 1 day
        $this->assertSame(5, $items['Priya Nair']['tenure_years']);
        $this->assertSame(0, $items['Priya Nair']['tenure_months']);
        $this->assertSame(true, $items['Priya Nair']['is_highlighted']);

        // Daniel Cho: active exactly 5 years
        $this->assertSame(5, $items['Daniel Cho']['tenure_years']);
        $this->assertSame(0, $items['Daniel Cho']['tenure_months']);
        $this->assertSame(false, $items['Daniel Cho']['is_highlighted']);

        // Sara Al-Mansoor: active 5 years - 1 day
        $this->assertSame(4, $items['Sara Al-Mansoor']['tenure_years']);
        $this->assertSame(11, $items['Sara Al-Mansoor']['tenure_months']);
        $this->assertSame(false, $items['Sara Al-Mansoor']['is_highlighted']);

        // David Okafor: inactive 9 years
        $this->assertSame(9, $items['David Okafor']['tenure_years']);
        $this->assertSame(false, $items['David Okafor']['is_active']);
        $this->assertSame(false, $items['David Okafor']['is_highlighted']);

        // Lina Morales: joined last month
        $this->assertSame(0, $items['Lina Morales']['tenure_years']);
        $this->assertSame(1, $items['Lina Morales']['tenure_months']);
        $this->assertSame(false, $items['Lina Morales']['is_highlighted']);
    }

    #[DataProvider('weakEmailProvider')]
    public function test_store_and_update_reject_weak_or_malformed_emails(string $invalidEmail): void
    {
        $employee = $this->createEmployee(['email' => 'valid@tenureledger.example']);

        $this->postJson('/api/employees', [
            'name' => 'Midhun',
            'email' => $invalidEmail,
            'designation' => 'Testing',
            'department' => 'Testing',
            'joining_date' => '2026-12-25',
            'is_active' => true,
        ])->assertUnprocessable()
            ->assertJsonValidationErrors(['email']);

        $this->putJson("/api/employees/{$employee->id}", [
            'name' => 'Midhun',
            'email' => $invalidEmail,
            'designation' => 'Testing',
            'department' => 'Testing',
            'joining_date' => '2026-12-25',
            'is_active' => true,
        ])->assertUnprocessable()
            ->assertJsonValidationErrors(['email']);
    }

    /**
     * @return array<string, array{string}>
     */
    public static function weakEmailProvider(): array
    {
        return [
            'single-char TLD' => ['a@b.c'],
            'no TLD' => ['user@localhost'],
            'consecutive dots in local part' => ['test..1@gmail.com'],
            'leading dot in local part' => ['.test@gmail.com'],
            'trailing dot in local part' => ['test.@gmail.com'],
            'trailing hyphen in domain label' => ['test@gmail-.com'],
            'empty domain label' => ['test@gmail..com'],
            'numeric TLD' => ['test@gmail.123'],
        ];
    }
}
