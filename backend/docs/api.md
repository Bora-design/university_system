# UMS API Documentation

University Management System REST API (Node.js + Express + SQLite).

- Base URL (Android emulator): `http://10.0.2.2:3000`
- Base URL (computer / Chrome): `http://localhost:3000`
- All requests and responses use JSON.
- Errors always look like `{ "message": "..." }`.
- Login returns a bearer session token. Student profile endpoints require that token and the matching `student_id`. Other existing endpoints continue to use their documented IDs.

| Status | Meaning                                             |
| ------ | --------------------------------------------------- |
| 200    | OK                                                  |
| 201    | Created                                             |
| 400    | Bad request (missing or invalid input)              |
| 401    | Wrong username or password                          |
| 403    | Not allowed (course is not taught by this lecturer) |
| 404    | Not found                                           |
| 409    | Conflict (duplicate value, or a timetable clash)    |

## Database Tables

| Table       | Columns                                                |
| ----------- | ------------------------------------------------------ |
| users       | id, name, username, password_hash, role, department_id, email, phone, address, profile_picture |
| departments | id, name, head_id                                      |
| courses     | id, code, name, department_id, lecturer_id             |
| enrollments | id, student_id, course_id                              |
| attendance  | id, course_id, student_id, date, status                |
| grades      | id, course_id, student_id, midterm, final, total       |
| timetable   | id, course_id, day, start_time, end_time, room         |

- role: admin / lecturer / student / head
- status: present / absent / late
- day: Monday to Sunday
- `username`, department `name` and course `code` are unique.
- `enrollments` is unique per (student, course), `attendance` per (course, student, date), `grades` per (course, student).
- Deleting a course also deletes its enrollments, attendance, grades and timetable rows.
- Deleting a lecturer, head or department keeps the related rows and sets the link to empty.

### ER Diagram

```mermaid
erDiagram
  departments ||--o{ users : "has members"
  departments ||--o{ courses : "offers"
  users ||--o{ courses : "teaches (lecturer_id)"
  users ||--o| departments : "leads (head_id)"
  users ||--o{ enrollments : "student_id"
  courses ||--o{ enrollments : "has students"
  courses ||--o{ attendance : "records"
  users ||--o{ attendance : "student_id"
  courses ||--o{ grades : "records"
  users ||--o{ grades : "student_id"
  courses ||--o{ timetable : "scheduled in"
```

## Endpoints

| Who      | Method and URL                       | What it does                          |
| -------- | ------------------------------------ | ------------------------------------- |
| Everyone | POST /login                          | Log in and get the user's role        |
| Admin    | GET, POST, PUT, DELETE /students     | Manage students                       |
| Admin    | GET, POST, PUT, DELETE /lecturers    | Manage lecturers                      |
| Admin    | GET, POST, PUT, DELETE /heads        | Manage department heads               |
| Admin    | GET, POST, PUT, DELETE /departments  | Manage departments                    |
| Admin    | GET, POST, PUT, DELETE /courses      | Manage courses                        |
| Admin    | GET, POST, DELETE /enrollments       | Assign students to courses            |
| Admin    | GET, POST, PUT, DELETE /timetable    | Manage the class schedule             |
| Lecturer | GET /lecturer/courses?lecturer_id=   | List my courses                       |
| Lecturer | GET /lecturer/timetable?lecturer_id= | See my classes                        |
| Lecturer | GET, POST /attendance                | Load and save attendance for a course |
| Student  | POST /attendance                     | Record own attendance after scanning a course QR |
| Lecturer | GET, POST /grades                    | Load and save grades for a course     |
| Student  | GET /student/courses?student_id=     | List my courses                       |
| Student  | GET /student/timetable?student_id=   | See my classes                        |
| Student  | GET /student/attendance?student_id=  | See my attendance with percentage     |
| Student  | GET /student/grades?student_id=      | See my grades with GPA                |
| Student  | GET /student/profile?student_id=     | View my profile                       |
| Student  | PUT /student/profile                 | Update phone and address              |
| Student  | POST /student/change-password        | Change password                       |
| Student  | POST /student/profile-picture        | Upload a profile picture              |
| Head     | GET /dashboard?department_id=        | Department stats and report           |
| Admin    | GET /dashboard                       | University-wide stats and report      |

---

## Authentication

### POST /login

Logs a user in. The app uses the returned `role` to open the matching home screen.

**Request body**

```json
{
  "username": "admin",
  "password": "admin123"
}
```

**200 OK**

```json
{
  "message": "Login successful",
  "user": {
    "id": 1,
    "name": "System Admin",
    "username": "admin",
    "role": "admin",
    "department_id": null,
    "session_token": "<bearer token valid for 8 hours>"
  }
}
```

**400** `{ "message": "Username and password are required" }`
**401** `{ "message": "Invalid username or password" }`

---

## Students

### GET /students

Optional query: `?search=text` (matches name or username).

**200 OK**

```json
[
  {
    "id": 3,
    "name": "Demo Student",
    "username": "student1",
    "department_id": 1,
    "department_name": "Information Technology"
  }
]
```

### POST /students

**Request body** (`department_id` is optional)

```json
{
  "name": "Sok Dara",
  "username": "dara",
  "password": "dara123",
  "department_id": 1
}
```

**201 Created**

```json
{
  "message": "Student created",
  "student": {
    "id": 5,
    "name": "Sok Dara",
    "username": "dara",
    "department_id": 1,
    "department_name": "Information Technology"
  }
}
```

**Errors**

- 400 `Name, username and password are required`
- 400 `Password must be at least 6 characters`
- 400 `Department does not exist`
- 409 `Username already exists`

### PUT /students/:id

Same body as POST. `password` is optional: leave it out to keep the old password.

**200 OK** `{ "message": "Student updated", "student": { ... } }`

**Errors:** 404 `Student not found`, 400 `Name and username are required`, plus the same 400 and 409 errors as POST.

### DELETE /students/:id

**200 OK** `{ "message": "Student deleted" }`
**404** `{ "message": "Student not found" }`

---

## Lecturers

Same as Students, with these differences:

| Item         | Value                                                      |
| ------------ | ---------------------------------------------------------- |
| URL          | `/lecturers`, `/lecturers/:id`                             |
| Response key | `lecturer`                                                 |
| Messages     | `Lecturer created`, `Lecturer updated`, `Lecturer deleted` |
| 404 message  | `Lecturer not found`                                       |
| When deleted | Their courses are kept and `lecturer_id` becomes `null`    |

**Example: POST /lecturers**

```json
{
  "name": "Chan Vichea",
  "username": "vichea",
  "password": "vichea123",
  "department_id": 1
}
```

---

## Department Heads

Same as Students, with these differences:

| Item         | Value                                                                           |
| ------------ | ------------------------------------------------------------------------------- |
| URL          | `/heads`, `/heads/:id`                                                          |
| Response key | `head`                                                                          |
| Messages     | `Department head created`, `Department head updated`, `Department head deleted` |
| 404 message  | `Department head not found`                                                     |
| When deleted | If they lead a department, its `head_id` becomes `null`                         |

---

## Departments

### GET /departments

Optional query: `?search=text`.

**200 OK**

```json
[
  {
    "id": 1,
    "name": "Information Technology",
    "head_id": 4,
    "head_name": "Demo Head"
  }
]
```

### POST /departments

**Request body** (`head_id` is optional and must be a user with the `head` role)

```json
{
  "name": "Business",
  "head_id": null
}
```

**201 Created**

```json
{
  "message": "Department created",
  "department": {
    "id": 2,
    "name": "Business",
    "head_id": null,
    "head_name": null
  }
}
```

**Errors**

- 400 `Department name is required`
- 400 `Head must be an existing user with the head role`
- 409 `Department name already exists`

### PUT /departments/:id

Same body as POST. **200 OK** `{ "message": "Department updated", "department": { ... } }`. 404 `Department not found`.

### DELETE /departments/:id

**200 OK** `{ "message": "Department deleted" }`. Users and courses in it are kept and their `department_id` becomes `null`.

---

## Courses

### GET /courses

Optional query: `?search=text` (matches code or name).

**200 OK**

```json
[
  {
    "id": 1,
    "code": "IT101",
    "name": "Mobile App Development",
    "department_id": 1,
    "department_name": "Information Technology",
    "lecturer_id": 2,
    "lecturer_name": "Demo Lecturer"
  }
]
```

### POST /courses

**Request body** (`department_id` and `lecturer_id` are optional)

```json
{
  "code": "IT101",
  "name": "Mobile App Development",
  "department_id": 1,
  "lecturer_id": 2
}
```

**201 Created** `{ "message": "Course created", "course": { ... } }`

**Errors**

- 400 `Course code and name are required`
- 400 `Department does not exist`
- 400 `Lecturer must be an existing user with the lecturer role`
- 409 `Course code already exists`

### PUT /courses/:id

Same body as POST. **200 OK** `{ "message": "Course updated", "course": { ... } }`. 404 `Course not found`.

### DELETE /courses/:id

**200 OK** `{ "message": "Course deleted" }`. Also removes the course's enrollments, attendance, grades and timetable rows.

---

## Enrollments

### GET /enrollments

Optional filters: `?course_id=1` and/or `?student_id=3`.

**200 OK**

```json
[
  {
    "id": 1,
    "student_id": 3,
    "student_name": "Demo Student",
    "student_username": "student1",
    "course_id": 1,
    "course_code": "IT101",
    "course_name": "Mobile App Development"
  }
]
```

### POST /enrollments

**Request body**

```json
{
  "student_id": 3,
  "course_id": 1
}
```

**201 Created** `{ "message": "Student enrolled", "enrollment": { ... } }`

**Errors**

- 400 `Student and course are required`
- 400 `Student does not exist`
- 400 `Course does not exist`
- 409 `Student is already enrolled in this course`

### DELETE /enrollments/:id

**200 OK** `{ "message": "Enrollment removed" }`. 404 `Enrollment not found`.

---

## Timetable

Times use the 24-hour format `HH:MM`. A class is refused if the same room, or the same lecturer, already has a class at an overlapping time on that day.

Each entry looks like this:

```json
{
  "id": 1,
  "course_id": 1,
  "course_code": "IT101",
  "course_name": "Mobile App Development",
  "lecturer_id": 2,
  "lecturer_name": "Demo Lecturer",
  "day": "Monday",
  "start_time": "08:00",
  "end_time": "09:30",
  "room": "A101"
}
```

### GET /timetable

Optional filters: `?course_id=1` and/or `?day=Monday`. Sorted Monday to Sunday, then by start time.

### POST /timetable

**Request body** (`room` is optional)

```json
{
  "course_id": 1,
  "day": "Monday",
  "start_time": "08:00",
  "end_time": "09:30",
  "room": "A101"
}
```

**201 Created** `{ "message": "Class added to the timetable", "timetable": { ... } }`

**Errors**

- 400 `Course, day, start time and end time are required`
- 400 `Course does not exist`
- 400 `Day must be Monday to Sunday`
- 400 `Time must be in the format HH:MM (24-hour), for example 08:00`
- 400 `End time must be after start time`
- 409 `Room A101 is already used by IT101 at that time`
- 409 `This lecturer already teaches IT101 at that time`

### PUT /timetable/:id

Same body as POST. **200 OK** `{ "message": "Timetable updated", "timetable": { ... } }`. 404 `Timetable entry not found`.

### DELETE /timetable/:id

**200 OK** `{ "message": "Timetable entry deleted" }`.

### GET /lecturer/timetable?lecturer_id=2

Classes of the courses this lecturer teaches (same entry shape). 400 `lecturer_id is required`, 404 `Lecturer not found`.

### GET /student/timetable?student_id=3

Classes of the courses this student is enrolled in (same entry shape). 400 `student_id is required`, 404 `Student not found`.

---

## Lecturer

### GET /lecturer/courses?lecturer_id=2

**200 OK**

```json
[
  {
    "id": 1,
    "code": "IT101",
    "name": "Mobile App Development",
    "department_id": 1,
    "department_name": "Information Technology",
    "student_count": 25
  }
]
```

**Errors:** 400 `lecturer_id is required`, 404 `Lecturer not found`.

### GET /attendance?course_id=1&date=2026-11-28

Every enrolled student of the course. `status` is `null` when attendance has not been taken yet.

**200 OK**

```json
[
  {
    "student_id": 3,
    "student_name": "Demo Student",
    "student_username": "student1",
    "status": "present"
  }
]
```

**Errors:** 400 `course_id and date are required`, 400 `Date must be in the format YYYY-MM-DD`, 404 `Course not found`.

### POST /attendance

Saves attendance records for a course. Lecturers can save the whole class at once; a student QR scan sends one record with `status: "present"`. Saving the same course, student and date again updates the existing record. `lecturer_id` is optional; when sent, it must be the lecturer of the course.

**Request body**

```json
{
  "course_id": 1,
  "date": "2026-11-28",
  "lecturer_id": 2,
  "records": [
    { "student_id": 3, "status": "present" },
    { "student_id": 5, "status": "late" }
  ]
}
```

**200 OK** `{ "message": "Attendance saved", "saved": 2 }`

**Errors**

- 400 `course_id and date are required`
- 400 `Date must be in the format YYYY-MM-DD`
- 400 `records must be a non-empty list`
- 400 `Status must be present, absent or late`
- 400 `Student 9 is not enrolled in this course`
- 403 `This course is not taught by this lecturer`
- 404 `Course not found`

### GET /grades?course_id=1

Every enrolled student of the course. Scores are `null` when not entered yet.

**200 OK**

```json
[
  {
    "student_id": 3,
    "student_name": "Demo Student",
    "student_username": "student1",
    "midterm": 30,
    "final": 50,
    "total": 80
  }
]
```

### POST /grades

Saves the whole class at once. `total` is calculated by the server (midterm + final). `lecturer_id` is optional.

**Request body**

```json
{
  "course_id": 1,
  "lecturer_id": 2,
  "records": [{ "student_id": 3, "midterm": 30, "final": 50 }]
}
```

**200 OK** `{ "message": "Grades saved", "saved": 1 }`

**Errors**

- 400 `course_id is required`
- 400 `records must be a non-empty list`
- 400 `Midterm must be a number between 0 and 40`
- 400 `Final must be a number between 0 and 60`
- 400 `Student 9 is not enrolled in this course`
- 403 `This course is not taught by this lecturer`
- 404 `Course not found`

---

## Student

Student endpoints that accept a student ID return 404 when the student does not exist. See each endpoint's query or body shape below.

### Student profile

- Send `Authorization: Bearer <session_token>` with each request.
- `GET /student/profile?student_id=3` returns the student's ID, full name, email, phone, address and profile picture filename. Email is optional and is managed by the Admin.
- `PUT /student/profile` accepts `{ "student_id": 3, "phone": "...", "address": "..." }`.
- `POST /student/change-password` accepts `{ "student_id": 3, "current_password": "...", "new_password": "..." }`. New passwords must contain at least six characters.
- `POST /student/profile-picture?student_id=3` accepts multipart form data with a `profile_picture` image (JPG, PNG or WebP, up to 5 MB). Images are served from `/uploads/<filename>`.

### GET /student/courses?student_id=3

**200 OK**

```json
[
  {
    "id": 1,
    "code": "IT101",
    "name": "Mobile App Development",
    "department_id": 1,
    "department_name": "Information Technology",
    "lecturer_id": 2,
    "lecturer_name": "Demo Lecturer"
  }
]
```

### GET /student/attendance?student_id=3

One summary per enrolled course. Add `&course_id=1` to also get the day-by-day `records` (newest first).

**200 OK**

```json
[
  {
    "course_id": 1,
    "course_code": "IT101",
    "course_name": "Mobile App Development",
    "present": 8,
    "late": 1,
    "absent": 1,
    "total": 10,
    "percentage": 90,
    "low_attendance": false,
    "records": [{ "date": "2026-11-28", "status": "present" }]
  }
]
```

`percentage` is `(present + late) / total x 100`, or `null` if no attendance exists yet. `low_attendance` is `true` below 75%.

### GET /student/grades?student_id=3

**200 OK**

```json
{
  "gpa": 3.5,
  "courses": [
    {
      "course_id": 1,
      "course_code": "IT101",
      "course_name": "Mobile App Development",
      "midterm": 30,
      "final": 50,
      "total": 80,
      "letter": "B",
      "points": 3
    }
  ]
}
```

Courses without grades have `letter` and `points` equal to `null` and are left out of the GPA. `gpa` is `null` if there are no grades yet.

---

## Dashboard

### GET /dashboard?department_id=1 (Department Head)

**200 OK**

```json
{
  "scope": "department",
  "department": { "id": 1, "name": "Information Technology" },
  "totals": {
    "students": 25,
    "lecturers": 4,
    "courses": 6,
    "enrollments": 120
  },
  "average_attendance": 88.5,
  "average_grade": 76.2,
  "low_attendance_students": 3,
  "courses": [
    {
      "id": 1,
      "code": "IT101",
      "name": "Mobile App Development",
      "department_name": "Information Technology",
      "lecturer_name": "Demo Lecturer",
      "student_count": 25,
      "attendance_percentage": 90.4,
      "average_grade": 78.1
    }
  ]
}
```

### GET /dashboard (Admin, whole university)

Same shape, with `"scope": "university"`, `"department": null`, `totals.departments`, and an extra `departments` list:

```json
{
  "departments": [
    {
      "id": 1,
      "name": "Information Technology",
      "head_name": "Demo Head",
      "students": 25,
      "lecturers": 4,
      "courses": 6
    }
  ]
}
```

Averages and percentages are `null` when there is no attendance or grade data yet.
**Error:** 404 `Department not found`.

---

## Rules

- Midterm is out of 40, final is out of 60, and total = midterm + final (out of 100).
- Letter grades: A 85+ (4.0), B 70+ (3.0), C 55+ (2.0), D 40+ (1.0), F below 40 (0.0).
- GPA is the average of the grade points (all courses have equal weight).
- Passwords must have at least 6 characters and are stored as bcrypt hashes.
- A username is unique across all roles.

## Demo accounts (for testing only)

| Username  | Password    | Role     |
| --------- | ----------- | -------- |
| admin     | admin123    | admin    |
| lecturer1 | lecturer123 | lecturer |
| student1  | student123  | student  |
| head1     | head123     | head     |
