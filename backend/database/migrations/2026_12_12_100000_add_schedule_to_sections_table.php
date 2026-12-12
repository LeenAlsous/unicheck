<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    // When a section meets: its days and its start and end time.
    public function up(): void
    {
        Schema::table('sections', function (Blueprint $table) {
            // "sun_tue_thu" (Sunday, Tuesday, Thursday) or "mon_wed" (Monday, Wednesday).
            $table->string('days', 20)->nullable();
            $table->string('start_time', 5)->nullable(); // e.g. "08:00"
            $table->string('end_time', 5)->nullable(); // e.g. "09:30"
        });
    }

    public function down(): void
    {
        Schema::table('sections', function (Blueprint $table) {
            $table->dropColumn(['days', 'start_time', 'end_time']);
        });
    }
};
