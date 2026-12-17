<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('trips', function (Blueprint $table) {
            $table->id();
            $table->foreignId('driver_id')->constrained('users')->cascadeOnDelete();
            $table->string('origin_city', 60);
            $table->string('origin_place', 60); // quartier ou point de départ
            $table->string('destination_city', 60);
            $table->string('destination_place', 60);
            $table->string('origin_key', 60);      // ville sans accents, pour la recherche
            $table->string('destination_key', 60);
            $table->dateTime('departs_at');
            $table->dateTime('arrives_at');
            $table->unsignedInteger('price'); // FCFA par place
            $table->unsignedTinyInteger('seats_left');
            $table->boolean('air_conditioned')->default(false);
            $table->timestamps();
            $table->index(['origin_key', 'destination_key', 'departs_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('trips');
    }
};
