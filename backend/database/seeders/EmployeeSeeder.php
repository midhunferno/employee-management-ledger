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
            // 30 additional realistic employees across departments (relative dates)
            [
                'name' => 'Rajesh Iyer',
                'email' => 'rajesh.iyer@tenureledger.example',
                'designation' => 'Chief Technology Officer',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subYears(12)->subMonthsNoOverflow(8)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Elena Rostova',
                'email' => 'elena.rostova@tenureledger.example',
                'designation' => 'VP of Sales',
                'department' => 'Sales',
                'joining_date' => $today->copy()->subYears(10)->subMonthsNoOverflow(6)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Victor Alvarez',
                'email' => 'victor.alvarez@tenureledger.example',
                'designation' => 'Staff Frontend Engineer',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subYears(10)->subMonthsNoOverflow(1)->toDateString(),
                'is_active' => false,
            ],
            [
                'name' => 'Marcus Reid',
                'email' => 'marcus.reid@tenureledger.example',
                'designation' => 'Distinguished Engineer',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subYears(9)->subMonthsNoOverflow(11)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Farah Siddiqui',
                'email' => 'farah.siddiqui@tenureledger.example',
                'designation' => 'Head of People',
                'department' => 'People',
                'joining_date' => $today->copy()->subYears(8)->subMonthsNoOverflow(9)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Gabriel Santos',
                'email' => 'gabriel.santos@tenureledger.example',
                'designation' => 'Staff Security Engineer',
                'department' => 'Security',
                'joining_date' => $today->copy()->subYears(7)->subMonthsNoOverflow(10)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Yuki Watanabe',
                'email' => 'yuki.watanabe@tenureledger.example',
                'designation' => 'Principal Data Scientist',
                'department' => 'Data',
                'joining_date' => $today->copy()->subYears(7)->subMonthsNoOverflow(4)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Sonia Kapoor',
                'email' => 'sonia.kapoor@tenureledger.example',
                'designation' => 'Finance Controller',
                'department' => 'Finance',
                'joining_date' => $today->copy()->subYears(7)->subMonthsNoOverflow(2)->toDateString(),
                'is_active' => false,
            ],
            [
                'name' => 'Karthik Subramanian',
                'email' => 'karthik.subramanian@tenureledger.example',
                'designation' => 'Engineering Manager',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subYears(6)->subMonthsNoOverflow(11)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Nadia Benali',
                'email' => 'nadia.benali@tenureledger.example',
                'designation' => 'Director of Marketing',
                'department' => 'Marketing',
                'joining_date' => $today->copy()->subYears(6)->subMonthsNoOverflow(7)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => "Liam O'Connor",
                'email' => 'liam.oconnor@tenureledger.example',
                'designation' => 'Regional Sales Director',
                'department' => 'Sales',
                'joining_date' => $today->copy()->subYears(6)->subMonthsNoOverflow(1)->toDateString(),
                'is_active' => false,
            ],
            [
                'name' => 'Owen Gallagher',
                'email' => 'owen.gallagher@tenureledger.example',
                'designation' => 'Lead DevOps Engineer',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subYears(5)->subMonthsNoOverflow(9)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Amira Hassan',
                'email' => 'amira.hassan@tenureledger.example',
                'designation' => 'Product Lead',
                'department' => 'Product',
                'joining_date' => $today->copy()->subYears(5)->subMonthsNoOverflow(5)->toDateString(),
                'is_active' => false,
            ],
            [
                'name' => 'Kavya Rao',
                'email' => 'kavya.rao@tenureledger.example',
                'designation' => 'Senior Legal Counsel',
                'department' => 'Legal',
                'joining_date' => $today->copy()->subYears(5)->subMonthsNoOverflow(2)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Devika Sharma',
                'email' => 'devika.sharma@tenureledger.example',
                'designation' => 'Senior Backend Engineer',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subYears(4)->subMonthsNoOverflow(9)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Noah Lindqvist',
                'email' => 'noah.lindqvist@tenureledger.example',
                'designation' => 'Senior UX Designer',
                'department' => 'Design',
                'joining_date' => $today->copy()->subYears(4)->subMonthsNoOverflow(6)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Ishaan Bhatia',
                'email' => 'ishaan.bhatia@tenureledger.example',
                'designation' => 'Business Development Rep',
                'department' => 'Sales',
                'joining_date' => $today->copy()->subYears(4)->subMonthsNoOverflow(4)->toDateString(),
                'is_active' => false,
            ],
            [
                'name' => 'Aisha Mohammed',
                'email' => 'aisha.mohammed@tenureledger.example',
                'designation' => 'Data Engineer',
                'department' => 'Data',
                'joining_date' => $today->copy()->subYears(4)->subMonthsNoOverflow(2)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Ethan Park',
                'email' => 'ethan.park@tenureledger.example',
                'designation' => 'Enterprise Account Manager',
                'department' => 'Sales',
                'joining_date' => $today->copy()->subYears(3)->subMonthsNoOverflow(11)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Zara Qureshi',
                'email' => 'zara.qureshi@tenureledger.example',
                'designation' => 'Customer Success Manager',
                'department' => 'Customer Success',
                'joining_date' => $today->copy()->subYears(3)->subMonthsNoOverflow(5)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Rachel Green',
                'email' => 'rachel.green@tenureledger.example',
                'designation' => 'Marketing Coordinator',
                'department' => 'Marketing',
                'joining_date' => $today->copy()->subYears(3)->subMonthsNoOverflow(3)->toDateString(),
                'is_active' => false,
            ],
            [
                'name' => 'Mateo Silva',
                'email' => 'mateo.silva@tenureledger.example',
                'designation' => 'Mobile Engineer',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subYears(3)->subMonthsNoOverflow(1)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Ritu Malhotra',
                'email' => 'ritu.malhotra@tenureledger.example',
                'designation' => 'Operations Specialist',
                'department' => 'Operations',
                'joining_date' => $today->copy()->subYears(2)->subMonthsNoOverflow(8)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Samuel Mensah',
                'email' => 'samuel.mensah@tenureledger.example',
                'designation' => 'Cloud Infrastructure Engineer',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subYears(2)->subMonthsNoOverflow(5)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Chloe Martin',
                'email' => 'chloe.martin@tenureledger.example',
                'designation' => 'Content Strategist',
                'department' => 'Marketing',
                'joining_date' => $today->copy()->subYears(1)->subMonthsNoOverflow(10)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Daniela Costa',
                'email' => 'daniela.costa@tenureledger.example',
                'designation' => 'HR Coordinator',
                'department' => 'People',
                'joining_date' => $today->copy()->subYears(1)->subMonthsNoOverflow(8)->toDateString(),
                'is_active' => false,
            ],
            [
                'name' => 'Aditya Joshi',
                'email' => 'aditya.joshi@tenureledger.example',
                'designation' => 'Product Analyst',
                'department' => 'Product',
                'joining_date' => $today->copy()->subYears(1)->subMonthsNoOverflow(2)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Grace Kim',
                'email' => 'grace.kim@tenureledger.example',
                'designation' => 'Security Analyst',
                'department' => 'Security',
                'joining_date' => $today->copy()->subMonthsNoOverflow(9)->toDateString(),
                'is_active' => true,
            ],
            [
                'name' => 'Tariq Mahmood',
                'email' => 'tariq.mahmood@tenureledger.example',
                'designation' => 'Support Specialist',
                'department' => 'Customer Success',
                'joining_date' => $today->copy()->subMonthsNoOverflow(6)->toDateString(),
                'is_active' => false,
            ],
            [
                'name' => 'Omar Farooq',
                'email' => 'omar.farooq@tenureledger.example',
                'designation' => 'Associate QA Engineer',
                'department' => 'Engineering',
                'joining_date' => $today->copy()->subMonthsNoOverflow(4)->toDateString(),
                'is_active' => true,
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
