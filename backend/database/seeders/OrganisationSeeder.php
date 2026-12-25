<?php

namespace Database\Seeders;

use App\Models\Organisation;
use App\Models\User;
use Illuminate\Database\Seeder;

class OrganisationSeeder extends Seeder
{
    /**
     * Seed the demo organisation and its local admin account.
     */
    public function run(): void
    {
        $organisation = Organisation::updateOrCreate(
            ['code' => 'demo-org'],
            ['name' => 'Demo Organisation'],
        );

        User::updateOrCreate(
            ['email' => 'admin@demo.example'],
            [
                'organisation_id' => $organisation->id,
                'name' => 'Demo Admin',
                'password' => 'password',
            ],
        );
    }
}
