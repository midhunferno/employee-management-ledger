<?php

namespace Tests\Feature;

use App\Models\Employee;
use App\Models\Organisation;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class AuthApiTest extends TestCase
{
    use RefreshDatabase;

    private function createOrgWithAdmin(string $code, string $email, string $password = 'secret123'): array
    {
        $org = Organisation::factory()->create([
            'name' => strtoupper($code).' Corp',
            'code' => $code,
        ]);

        $user = User::factory()->create([
            'organisation_id' => $org->id,
            'email' => $email,
            'password' => Hash::make($password),
        ]);

        return [$org, $user];
    }

    public function test_login_succeeds_with_valid_organisation_code_email_and_password(): void
    {
        [$org, $user] = $this->createOrgWithAdmin('acme-inc', 'admin@acme.example');

        $response = $this->postJson('/api/login', [
            'organisation_code' => '  ACME-INC  ',
            'email' => '  ADMIN@ACME.EXAMPLE  ',
            'password' => 'secret123',
        ]);

        $response->assertOk()
            ->assertJsonStructure([
                'token',
                'user' => ['id', 'name', 'email'],
                'organisation' => ['id', 'name', 'code'],
            ])
            ->assertJsonPath('user.id', $user->id)
            ->assertJsonPath('organisation.id', $org->id)
            ->assertJsonPath('organisation.code', 'acme-inc');

        $this->assertNotEmpty($response->json('token'));
    }

    public function test_wrong_password_email_org_code_or_cross_org_user_return_detailed_validation_errors(): void
    {
        $this->createOrgWithAdmin('org-one', 'one@org.example', 'correct-pass');
        $this->createOrgWithAdmin('org-two', 'two@org.example', 'other-pass');

        $cases = [
            'wrong organisation code' => [
                ['missing-org', 'one@org.example', 'correct-pass'],
                'organisation_code',
                'No organisation found with this code.',
            ],
            'wrong email' => [
                ['org-one', 'missing@org.example', 'correct-pass'],
                'email',
                'No account found with this email for this organisation.',
            ],
            'user from another organisation' => [
                ['org-two', 'one@org.example', 'correct-pass'],
                'email',
                'No account found with this email for this organisation.',
            ],
            'wrong password' => [
                ['org-one', 'one@org.example', 'wrong-pass'],
                'password',
                'Incorrect password. Please try again.',
            ],
        ];

        foreach ($cases as [$input, $field, $expectedMessage]) {
            [$orgCode, $email, $password] = $input;

            $this->postJson('/api/login', [
                'organisation_code' => $orgCode,
                'email' => $email,
                'password' => $password,
            ])->assertUnauthorized()
                ->assertJsonPath('message', $expectedMessage)
                ->assertJsonPath("errors.{$field}.0", $expectedMessage);
        }
    }

    public function test_login_is_rate_limited_after_repeated_attempts(): void
    {
        $this->createOrgWithAdmin('rate-org', 'rate@org.example', 'correct-pass');

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/login', [
                'organisation_code' => 'rate-org',
                'email' => 'rate@org.example',
                'password' => 'wrong-pass',
            ])->assertUnauthorized();
        }

        $this->postJson('/api/login', [
            'organisation_code' => 'rate-org',
            'email' => 'rate@org.example',
            'password' => 'wrong-pass',
        ])->assertTooManyRequests();
    }

    public function test_all_protected_endpoints_reject_requests_without_a_token(): void
    {
        $employee = Employee::factory()->create();

        $this->getJson('/api/employees')->assertUnauthorized();
        $this->getJson("/api/employees/{$employee->id}")->assertUnauthorized();
        $this->postJson('/api/employees', [])->assertUnauthorized();
        $this->putJson("/api/employees/{$employee->id}", [])->assertUnauthorized();
        $this->patchJson("/api/employees/{$employee->id}", [])->assertUnauthorized();
        $this->deleteJson("/api/employees/{$employee->id}")->assertUnauthorized();
        $this->postJson('/api/logout')->assertUnauthorized();
    }

    public function test_logout_revokes_the_current_access_token(): void
    {
        $this->createOrgWithAdmin('logout-org', 'admin@logout.example');

        $token = $this->postJson('/api/login', [
            'organisation_code' => 'logout-org',
            'email' => 'admin@logout.example',
            'password' => 'secret123',
        ])->assertOk()->json('token');

        $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson('/api/employees')
            ->assertOk();

        $this->withHeader('Authorization', "Bearer {$token}")
            ->postJson('/api/logout')
            ->assertNoContent();

        $this->app['auth']->forgetGuards();

        $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson('/api/employees')
            ->assertUnauthorized();
    }

    public function test_organisation_cannot_list_view_edit_or_delete_another_organisations_employee(): void
    {
        [$orgA] = $this->createOrgWithAdmin('org-a', 'admin@orga.example');
        [$orgB] = $this->createOrgWithAdmin('org-b', 'admin@orgb.example');

        $empA = Employee::factory()->create([
            'organisation_id' => $orgA->id,
            'email' => 'shared@example.com',
        ]);
        $empB = Employee::factory()->create([
            'organisation_id' => $orgB->id,
            'email' => 'shared@example.com', // Allowed across separate organisations
        ]);

        $tokenA = $this->postJson('/api/login', [
            'organisation_code' => 'org-a',
            'email' => 'admin@orga.example',
            'password' => 'secret123',
        ])->assertOk()->json('token');

        $headers = ['Authorization' => "Bearer {$tokenA}"];

        // Listing only returns org A's employee
        $this->withHeaders($headers)
            ->getJson('/api/employees')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $empA->id);

        // Viewing, editing, patching, deleting org B's employee all return 404
        $this->withHeaders($headers)
            ->getJson("/api/employees/{$empB->id}")
            ->assertNotFound();

        $this->withHeaders($headers)
            ->putJson("/api/employees/{$empB->id}", [
                'name' => 'Hacked Name',
                'email' => 'hacked@example.com',
                'designation' => 'Engineer',
                'department' => 'Engineering',
                'joining_date' => '2022-01-01',
                'is_active' => true,
            ])->assertNotFound();

        $this->withHeaders($headers)
            ->patchJson("/api/employees/{$empB->id}", ['name' => 'Hacked'])
            ->assertNotFound();

        $this->withHeaders($headers)
            ->deleteJson("/api/employees/{$empB->id}")
            ->assertNotFound();

        $this->assertDatabaseHas('employees', [
            'id' => $empB->id,
            'organisation_id' => $orgB->id,
            'email' => 'shared@example.com',
        ]);

        // Spoofing organisation_id on POST is ignored — record belongs to org A
        $created = $this->withHeaders($headers)
            ->postJson('/api/employees', [
                'organisation_id' => $orgB->id,
                'name' => 'New Hire',
                'email' => 'newhire@example.com',
                'designation' => 'Analyst',
                'department' => 'Finance',
                'joining_date' => '2025-01-01',
                'is_active' => true,
            ])->assertCreated();

        $this->assertDatabaseHas('employees', [
            'id' => $created->json('data.id'),
            'organisation_id' => $orgA->id,
        ]);

        // Duplicate email within org A still returns 422
        $this->withHeaders($headers)
            ->postJson('/api/employees', [
                'name' => 'Dup Hire',
                'email' => 'shared@example.com',
                'designation' => 'Analyst',
                'department' => 'Finance',
                'joining_date' => '2025-01-01',
                'is_active' => true,
            ])->assertUnprocessable()
            ->assertJsonValidationErrors(['email']);
    }

    public function test_database_seeder_creates_demo_organisation_admin_and_assigns_all_sample_employees(): void
    {
        $this->seed(DatabaseSeeder::class);
        $this->seed(DatabaseSeeder::class);

        $this->assertDatabaseCount('organisations', 1);
        $this->assertDatabaseCount('users', 1);
        $this->assertDatabaseCount('employees', 45);

        $token = $this->postJson('/api/login', [
            'organisation_code' => 'demo-org',
            'email' => 'admin@demo.example',
            'password' => 'password',
        ])->assertOk()->json('token');

        $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson('/api/employees')
            ->assertOk()
            ->assertJsonCount(45, 'data');
    }
}
