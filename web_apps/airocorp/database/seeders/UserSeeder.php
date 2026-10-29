<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use App\Features\User\Infrastructure\Models\User;


class UserSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        User::create([
            'name' => 'Thomas Pesquet',
            'email' => 'thomas.pesquet@airocorp.local',
            'password' => Hash::make('SuperMega123passwordonetrue'),
            'isAdmin' => false,
        ]);

        User::create([
            'name' => 'HR Manager',
            'email' => 'hr@airocorp.local',
            'password' => Hash::make('gdogHUBGYW3771dd@jfsdujsfjsb'),
            'isAdmin' => true,
        ]);
        
    }
}
