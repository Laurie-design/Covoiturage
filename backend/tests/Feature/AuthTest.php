<?php

namespace Tests\Feature;

use App\Models\User;
use App\Services\Sms\SmsSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    private object $sms;

    protected function setUp(): void
    {
        parent::setUp();

        $this->sms = new class implements SmsSender
        {
            public array $messages = [];

            public function send(string $phone, string $message): void
            {
                $this->messages[] = $message;
            }

            public function lastCode(): string
            {
                preg_match('/\d{6}/', end($this->messages), $m);

                return $m[0];
            }
        };
        $this->app->instance(SmsSender::class, $this->sms);
    }

    private function register(string $password = 'MotDePasse1'): string
    {
        return $this->postJson('/api/auth/register', [
            'first_name' => 'Ama', 'last_name' => 'Doe',
            'phone' => '90 12 34 56', 'password' => $password,
        ])->assertStatus(202)->json('verification_token');
    }

    private function wrong(string $code): string
    {
        return $code === '000000' ? '111111' : '000000';
    }

    public function test_account_is_created_only_after_the_right_code(): void
    {
        $token = $this->register();
        $this->assertDatabaseCount('users', 0);
        $code = $this->sms->lastCode();

        $this->postJson('/api/auth/register/verify', ['verification_token' => $token, 'code' => $this->wrong($code)])
            ->assertStatus(422);
        $this->postJson('/api/auth/register/verify', ['verification_token' => $token, 'code' => $code])
            ->assertCreated()
            ->assertJsonPath('user.phone', '+22890123456')
            ->assertJsonPath('user.is_admin', false)
            ->assertJsonMissingPath('user.password');
    }

    public function test_code_is_blocked_after_five_failures(): void
    {
        $token = $this->register();
        $code = $this->sms->lastCode();

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/auth/register/verify', ['verification_token' => $token, 'code' => $this->wrong($code)]);
        }

        $this->postJson('/api/auth/register/verify', ['verification_token' => $token, 'code' => $code])
            ->assertStatus(422);
    }

    public function test_weak_password_is_rejected(): void
    {
        $this->postJson('/api/auth/register', [
            'first_name' => 'Ama', 'last_name' => 'Doe', 'phone' => '90123456', 'password' => '123456',
        ])->assertStatus(422)->assertJsonValidationErrors('password');
    }

    public function test_existing_account_is_neither_revealed_nor_taken_over(): void
    {
        User::factory()->create(['phone' => '+22890123456']);

        $token = $this->register('AutreSecret2');

        $this->assertStringNotContainsString('code', end($this->sms->messages));
        $this->postJson('/api/auth/register/verify', ['verification_token' => $token, 'code' => '123456'])
            ->assertStatus(422);
    }

    public function test_login_is_rate_limited(): void
    {
        User::factory()->create(['phone' => '+22890123456']);
        $bad = ['phone' => '90123456', 'password' => 'mauvais'];

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/auth/login', $bad)->assertStatus(422);
        }

        $this->postJson('/api/auth/login', $bad)->assertStatus(429);
    }

    public function test_password_reset_requires_the_code_and_revokes_tokens(): void
    {
        $user = User::factory()->create(['phone' => '+22890123456']);
        $user->createToken('ancien');

        $token = $this->postJson('/api/auth/password/forgot', ['phone' => '90123456'])
            ->assertStatus(202)->json('verification_token');
        $code = $this->sms->lastCode();
        $new = ['verification_token' => $token, 'password' => 'Nouveau123'];

        $this->postJson('/api/auth/password/reset', [...$new, 'code' => $this->wrong($code)])->assertStatus(422);
        $this->postJson('/api/auth/password/reset', [...$new, 'code' => $code])->assertOk();

        $this->assertSame(1, $user->tokens()->count());
        $this->postJson('/api/auth/login', ['phone' => '90123456', 'password' => 'Nouveau123'])->assertOk();
    }

    public function test_unknown_number_gets_the_same_answer_but_no_sms(): void
    {
        $this->postJson('/api/auth/password/forgot', ['phone' => '99999999'])
            ->assertStatus(202)->assertJsonStructure(['verification_token']);

        $this->assertSame([], $this->sms->messages);
    }

    public function test_protected_route_needs_a_token(): void
    {
        $this->getJson('/api/me')->assertUnauthorized();
    }
}
