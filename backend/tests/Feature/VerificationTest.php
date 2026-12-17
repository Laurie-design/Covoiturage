<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\Verification;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class VerificationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('local');
    }

    private function photo(): UploadedFile
    {
        return UploadedFile::fake()->image('photo.jpg');
    }

    private function payload(string $type): array
    {
        $data = [];
        foreach (Verification::FILES[$type] as $name) {
            $data[$name] = $this->photo();
        }

        return $type === 'vehicle'
            ? $data + ['brand' => 'Toyota', 'model' => 'Yaris', 'plate' => 'TG-1234-AB', 'color' => 'Blanc', 'seats' => 4]
            : $data;
    }

    private function admin(): User
    {
        $admin = User::factory()->create();
        $admin->forceFill(['is_admin' => true])->save();

        return $admin;
    }

    public function test_driver_can_publish_only_after_the_three_approvals(): void
    {
        $driver = User::factory()->create();
        Sanctum::actingAs($driver);

        foreach (array_keys(Verification::FILES) as $type) {
            $this->post("/api/verifications/$type", $this->payload($type))->assertCreated()->assertJsonMissingPath('verification.files');
        }
        $this->getJson('/api/verifications')->assertJson(['can_publish' => false]);

        Sanctum::actingAs($this->admin());
        foreach (Verification::all() as $v) {
            $this->getJson("/api/admin/verifications/$v->id/files/".array_key_first($v->files))->assertOk();
            $this->postJson("/api/admin/verifications/$v->id/approve")->assertOk();
            $this->postJson("/api/admin/verifications/$v->id/reject")->assertStatus(409);
        }

        $this->assertTrue($driver->canPublishTrips());
    }

    public function test_a_rejected_document_can_be_sent_again_and_old_files_are_deleted(): void
    {
        Sanctum::actingAs($driver = User::factory()->create());
        $this->post('/api/verifications/license', $this->payload('license'))->assertCreated();
        $this->withHeader('Accept', 'application/json')
            ->post('/api/verifications/license', $this->payload('license'))->assertStatus(422);
        $old = Verification::first()->files['front'];

        Sanctum::actingAs($this->admin());
        $this->postJson('/api/admin/verifications/'.Verification::first()->id.'/reject')->assertOk();

        Sanctum::actingAs($driver);
        $this->post('/api/verifications/license', $this->payload('license'))->assertCreated();
        Storage::disk('local')->assertMissing($old);
        $this->assertCount(2, Storage::disk('local')->allFiles());
    }

    public function test_documents_are_reserved_to_admins(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $this->post('/api/verifications/identity', $this->payload('identity'))->assertCreated();
        $id = Verification::first()->id;

        $this->getJson('/api/admin/verifications')->assertForbidden();
        $this->getJson("/api/admin/verifications/$id/files/selfie")->assertForbidden();
        $this->postJson("/api/admin/verifications/$id/approve")->assertForbidden();
    }

    public function test_only_images_are_accepted(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->withHeader('Accept', 'application/json')->post('/api/verifications/vehicle', [
            ...$this->payload('vehicle'),
            'photo' => UploadedFile::fake()->create('virus.php', 10, 'application/x-php'),
        ])->assertStatus(422)->assertJsonValidationErrors('photo');

        $this->assertEmpty(Storage::disk('local')->allFiles());
    }
}
