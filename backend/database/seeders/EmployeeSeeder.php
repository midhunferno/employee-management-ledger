<?php

namespace Database\Seeders;

use App\Models\Organisation;
use Carbon\Carbon;
use Illuminate\Database\Seeder;

class EmployeeSeeder extends Seeder
{
    /**
     * Seed 15 realistic employees with dates relative to today so demos stay accurate.
     */
    public function run(): void
    {
        $today = Carbon::today();
        $organisation = Organisation::firstOrCreate(
            ['code' => 'demo-org'],
            ['name' => 'Demo Organisation'],
        );

        $employees = [
            [
                'name' => 'Ananya Deshmukh',
                'email' => 'ananya.deshmukh@tenureledger.example',
                'designation' => 'VP of Engineering',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subYears(11)->subMonthsNoOverflow(4)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'David Okafor',
                'email' => 'david.okafor@tenureledger.example',
                'designation' => 'Principal Architect',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subYears(9)->toDateString(),
                'is_active' => false, // Edge case: inactive 9 years
            ],
            [
                'name' => 'Meera Kulkarni',
                'email' => 'meera.kulkarni@tenureledger.example',
                'designation' => 'Director of Finance',
                'department' => 'Finance',
                'joining_date' => $today->copy()->subYears(8)->toDateString(),
                'is_active' => true, // Edge case: active 8 years
            ],
            [
                'name' => 'Rohan Patel',
                'email' => 'rohan.patel@tenureledger.example',
                'designation' => 'Senior Operations Manager',
                'department' => 'Operations',
                'joining_date' => $today->copy()->subYears(6)->subMonthsNoOverflow(5)->toDateString(),
                'is_active' => false,
            ],
            [
                'name' => 'Tomasz Kowalski',
                'email' => 'tomasz.kowalski@tenureledger.example',
                'designation' => 'Staff Backend Engineer',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subYears(6)->subMonthsNoOverflow(3)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Priya Nair',
                'email' => 'priya.nair@tenureledger.example',
                'designation' => 'Product Design Lead',
                'department' => 'Design',
                'joining_date' => $today->copy()->subYears(5)->subDay()->toDateString(),
                'is_active' => true, // Edge case: active 5 years + 1 day
            ],
            [
                'name' => 'Daniel Cho',
                'email' => 'daniel.cho@tenureledger.example',
                'designation' => 'Senior Product Manager',
                'department' => 'Product',
                'joining_date' => $today->copy()->subYears(5)->toDateString(),
                'is_active' => true, // Edge case: active exactly 5 years
            ],
            [
                'name' => 'Sara Al-Mansoor',
                'email' => 'sara.al-mansoor@tenureledger.example',
                'designation' => 'Customer Success Lead',
                'department' => 'Customer Success',
                'joining_date' => $today->copy()->subYears(5)->addDay()->toDateString(),
                'is_active' => true, // Edge case: active 5 years - 1 day
            ],
            [
                'name' => 'Claire Bennett',
                'email' => 'claire.bennett@tenureledger.example',
                'designation' => 'People Partner',
                'department' => 'People',
                'joining_date' => $today->copy()->subYears(3)->subMonthsNoOverflow(8)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Arjun Menon',
                'email' => 'arjun.menon@tenureledger.example',
                'designation' => 'Senior Mobile Engineer',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subYears(2)->subMonthsNoOverflow(10)->toDateString(),
                'is_active' => false,
            ],
            [
                'name' => 'Sofia Alvarez',
                'email' => 'sofia.alvarez@tenureledger.example',
                'designation' => 'Account Executive',
                'department' => 'Sales',
                'joining_date' => $today->copy()->subYears(2)->subMonthsNoOverflow(2)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Kenji Takahashi',
                'email' => 'kenji.takahashi@tenureledger.example',
                'designation' => 'QA Automation Engineer',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subYears(1)->subMonthsNoOverflow(5)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Hannah Brooks',
                'email' => 'hannah.brooks@tenureledger.example',
                'designation' => 'Financial Analyst',
                'department' => 'Finance',
                'joining_date' => $today->copy()->subMonthsNoOverflow(11)->toDateString(),
                'is_active' => false,
            ],
            [
                'name' => 'Nikhil Verma',
                'email' => 'nikhil.verma@tenureledger.example',
                'designation' => 'UX Researcher',
                'department' => 'Design',
                'joining_date' => $today->copy()->subMonthsNoOverflow(7)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Lina Morales',
                'email' => 'lina.morales@tenureledger.example',
                'designation' => 'Junior Frontend Engineer',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subMonthNoOverflow()->toDateString(),
                'is_active' => true, // Edge case: joined last month
            ],
        ];

        foreach ($employees as $employee) {
            $organisation->employees()->updateOrCreate(
                ['email' => $employee['email']],
                $employee,
            );
        }
    }
}
