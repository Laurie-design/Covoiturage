<?php

namespace Tests\Feature;

use App\Models\Booking;
use App\Models\Review;
use App\Models\Trip;
use App\Models\User;
use App\Models\Verification;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class BookingTest extends TestCase
{
    use RefreshDatabase;

    private Trip $trip;

    private User $driver;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo('2026-12-15 09:00:00');

        $this->driver = User::factory()->create(['phone' => '+22891112233', 'first_name' => 'Essi', 'last_name' => 'Mensah']);
        $this->trip = new Trip([
            'origin_city' => 'Lomé', 'origin_place' => 'Bè',
            'destination_city' => 'Kpalimé', 'destination_place' => 'Kpalimé',
            'departs_at' => '2026-12-15 12:00:00', 'arrives_at' => '2026-12-15 14:00:00',
            'price' => 2500, 'seats_left' => 3,
        ]);
        $this->trip->driver_id = $this->driver->id;
        $this->trip->save();
    }

    private function passenger(bool $verified = true): User
    {
        $user = User::factory()->create();

        if ($verified) {
            $verification = $user->verifications()->make(['type' => 'identity', 'files' => [], 'details' => null]);
            $verification->forceFill(['status' => Verification::APPROVED, 'submitted_at' => now()])->save();
        }

        return $user;
    }

    private function book(User $user, array $extra = [], ?Trip $trip = null)
    {
        return $this->actingAs($user, 'sanctum')->postJson('/api/trips/'.($trip ?? $this->trip)->id.'/bookings', [
            'method' => 'mixx', 'payer_phone' => '90 12 34 56',
            'idempotency_key' => 'cle-unique-1234567890', ...$extra,
        ]);
    }

    public function test_paid_booking_gives_a_code_takes_seats_and_reveals_the_driver_phone(): void
    {
        $this->book($this->passenger(), ['seats' => 2])
            ->assertCreated()
            ->assertJsonPath('booking.status', 'paid')
            ->assertJsonPath('booking.amount', 5000)
            ->assertJsonPath('booking.driver_phone', '+22891112233')
            ->assertJson(fn ($json) => $json->where('booking.code', fn ($code) => preg_match('/^TP-[A-Z2-9]{5}$/', $code) === 1)->etc());

        $this->assertSame(1, $this->trip->fresh()->seats_left);
    }

    public function test_price_comes_from_the_server_not_from_the_request(): void
    {
        $this->book($this->passenger(), ['amount' => 1, 'price' => 1])
            ->assertCreated()
            ->assertJsonPath('booking.amount', 2500);
    }

    public function test_identity_must_be_verified_to_book(): void
    {
        $this->book($this->passenger(verified: false))->assertForbidden();

        $this->assertDatabaseCount('bookings', 0);
        $this->assertSame(3, $this->trip->fresh()->seats_left);
    }

    public function test_pending_identity_is_not_enough(): void
    {
        $user = $this->passenger(verified: false);
        $verification = $user->verifications()->make(['type' => 'identity', 'files' => [], 'details' => null]);
        $verification->forceFill(['status' => Verification::PENDING, 'submitted_at' => now()])->save();

        $this->book($user)->assertForbidden();
    }

    public function test_repeating_the_same_request_does_not_charge_twice(): void
    {
        $user = $this->passenger();

        $first = $this->book($user)->assertCreated()->json('booking.code');
        $this->book($user)->assertOk()->assertJsonPath('booking.code', $first);

        $this->assertDatabaseCount('bookings', 1);
        $this->assertSame(2, $this->trip->fresh()->seats_left);
    }

    public function test_the_same_person_cannot_book_a_trip_twice(): void
    {
        $user = $this->passenger();
        $this->book($user)->assertCreated();

        $this->book($user, ['idempotency_key' => 'autre-cle-0987654321'])->assertConflict();
        $this->assertSame(2, $this->trip->fresh()->seats_left);
    }

    public function test_it_refuses_when_there_are_not_enough_seats(): void
    {
        $this->book($this->passenger(), ['seats' => 4])->assertConflict();

        $this->assertSame(3, $this->trip->fresh()->seats_left);
    }

    public function test_a_driver_cannot_book_their_own_trip(): void
    {
        $verification = $this->driver->verifications()->make(['type' => 'identity', 'files' => [], 'details' => null]);
        $verification->forceFill(['status' => Verification::APPROVED, 'submitted_at' => now()])->save();

        $this->book($this->driver)->assertConflict();
    }

    public function test_a_trip_that_already_left_cannot_be_booked(): void
    {
        $user = $this->passenger();
        $this->travelTo('2026-12-15 13:00:00');

        $this->book($user)->assertConflict();
    }

    public function test_a_refused_payment_gives_the_seats_back_and_can_be_retried(): void
    {
        $user = $this->passenger();

        $this->book($user, ['payer_phone' => '90000000'])->assertUnprocessable();
        $this->assertSame(3, $this->trip->fresh()->seats_left);
        $this->assertSame(Booking::FAILED, Booking::sole()->status);

        $this->book($user, ['idempotency_key' => 'nouvelle-cle-0987654321'])->assertCreated();
        $this->assertSame(2, $this->trip->fresh()->seats_left);
    }

    public function test_only_the_owner_can_read_a_booking(): void
    {
        $id = $this->book($this->passenger())->json('booking.id');

        $this->actingAs($this->passenger(), 'sanctum')->getJson("/api/bookings/{$id}")->assertNotFound();
    }

    public function test_the_phone_is_never_given_before_payment(): void
    {
        $this->book($this->passenger(), ['payer_phone' => '90000000'])->assertUnprocessable()->assertDontSee('+22891112233');
    }

    public function test_my_bookings_lists_only_my_paid_ones_split_by_period(): void
    {
        $user = $this->passenger();
        $this->book($user)->assertCreated();

        $past = new Trip([
            'origin_city' => 'Lomé', 'origin_place' => 'Bè',
            'destination_city' => 'Kara', 'destination_place' => 'Kara',
            'departs_at' => '2026-12-14 06:00:00', 'arrives_at' => '2026-12-14 12:00:00',
            'price' => 8000, 'seats_left' => 3,
        ]);
        $past->driver_id = $this->driver->id;
        $past->save();
        $old = new Booking;
        $old->forceFill([
            'trip_id' => $past->id, 'user_id' => $user->id, 'seats' => 1, 'amount' => 8000, 'method' => 'moov',
            'payer_phone' => '+22890123456', 'status' => Booking::PAID, 'code' => 'TP-AAAAA', 'idempotency_key' => 'ancienne-cle-1234567',
        ])->save();

        $this->actingAs($user, 'sanctum')->getJson('/api/bookings')
            ->assertOk()->assertJsonCount(1, 'bookings')->assertJsonPath('bookings.0.to_city', 'Kpalimé')
            ->assertJsonPath('bookings.0.initials', 'EM')->assertJsonPath('bookings.0.method', 'mixx');
        $this->actingAs($user, 'sanctum')->getJson('/api/bookings?period=past')
            ->assertOk()->assertJsonCount(1, 'bookings')->assertJsonPath('bookings.0.code', 'TP-AAAAA');

        // Personne d'autre ne voit ces réservations.
        $this->actingAs($this->passenger(), 'sanctum')->getJson('/api/bookings')->assertOk()->assertJsonCount(0, 'bookings');
    }

    public function test_profile_shows_initials_verification_and_trip_count(): void
    {
        $user = $this->passenger();
        $this->book($user)->assertCreated();

        $this->actingAs($user, 'sanctum')->getJson('/api/profile')
            ->assertOk()->assertJsonPath('profile.verified', true)->assertJsonPath('profile.trips', 1)->assertJsonPath('profile.name', $user->first_name.' '.$user->last_name)
            ->assertJsonMissingPath('profile.phone');

        $this->actingAs($this->passenger(false), 'sanctum')->getJson('/api/profile')
            ->assertJsonPath('profile.verified', false)->assertJsonPath('profile.trips', 0);
    }

    private function doneBooking(User $user): Booking
    {
        $past = new Trip([
            'origin_city' => 'Lomé', 'origin_place' => 'Bè',
            'destination_city' => 'Kara', 'destination_place' => 'Kara',
            'departs_at' => '2026-12-14 06:00:00', 'arrives_at' => '2026-12-14 12:00:00',
            'price' => 8000, 'seats_left' => 3,
        ]);
        $past->driver_id = $this->driver->id;
        $past->save();
        $booking = new Booking;
        $booking->forceFill([
            'trip_id' => $past->id, 'user_id' => $user->id, 'seats' => 1, 'amount' => 8000, 'method' => 'moov',
            'payer_phone' => '+22890123456', 'status' => Booking::PAID, 'code' => 'TP-BBBBB', 'idempotency_key' => 'cle-passee-12345678',
        ])->save();

        return $booking;
    }

    public function test_a_passenger_rates_the_driver_once_after_the_trip(): void
    {
        $user = $this->passenger();
        $booking = $this->doneBooking($user);
        $url = "/api/bookings/{$booking->id}/review";

        $this->actingAs($user, 'sanctum')->postJson($url, ['rating' => 5, 'tags' => ['clean', 'careful'], 'comment' => '<b>Top</b>'])->assertCreated();
        $this->actingAs($user, 'sanctum')->postJson($url, ['rating' => 1])->assertStatus(409);

        $this->assertSame('Top', Review::sole()->comment);
        $this->actingAs($user, 'sanctum')->getJson('/api/bookings?period=past')->assertJsonPath('bookings.0.reviewed', true);
        $this->actingAs($this->driver, 'sanctum')->getJson('/api/profile')->assertJsonPath('profile.rating', 5);
    }

    public function test_rating_is_refused_for_bad_input_other_people_and_unfinished_trips(): void
    {
        $user = $this->passenger();
        $booking = $this->doneBooking($user);
        $url = "/api/bookings/{$booking->id}/review";

        $this->actingAs($user, 'sanctum')->postJson($url, ['rating' => 6])->assertUnprocessable();
        $this->actingAs($user, 'sanctum')->postJson($url, ['rating' => 4, 'tags' => ['inconnu']])->assertUnprocessable();
        $this->actingAs($this->passenger(), 'sanctum')->postJson($url, ['rating' => 4])->assertNotFound();

        $id = $this->book($user)->json('booking.id'); // départ dans le futur
        $this->actingAs($user, 'sanctum')->postJson("/api/bookings/{$id}/review", ['rating' => 4])->assertStatus(409);
    }
}
