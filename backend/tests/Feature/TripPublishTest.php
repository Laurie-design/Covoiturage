<?php

namespace Tests\Feature;

use App\Models\Trip;
use App\Models\User;
use App\Models\Verification;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class TripPublishTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo('2026-12-15 09:00:00');
    }

    private function driver(array $approved = ['identity', 'license', 'vehicle']): User
    {
        $user = User::factory()->create();

        foreach ($approved as $type) {
            $verification = $user->verifications()->make([
                'type' => $type, 'files' => [],
                'details' => $type === 'vehicle' ? ['brand' => 'Toyota', 'model' => 'Corolla', 'plate' => 'TG1234', 'color' => 'Gris', 'seats' => 4] : null,
            ]);
            $verification->forceFill(['status' => Verification::APPROVED, 'submitted_at' => now()])->save();
        }

        return $user;
    }

    private function payload(array $extra = []): array
    {
        return [
            'origin_city' => 'Lomé', 'origin_place' => 'Adidogomé',
            'destination_city' => 'Kpalimé', 'destination_place' => 'Gare',
            'departs_at' => '2026-12-16 07:30', 'arrives_at' => '2026-12-16 09:30',
            'seats' => 3, 'price' => 2500, 'air_conditioned' => true, ...$extra,
        ];
    }

    public function test_a_verified_driver_publishes_a_trip_searchable_by_passengers(): void
    {
        $driver = $this->driver();

        $this->actingAs($driver, 'sanctum')->postJson('/api/trips', $this->payload())->assertCreated();

        $trip = Trip::sole();
        $this->assertSame($driver->id, $trip->driver_id);
        $this->assertSame(3, $trip->seats_left);
        $this->assertTrue($trip->air_conditioned);

        $this->actingAs(User::factory()->create(), 'sanctum')
            ->getJson('/api/trips?from=lome&to=kpalime&date=2026-12-16')
            ->assertOk()->assertJsonCount(1, 'trips');
    }

    public function test_a_driver_with_missing_documents_cannot_publish(): void
    {
        $this->actingAs($this->driver(['identity', 'license']), 'sanctum')
            ->postJson('/api/trips', $this->payload())->assertForbidden();
        $this->assertSame(0, Trip::count());
    }

    public function test_the_server_refuses_bad_trips(): void
    {
        $driver = $this->driver();
        $post = fn (array $extra) => $this->actingAs($driver, 'sanctum')->postJson('/api/trips', $this->payload($extra));

        $post(['departs_at' => '2026-12-15 08:00', 'arrives_at' => '2026-12-15 10:00'])->assertUnprocessable(); // passé
        $post(['arrives_at' => '2026-12-16 07:00'])->assertUnprocessable();                                       // arrive avant de partir
        $post(['seats' => 5])->assertUnprocessable();                                                            // plus que le véhicule
        $post(['price' => 0])->assertUnprocessable();
        $post(['price' => 'gratuit'])->assertUnprocessable();

        $post([])->assertCreated();
        $post([])->assertStatus(409); // même heure de départ

        $this->assertSame(1, Trip::count());
    }

    public function test_the_driver_id_and_seats_left_cannot_be_forced(): void
    {
        $driver = $this->driver();
        $other = User::factory()->create();

        $this->actingAs($driver, 'sanctum')
            ->postJson('/api/trips', $this->payload(['driver_id' => $other->id, 'seats_left' => 1]))->assertCreated();

        $this->assertSame($driver->id, Trip::sole()->driver_id);
        $this->assertSame(3, Trip::sole()->seats_left);
    }
}
