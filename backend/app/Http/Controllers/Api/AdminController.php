<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Course;
use App\Models\Section;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

// Things only the system admin can do: add students, instructors, courses and sections.
class AdminController extends Controller
{
    /**
     * List users, e.g. ?role=instructor to choose a section's instructor.
     */
    public function users(Request $request)
    {
        $query = User::orderBy('university_id');

        if ($request->role) {
            $query->where('role', $request->role);
        }

        return $query->get(['id', 'university_id', 'name', 'email', 'role', 'is_active']);
    }

    /**
     * Add a student or instructor.
     *
     * Their first password is their university ID; the app asks them to change it.
     */
    public function storeUser(Request $request)
    {
        $request->validate([
            'university_id' => 'required|string|max:30|unique:users,university_id',
            'name' => 'required|string|max:255',
            'role' => 'required|in:student,instructor,admin',
        ], [
            'university_id.unique' => 'Someone already has this university ID.',
        ]);

        $user = User::newAccount(trim($request->university_id), $request->name, $request->role);

        return response()->json($user, 201);
    }

    /**
     * All courses.
     */
    public function courses()
    {
        return Course::orderBy('code')->get();
    }

    /**
     * Add a course, e.g. CS330 Database Systems.
     */
    public function storeCourse(Request $request)
    {
        $request->validate([
            'code' => 'required|string|max:20|unique:courses,code',
            'name' => 'required|string|max:150',
            'max_absences' => 'nullable|integer|min:0|max:50',
        ], [
            'code.unique' => 'A course with this code already exists.',
        ]);

        $course = Course::create([
            'code' => strtoupper(trim($request->code)),
            'name' => $request->name,
            'max_absences' => $request->max_absences ?? 6,
        ]);

        return response()->json($course, 201);
    }

    /**
     * Add a section of a course, with its instructor, days, time, building and room number.
     *
     * `days` is "sun_tue_thu" or "mon_wed"; times are "HH:MM".
     */
    public function storeSection(Request $request)
    {
        $request->validate(array_merge([
            'course_id' => 'required|integer|exists:courses,id',
            'number' => 'required|string|max:10',
            'semester' => 'required|string|max:20',
            'instructor_id' => 'required|integer|exists:users,id',
            // Where it meets. The GPS point is optional here: the instructor can set it
            // from inside the room later (Options, then Section location).
            'building' => 'required|string|max:100',
            'room_number' => 'required|string|max:50',
            'latitude' => 'nullable|numeric|between:-90,90|required_with:longitude',
            'longitude' => 'nullable|numeric|between:-180,180|required_with:latitude',
        ], SectionController::scheduleRules()), SectionController::scheduleMessages());

        $instructor = User::find($request->instructor_id);
        if ($instructor->role !== 'instructor') {
            throw ValidationException::withMessages(['instructor_id' => 'Choose an instructor account.']);
        }

        $exists = Section::where('course_id', $request->course_id)
            ->where('semester', $request->semester)
            ->where('number', $request->number)
            ->exists();
        if ($exists) {
            throw ValidationException::withMessages([
                'number' => 'This course already has a section with this number in this semester.',
            ]);
        }

        $section = Section::create($request->only([
            'course_id', 'number', 'semester', 'instructor_id', 'days', 'start_time', 'end_time',
            'building', 'room_number', 'latitude', 'longitude',
        ]));

        return response()->json($section->load(['course', 'instructor'])->loadCount('students'), 201);
    }
}
