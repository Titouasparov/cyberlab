<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use App\Models\User;


class UserSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        User::create([
            'name' => 'HR Manager',
            'email' => 'hr@airocorp.test',
            'password' => 'password',
            'isAdmin' => true,
        ]);

        User::create([
            'name' => 'Jean Dupont',
            'email' => 'jean@airocorp.test',
            'password' => 'password',
            'isAdmin' => false,
        ]);
    }
}
