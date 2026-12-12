<?php

namespace Tests\Feature;

use App\Models\Course;
use App\Models\Section;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Sanctum::actingAs(User::factory()->admin()->create());
    }

    public function test_admin_adds_a_student_and_an_instructor(): void
    {
        $this->postJson('/api/admin/users', ['university_id' => 'S5000', 'name' => 'New Student', 'role' => 'student'])
            ->assertCreated()
            ->assertJsonPath('must_change_password', true);
        $this->postJson('/api/admin/users', ['university_id' => 'I5000', 'name' => 'Dr. New', 'role' => 'instructor'])
            ->assertCreated();

        $student = User::where('university_id', 'S5000')->first();
        $this->assertSame('student', $student->role);
        $this->assertTrue(Hash::check('S5000', $student->password)); // first password = university ID

        $this->getJson('/api/admin/users?role=instructor')->assertOk()->assertJsonPath('0.university_id', 'I5000');
    }

    public function test_university_ids_must_be_unique(): void
    {
        User::factory()->create(['university_id' => 'S5000']);

        $this->postJson('/api/admin/users', ['university_id' => 'S5000', 'name' => 'Again', 'role' => 'student'])
            ->assertJsonPath('errors.university_id.0', 'Someone already has this university ID.');
    }

    public function test_admin_adds_a_course(): void
    {
        $this->postJson('/api/admin/courses', ['code' => 'cs499', 'name' => 'Graduation Project'])
            ->assertCreated()
            ->assertJsonPath('code', 'CS499')
            ->assertJsonPath('max_absences', 6);

        $this->postJson('/api/admin/courses', ['code' => 'CS499', 'name' => 'Again'])->assertJsonValidationErrors('code');
        $this->getJson('/api/admin/courses')->assertOk()->assertJsonCount(1);
    }

    public function test_admin_adds_a_section_with_its_days_and_time(): void
    {
        $course = Course::factory()->create();
        $instructor = User::factory()->instructor()->create();

        $this->postJson('/api/admin/sections', [
            'course_id' => $course->id,
            'number' => '2',
            'semester' => '2026-1',
            'instructor_id' => $instructor->id,
            'days' => 'mon_wed',
            'start_time' => '11:00',
            'end_time' => '12:30',
            'building' => 'Science Faculty',
            'room_number' => '204',
            'latitude' => 32.0539,
            'longitude' => 35.9106,
        ])
            ->assertCreated()
            ->assertJsonPath('building', 'Science Faculty')
            ->assertJsonPath('room_number', '204')
            ->assertJsonPath('latitude', 32.0539)
            ->assertJsonPath('days', 'mon_wed')
            ->assertJsonPath('start_time', '11:00')
            ->assertJsonPath('instructor.id', $instructor->id);

        // The instructor now sees it on their home screen.
        Sanctum::actingAs($instructor);
        $this->getJson('/api/sections')->assertJsonPath('0.days', 'mon_wed');
    }

    public function test_section_needs_valid_days_times_and_an_instructor(): void
    {
        $course = Course::factory()->create();
        $student = User::factory()->create();
        $base = ['course_id' => $course->id, 'number' => '1', 'semester' => '2026-1', 'days' => 'sun_tue_thu', 'start_time' => '08:00', 'end_time' => '09:00', 'building' => 'IT Building', 'room_number' => '101'];

        $this->postJson('/api/admin/sections', $base + ['instructor_id' => $student->id])
            ->assertJsonPath('errors.instructor_id.0', 'Choose an instructor account.');

        $instructor = User::factory()->instructor()->create();
        $this->postJson('/api/admin/sections', array_merge($base, ['instructor_id' => $instructor->id, 'days' => 'fri']))
            ->assertJsonValidationErrors('days');
        $this->postJson('/api/admin/sections', array_merge($base, ['instructor_id' => $instructor->id, 'end_time' => '07:00']))
            ->assertJsonPath('errors.end_time.0', 'The end time must be after the start time.');

        $this->postJson('/api/admin/sections', $base + ['instructor_id' => $instructor->id])->assertCreated();
        $this->postJson('/api/admin/sections', $base + ['instructor_id' => $instructor->id])
            ->assertJsonPath('errors.number.0', 'This course already has a section with this number in this semester.');
    }

    public function test_only_admins_can_use_these(): void
    {
        Sanctum::actingAs(User::factory()->instructor()->create());
        $this->postJson('/api/admin/courses', ['code' => 'X1', 'name' => 'X'])->assertForbidden();
        $this->getJson('/api/admin/users')->assertForbidden();
    }

    public function test_instructor_changes_their_sections_days_and_time(): void
    {
        $section = Section::factory()->create();
        Sanctum::actingAs($section->instructor);

        $this->putJson("/api/sections/{$section->id}/schedule", ['days' => 'sun_tue_thu', 'start_time' => '09:30', 'end_time' => '10:30'])
            ->assertOk()
            ->assertJsonPath('days', 'sun_tue_thu')
            ->assertJsonPath('end_time', '10:30');

        Sanctum::actingAs(User::factory()->instructor()->create());
        $this->putJson("/api/sections/{$section->id}/schedule", ['days' => 'mon_wed', 'start_time' => '09:30', 'end_time' => '10:30'])
            ->assertForbidden();
    }

    public function test_section_needs_a_building_and_room_but_gps_is_optional(): void
    {
        $course = Course::factory()->create();
        $instructor = User::factory()->instructor()->create();
        $base = ['course_id' => $course->id, 'number' => '1', 'semester' => '2026-1', 'instructor_id' => $instructor->id, 'days' => 'mon_wed', 'start_time' => '08:00', 'end_time' => '09:00'];

        $this->postJson('/api/admin/sections', $base)->assertJsonValidationErrors(['building', 'room_number']);
        $this->postJson('/api/admin/sections', $base + ['building' => 'IT Building', 'room_number' => '101', 'latitude' => 32])
            ->assertJsonValidationErrors('longitude');
        $this->postJson('/api/admin/sections', $base + ['building' => 'IT Building', 'room_number' => '101'])
            ->assertCreated()
            ->assertJsonPath('latitude', null);
    }

    public function test_admins_do_not_start_lectures(): void
    {
        $section = Section::factory()->create();

        $this->postJson("/api/sections/{$section->id}/sessions")->assertForbidden();

        Sanctum::actingAs($section->instructor);
        $this->postJson("/api/sections/{$section->id}/sessions")->assertCreated();
    }
}
