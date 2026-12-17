<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('reviews', function (Blueprint $table) {
            $table->id();
            // Un seul avis par réservation.
            $table->foreignId('booking_id')->unique()->constrained()->cascadeOnDelete();
            $table->foreignId('reviewer_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('driver_id')->constrained('users')->cascadeOnDelete();
            $table->unsignedTinyInteger('rating'); // 1 à 5
            $table->json('tags')->nullable();
            $table->string('comment', 300)->nullable();
            $table->timestamps();
            $table->index('driver_id');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('reviews');
    }
};
