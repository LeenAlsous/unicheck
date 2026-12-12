<?php

use App\Http\Controllers\Api\AdminController;
use App\Http\Controllers\Api\AttendanceController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CheckInController;
use App\Http\Controllers\Api\DeviceController;
use App\Http\Controllers\Api\ExcuseController;
use App\Http\Controllers\Api\LectureSessionController;
use App\Http\Controllers\Api\RoomController;
use App\Http\Controllers\Api\SectionController;
use Illuminate\Support\Facades\Route;

Route::post('/auth/login', [AuthController::class, 'login'])->middleware('throttle:10,1');

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/auth/me', [AuthController::class, 'me']);
    Route::post('/auth/logout', [AuthController::class, 'logout']);
    Route::post('/auth/password', [AuthController::class, 'changePassword']);

    // Both roles: each sees only their own sections.
    Route::get('/sections', [SectionController::class, 'index']);
    Route::get('/sections/{section}', [SectionController::class, 'show']);

    // Excuses: students send them, the section's instructor reviews them.
    Route::get('/sections/{section}/excuses', [ExcuseController::class, 'index']);
    Route::post('/sections/{section}/excuses', [ExcuseController::class, 'store'])->middleware('role:student');
    Route::get('/excuses/{excuse}/photo', [ExcuseController::class, 'photo']);
    Route::post('/excuses/{excuse}/review', [ExcuseController::class, 'review'])->middleware('role:instructor,admin');

    Route::post('/check-ins', [CheckInController::class, 'store'])->middleware(['role:student', 'throttle:20,1']);
    Route::get('/devices', [DeviceController::class, 'index'])->middleware('role:student');
    Route::delete('/devices/{device}', [DeviceController::class, 'destroy'])->middleware('role:student');

    Route::middleware('role:instructor,admin')->group(function () {
        Route::get('/rooms', [RoomController::class, 'index']);
        Route::get('/sections/{section}/students', [SectionController::class, 'students']);
        Route::put('/sections/{section}/location', [SectionController::class, 'updateLocation']);
        Route::put('/sections/{section}/schedule', [SectionController::class, 'updateSchedule']);
        Route::post('/sections/{section}/students/import', [SectionController::class, 'importStudents']);
        Route::get('/sections/{section}/sessions', [LectureSessionController::class, 'index']);
        Route::post('/sections/{section}/sessions', [LectureSessionController::class, 'store']);
        Route::get('/sessions/{session}', [LectureSessionController::class, 'show']);
        Route::post('/sessions/{session}/close', [LectureSessionController::class, 'close']);
        Route::get('/sessions/{session}/attendance', [AttendanceController::class, 'index']);
        Route::put('/sessions/{session}/attendance/{student}', [AttendanceController::class, 'update']);
    });

    // The system admin adds people, courses and sections.
    Route::middleware('role:admin')->prefix('admin')->group(function () {
        Route::get('/users', [AdminController::class, 'users']);
        Route::post('/users', [AdminController::class, 'storeUser']);
        Route::get('/courses', [AdminController::class, 'courses']);
        Route::post('/courses', [AdminController::class, 'storeCourse']);
        Route::post('/sections', [AdminController::class, 'storeSection']);
    });
});
