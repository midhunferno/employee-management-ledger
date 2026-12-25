<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->foreignId('organisation_id')
                ->nullable()
                ->after('id')
                ->constrained('organisations')
                ->cascadeOnDelete();
        });

        Schema::table('employees', function (Blueprint $table) {
            $table->foreignId('organisation_id')
                ->nullable()
                ->after('id')
                ->constrained('organisations')
                ->cascadeOnDelete();
        });

        // Preserve any pre-existing local rows (e.g., seeded/demo employees) inside demo-org.
        $hasExistingUsers = DB::table('users')->whereNull('organisation_id')->exists();
        $hasExistingEmployees = DB::table('employees')->whereNull('organisation_id')->exists();

        if ($hasExistingUsers || $hasExistingEmployees) {
            $demoOrg = DB::table('organisations')->where('code', 'demo-org')->first();
            $demoOrgId = $demoOrg?->id ?? DB::table('organisations')->insertGetId([
                'name' => 'Demo Organisation',
                'code' => 'demo-org',
                'created_at' => now(),
                'updated_at' => now(),
            ]);

            DB::table('users')->whereNull('organisation_id')->update(['organisation_id' => $demoOrgId]);
            DB::table('employees')->whereNull('organisation_id')->update(['organisation_id' => $demoOrgId]);
        }

        Schema::table('users', function (Blueprint $table) {
            $table->foreignId('organisation_id')->nullable(false)->change();
        });

        Schema::table('employees', function (Blueprint $table) {
            $table->foreignId('organisation_id')->nullable(false)->change();
            $table->dropUnique(['email']);
            $table->unique(['organisation_id', 'email']);
        });
    }

    public function down(): void
    {
        Schema::table('employees', function (Blueprint $table) {
            $table->dropUnique(['organisation_id', 'email']);
            $table->unique('email');
            $table->dropConstrainedForeignId('organisation_id');
        });

        Schema::table('users', function (Blueprint $table) {
            $table->dropConstrainedForeignId('organisation_id');
        });
    }
};
