<?php

namespace Tests\Feature;

use App\Models\Trip;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class TripSearchTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo('2026-12-14 09:00:00');
    }

    private function trip(string $departure, int $price = 2500, int $seats = 3): void
    {
        $trip = new Trip([
            'origin_city' => 'Lomé', 'origin_place' => 'Bè',
            'destination_city' => 'Kpalimé', 'destination_place' => 'Kpalimé',
            'departs_at' => $departure, 'arrives_at' => $departure,
            'price' => $price, 'seats_left' => $seats,
        ]);
        $trip->driver_id = User::factory()->create(['first_name' => 'Essi', 'last_name' => 'Mensah'])->id;
        $trip->save();
    }

    private function search(string $extra = '')
    {
        return $this->actingAs(User::factory()->create(), 'sanctum')
            ->getJson('/api/trips?from=lome&to=KPALIME&date=2026-12-14'.$extra);
    }

    public function test_it_returns_upcoming_trips_with_enough_seats_cheapest_first(): void
    {
        $this->trip('2026-12-14 08:00:00');               // déjà parti
        $this->trip('2026-12-15 10:00:00');               // autre jour
        $this->trip('2026-12-14 10:00:00', 3000, 1);      // pas assez de places
        $this->trip('2026-12-14 11:00:00', 3000);
        $this->trip('2026-12-14 12:00:00', 2000);

        $this->search('&seats=2')->assertOk()
            ->assertJsonCount(2, 'trips')
            ->assertJsonPath('trips.0.price', 2000)
            ->assertJsonPath('trips.0.driver', 'Essi M.')
            ->assertDontSee('Mensah')
            ->assertDontSee('+228');
    }

    public function test_detail_hides_private_data_and_requires_identity_to_book(): void
    {
        $this->trip('2026-12-14 12:00:00');
        $id = Trip::sole()->id;

        $this->actingAs(User::factory()->create(), 'sanctum')
            ->getJson("/api/trips/{$id}")
            ->assertOk()
            ->assertJsonPath('trip.to_city', 'Kpalimé')
            ->assertJsonPath('trip.driver_verified', false)
            ->assertJsonPath('can_book', false)
            ->assertDontSee('Mensah')
            ->assertDontSee('+228');

        $this->travelTo('2026-12-14 13:00:00');
        $this->getJson("/api/trips/{$id}")->assertNotFound();
    }

    public function test_search_needs_an_account_but_no_identity_check(): void
    {
        $this->getJson('/api/trips?from=Lomé&to=Kara&date=2026-12-14')->assertUnauthorized();
        $this->search()->assertOk()->assertJsonCount(0, 'trips');
    }
}
