<?php

namespace Database\Seeders;

use App\Models\JobOffer;
use Illuminate\Database\Seeder;

class JobOfferSeeder extends Seeder
{
    public function run(): void
    {
        $offers = [
            ['Avionics Systems Engineer', 'Design, integrate and test flight-deck electronics for next-generation regional aircraft. You will work alongside certification specialists from first prototype to first flight.'],
            ['Aircraft Maintenance Technician (B1)', 'Carry out line and base maintenance on narrow-body fleets. EASA Part-66 B1 licence required. Rotating shifts at our main hangar.'],
            ['Flight Operations Planner', 'Build and optimise crew and aircraft schedules across our charter network. Strong analytical skills and a calm head under pressure are essential.'],
            ['Composite Structures Designer', 'Model lightweight fuselage and wing components in CATIA and support stress analysis for new composite designs.'],
            ['Air Safety & Compliance Officer', 'Own our safety management system, run audits and make sure every operation meets EASA and national requirements.'],
        ];

        foreach ($offers as [$title, $description]) {
            JobOffer::firstOrCreate(['title' => $title], ['description' => $description]);
        }
    }
}
