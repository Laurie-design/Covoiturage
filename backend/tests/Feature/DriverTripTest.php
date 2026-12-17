<?php

namespace Tests\Feature;

use App\Models\Booking;
use App\Models\Trip;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class DriverTripTest extends TestCase
{
    use RefreshDatabase;

    private User $driver;

    private Trip $trip;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo('2026-12-15 09:00:00');

        $this->driver = User::factory()->create(['first_name' => 'Essi', 'last_name' => 'Mensah']);
        $this->trip = $this->makeTrip($this->driver, '2026-12-16 07:30:00');
    }

    private function makeTrip(User $driver, string $departs): Trip
    {
        $trip = new Trip([
            'origin_city' => 'Lomé', 'origin_place' => 'Bè', 'destination_city' => 'Kpalimé', 'destination_place' => 'Gare',
            'departs_at' => $departs, 'arrives_at' => date('Y-m-d H:i:s', strtotime($departs) + 7200),
            'price' => 2500, 'seats_left' => 2, 'seats_total' => 4,
        ]);
        $trip->driver_id = $driver->id;
        $trip->save();

        return $trip;
    }

    private function book(Trip $trip, string $code, string $status = Booking::PAID, int $seats = 2): Booking
    {
        $booking = new Booking;
        $booking->forceFill([
            'trip_id' => $trip->id, 'user_id' => User::factory()->create(['first_name' => 'Ama', 'last_name' => 'Kodjo'])->id,
            'seats' => $seats, 'amount' => 2500 * $seats, 'method' => 'mixx', 'payer_phone' => '+22890123456',
            'status' => $status, 'code' => $code, 'idempotency_key' => 'cle-'.$code.'-1234567890',
        ])->save();

        return $booking;
    }

    public function test_the_driver_lists_his_trips_with_paid_totals(): void
    {
        $this->book($this->trip, 'TP-AAAAA');
        $this->book($this->trip, 'TP-BBBBB', Booking::FAILED);
        $this->makeTrip(User::factory()->create(), '2026-12-16 08:00:00'); // d'un autre

        $this->actingAs($this->driver, 'sanctum')->getJson('/api/driver/trips')
            ->assertOk()->assertJsonCount(1, 'trips')
            ->assertJsonPath('trips.0.total', 5000)->assertJsonPath('trips.0.booked', 2);
        $this->actingAs($this->driver, 'sanctum')->getJson('/api/driver/trips?period=past')
            ->assertJsonCount(0, 'trips');
    }

    public function test_passengers_are_shown_without_their_code(): void
    {
        $this->book($this->trip, 'TP-AAAAA');

        $response = $this->actingAs($this->driver, 'sanctum')->getJson("/api/driver/trips/{$this->trip->id}")
            ->assertOk()->assertJsonPath('trip.passengers.0.name', 'Ama K.')
            ->assertJsonPath('trip.passengers.0.checked', false)->assertJsonPath('trip.passengers.0.phone', Booking::first()->user->phone);

        $response->assertDontSee('TP-AAAAA');
    }

    public function test_another_driver_cannot_see_or_check_the_trip(): void
    {
        $this->book($this->trip, 'TP-AAAAA');
        $other = User::factory()->create();

        $this->actingAs($other, 'sanctum')->getJson("/api/driver/trips/{$this->trip->id}")->assertNotFound();
        $this->actingAs($other, 'sanctum')->postJson("/api/driver/trips/{$this->trip->id}/verify", ['code' => 'TP-AAAAA'])->assertNotFound();
    }

    public function test_the_driver_checks_a_passenger_code(): void
    {
        $booking = $this->book($this->trip, 'TP-AAAAA');
        $url = "/api/driver/trips/{$this->trip->id}/verify";

        $this->actingAs($this->driver, 'sanctum')->postJson($url, ['code' => 'aaaaa'])->assertOk()->assertJsonPath('passenger.name', 'Ama K.')
            ->assertJsonPath('passenger.already_checked', false)->assertJsonPath('passenger.checked_count', 1);
        $this->actingAs($this->driver, 'sanctum')->postJson($url, ['code' => 'aaaaa'])->assertJsonPath('passenger.already_checked', true);
        $this->assertNotNull($booking->fresh()->checked_at);
        $this->actingAs($this->driver, 'sanctum')->getJson("/api/driver/trips/{$this->trip->id}")->assertJsonPath('trip.passengers.0.checked', true);
    }

    public function test_a_code_from_another_trip_or_unpaid_is_refused(): void
    {
        $otherTrip = $this->makeTrip($this->driver, '2026-12-17 07:30:00');
        $this->book($otherTrip, 'TP-CCCCC');
        $this->book($this->trip, 'TP-DDDDD', Booking::PENDING);
        $url = "/api/driver/trips/{$this->trip->id}/verify";

        $this->actingAs($this->driver, 'sanctum')->postJson($url, ['code' => 'TP-CCCCC'])->assertUnprocessable();
        $this->actingAs($this->driver, 'sanctum')->postJson($url, ['code' => 'TP-DDDDD'])->assertUnprocessable();
        $this->actingAs($this->driver, 'sanctum')->postJson($url, ['code' => 'nimporte'])->assertUnprocessable();
    }
}
