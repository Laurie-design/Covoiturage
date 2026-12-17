<?php

use App\Http\Controllers\Api\AdminVerificationController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BookingController;
use App\Http\Controllers\Api\DriverTripController;
use App\Http\Controllers\Api\ProfileController;
use App\Http\Controllers\Api\ReviewController;
use App\Http\Controllers\Api\TripController;
use App\Http\Controllers\Api\VerificationController;
use App\Models\Verification;
use Illuminate\Support\Facades\Route;

Route::prefix('auth')->group(function () {
    Route::post('login', [AuthController::class, 'login'])->middleware('throttle:login');

    Route::middleware('throttle:auth')->group(function () {
        Route::post('register', [AuthController::class, 'register']);
        Route::post('register/verify', [AuthController::class, 'verifyRegistration']);
        Route::post('otp/resend', [AuthController::class, 'resend']);
        Route::post('password/forgot', [AuthController::class, 'forgotPassword']);
        Route::post('password/reset', [AuthController::class, 'resetPassword']);
    });
});

Route::middleware('auth:sanctum')->group(function () {
    Route::get('me', [AuthController::class, 'me']);
    Route::get('profile', [ProfileController::class, 'show']);
    Route::post('auth/logout', [AuthController::class, 'logout']);
    Route::get('trips', [TripController::class, 'index'])->middleware('throttle:60,1');

    Route::get('driver/trips', [DriverTripController::class, 'index']);
    Route::get('driver/trips/{trip}', [DriverTripController::class, 'show'])->whereNumber('trip');
    Route::post('driver/trips/{trip}/verify', [DriverTripController::class, 'verify'])->whereNumber('trip')->middleware('throttle:30,1');
    Route::post('trips', [TripController::class, 'store'])->middleware('throttle:10,1');
    Route::get('trips/{trip}', [TripController::class, 'show'])->whereNumber('trip')->middleware('throttle:60,1');

    Route::post('trips/{trip}/bookings', [BookingController::class, 'store'])->whereNumber('trip')->middleware('throttle:10,1');
    Route::get('bookings', [BookingController::class, 'index']);
    Route::post('bookings/{booking}/review', [ReviewController::class, 'store'])->whereNumber('booking')->middleware('throttle:10,1');
    Route::get('bookings/{booking}', [BookingController::class, 'show'])->whereNumber('booking');

    Route::get('verifications', [VerificationController::class, 'index']);
    Route::post('verifications/{type}', [VerificationController::class, 'store'])
        ->whereIn('type', array_keys(Verification::FILES))
        ->middleware('throttle:10,1');

    Route::middleware('admin')->prefix('admin')->controller(AdminVerificationController::class)->group(function () {
        Route::get('verifications', 'index');
        Route::get('verifications/{verification}', 'show');
        Route::get('verifications/{verification}/files/{name}', 'file');
        Route::post('verifications/{verification}/approve', 'approve');
        Route::post('verifications/{verification}/reject', 'reject');
    });
});
