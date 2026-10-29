<?php

namespace Database\Seeders;

use App\Features\JobOffer\Infrastructure\Models\JobOffer;
use Illuminate\Database\Seeder;

class JobOfferSeeder extends Seeder
{
    public function run(): void
    {
        $offers = [
            // Offres initiales
            ['Avionics Systems Engineer', 'Design, integrate and test flight-deck electronics for next-generation regional aircraft. You will work alongside certification specialists from first prototype to first flight.'],
            ['Aircraft Maintenance Technician (B1)', 'Carry out line and base maintenance on narrow-body fleets. EASA Part-66 B1 licence required. Rotating shifts at our main hangar.'],
            ['Flight Operations Planner', 'Build and optimise crew and aircraft schedules across our charter network. Strong analytical skills and a calm head under pressure are essential.'],
            ['Composite Structures Designer', 'Model lightweight fuselage and wing components in CATIA and support stress analysis for new composite designs.'],
            ['Air Safety & Compliance Officer', 'Own our safety management system, run audits and make sure every operation meets EASA and national requirements.'],

            // Nouvelles offres
            ['Propulsion Engineer', 'Design and analyze turbofan engine components, combustion chambers, and exhaust systems to improve fuel efficiency and lower emissions.'],
            ['Avionics Software Developer', 'Develop safety-critical embedded software (DO-178C Level A) for flight control systems and modern glass cockpits.'],
            ['Quality Control Inspector', 'Perform non-destructive testing (NDT) and dimensional inspections on precision aerospace parts before final assembly and delivery.'],
            ['Supply Chain & Procurement Specialist', 'Manage aerospace-grade raw material suppliers, negotiate contracts, and ensure on-time delivery for active production lines.'],
            ['Aerodynamics & CFD Engineer', 'Run computational fluid dynamics simulations to optimize wing profiles and reduce aerodynamic drag across various operational envelopes.'],
            ['Cabin Crew / Flight Attendant', 'Ensure safety, security, and exceptional passenger service on short and medium-haul flights. Initial safety and evacuation training provided.'],
            ['Ground Operations Supervisor', 'Coordinate aircraft turnaround activities including baggage handling, refueling, and marshalling to guarantee strict on-time departures.'],
            ['Aeronautical Stress Engineer', 'Perform finite element analysis (FEA) to verify structural integrity under extreme flight loads and strict certification limits.'],
            ['Flight Test Instrumentation Technician', 'Install, calibrate, and troubleshoot complex data acquisition systems on prototype aircraft during active flight test campaigns.'],
            ['Training Captain & Simulator Instructor', 'Conduct recurrent simulator training, type-rating courses, and proficiency checks for commercial flight crews.'],
            ['Hydraulic Systems Integrator', 'Develop and test high-pressure actuation systems, landing gear mechanisms, and fluid distribution lines for commercial aircraft.'],
            ['Airport Slot Coordinator', 'Manage flight schedule clearances, terminal capacity allocations, and coordination with international aviation authorities.']
        ];

        foreach ($offers as [$title, $description]) {
            JobOffer::firstOrCreate(['title' => $title], ['description' => $description]);
        }
    }
}