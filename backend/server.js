const express = require("express");
const cors = require("cors");
const bcrypt = require("bcryptjs");
const crypto = require("crypto");
const fs = require("fs");
const path = require("path");
const multer = require("multer");
const db = require("./database");

const app = express();
const PORT = Number(process.env.PORT) || 3000;
const sessions = new Map();
const SESSION_TTL_MS = 8 * 60 * 60 * 1000;

app.use(cors());
app.use(express.json());

const profilePicturesDirectory = path.join(__dirname, "uploads");
fs.mkdirSync(profilePicturesDirectory, { recursive: true });

const profilePictureExtensions = {
  "image/jpeg": ".jpg",
  "image/png": ".png",
  "image/webp": ".webp",
};

const profilePictureUpload = multer({
  storage: multer.diskStorage({
    destination: profilePicturesDirectory,
    filename: (_req, file, callback) => {
      callback(
        null,
        `${crypto.randomUUID()}${profilePictureExtensions[file.mimetype]}`,
      );
    },
  }),
  limits: { fileSize: 5 * 1024 * 1024 },
  fileFilter: (_req, file, callback) => {
    if (!profilePictureExtensions[file.mimetype]) {
      return callback(new Error("Upload a JPG, PNG or WebP image"));
    }
    callback(null, true);
  },
});

app.use("/uploads", express.static(profilePicturesDirectory));

// ---------- Test route ----------
app.get("/", (req, res) => {
  res.json({ message: "Hello from UMS API" });
});

// ---------- POST /login ----------
app.post("/login", (req, res) => {
  const { username, password } = req.body;

  if (!username || !password) {
    return res
      .status(400)
      .json({ message: "Username and password are required" });
  }

  const user = db
    .prepare("SELECT * FROM users WHERE username = ?")
    .get(username);

  if (!user || !bcrypt.compareSync(password, user.password_hash)) {
    return res.status(401).json({ message: "Invalid username or password" });
  }

  const now = Date.now();
  for (const [token, session] of sessions) {
    if (session.expiresAt <= now) sessions.delete(token);
  }
  const sessionToken = crypto.randomBytes(32).toString("hex");
  sessions.set(sessionToken, {
    userId: user.id,
    role: user.role,
    expiresAt: now + SESSION_TTL_MS,
  });

  res.json({
    message: "Login successful",
    user: {
      id: user.id,
      name: user.name,
      username: user.username,
      role: user.role,
      department_id: user.department_id,
      session_token: sessionToken,
    },
  });
});

// ---------- Students ----------

// Helper: get one student (with department name) or undefined
function getStudent(id) {
  return db
    .prepare(
      `SELECT u.id, u.name, u.username, u.department_id, d.name AS department_name,
              u.email, u.phone, u.address, u.profile_picture
       FROM users u
       LEFT JOIN departments d ON u.department_id = d.id
       WHERE u.id = ? AND u.role = 'student'`,
    )
    .get(id);
}

function requireStudentSession(req, res, studentId) {
  const authorization = req.get("authorization") || "";
  const match = /^Bearer ([a-f0-9]{64})$/.exec(authorization);
  const session = match ? sessions.get(match[1]) : null;
  if (!session || session.expiresAt <= Date.now()) {
    if (match) sessions.delete(match[1]);
    res.status(401).json({ message: "Please sign in again." });
    return false;
  }
  if (session.role !== "student" || session.userId !== studentId) {
    res.status(403).json({ message: "You can only access your own profile." });
    return false;
  }
  return true;
}

// ---------- Student profile ----------
app.get("/student/profile", (req, res) => {
  const studentId = Number(req.query.student_id);
  if (!requireStudentSession(req, res, studentId)) return;
  const student = getStudent(studentId);
  if (!student) {
    return res.status(404).json({ message: "Student not found" });
  }
  res.json(student);
});

app.put("/student/profile", (req, res) => {
  const studentId = Number(req.body.student_id);
  if (!requireStudentSession(req, res, studentId)) return;
  const student = getStudent(studentId);
  if (!student) {
    return res.status(404).json({ message: "Student not found" });
  }

  const { phone, address } = req.body;
  if (typeof phone !== "string" || typeof address !== "string") {
    return res.status(400).json({ message: "Phone and address are required" });
  }
  if (phone.length > 100 || address.length > 1000) {
    return res.status(400).json({ message: "Phone or address is too long" });
  }

  db.prepare("UPDATE users SET phone = ?, address = ? WHERE id = ?").run(
    phone.trim(),
    address.trim(),
    studentId,
  );
  res.json({ message: "Profile updated", profile: getStudent(studentId) });
});

app.post("/student/change-password", (req, res) => {
  const studentId = Number(req.body.student_id);
  if (!requireStudentSession(req, res, studentId)) return;
  const student = getStudent(studentId);
  if (!student) {
    return res.status(404).json({ message: "Student not found" });
  }

  const { current_password, new_password } = req.body;
  if (typeof current_password !== "string" || typeof new_password !== "string") {
    return res
      .status(400)
      .json({ message: "Current password and new password are required" });
  }
  if (new_password.length < 6) {
    return res
      .status(400)
      .json({ message: "Password must be at least 6 characters" });
  }

  const passwordHash = db
    .prepare("SELECT password_hash FROM users WHERE id = ?")
    .get(studentId).password_hash;
  if (!bcrypt.compareSync(current_password, passwordHash)) {
    return res.status(401).json({ message: "Current password is incorrect" });
  }

  db.prepare("UPDATE users SET password_hash = ? WHERE id = ?").run(
    bcrypt.hashSync(new_password, 10),
    studentId,
  );
  res.json({ message: "Password changed" });
});

app.post("/student/profile-picture", (req, res) => {
  const studentId = Number(req.query.student_id);
  if (!requireStudentSession(req, res, studentId)) return;
  const student = getStudent(studentId);
  if (!student) {
    return res.status(404).json({ message: "Student not found" });
  }

  profilePictureUpload.single("profile_picture")(req, res, (error) => {
    if (error) {
      const status = error.code === "LIMIT_FILE_SIZE" ? 413 : 400;
      return res.status(status).json({ message: error.message });
    }
    if (!req.file) {
      return res.status(400).json({ message: "Profile picture is required" });
    }

    db.prepare("UPDATE users SET profile_picture = ? WHERE id = ?").run(
      req.file.filename,
      studentId,
    );
    if (student.profile_picture) {
      const previous = path.join(
        profilePicturesDirectory,
        path.basename(student.profile_picture),
      );
      fs.unlink(previous, (unlinkError) => {
        if (unlinkError && unlinkError.code !== "ENOENT") {
          console.error("Could not remove previous profile picture:", unlinkError);
        }
      });
    }
    res.json({
      message: "Profile picture updated",
      profile_picture: req.file.filename,
    });
  });
});

// GET /students  (optional: ?search=text)
app.get("/students", (req, res) => {
  const search = `%${(req.query.search || "").trim()}%`;
  const students = db
    .prepare(
      `SELECT u.id, u.name, u.username, u.department_id, d.name AS department_name,
              u.email
       FROM users u
       LEFT JOIN departments d ON u.department_id = d.id
       WHERE u.role = 'student' AND (u.name LIKE ? OR u.username LIKE ?)
       ORDER BY u.name`,
    )
    .all(search, search);
  res.json(students);
});

// POST /students
app.post("/students", (req, res) => {
  const { name, username, password, department_id, email } = req.body;

  if (!name || !username || !password) {
    return res
      .status(400)
      .json({ message: "Name, username and password are required" });
  }
  if (password.length < 6) {
    return res
      .status(400)
      .json({ message: "Password must be at least 6 characters" });
  }
  if (
    email &&
    (typeof email !== "string" ||
      !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim()))
  ) {
    return res.status(400).json({ message: "Email address is invalid" });
  }
  if (db.prepare("SELECT id FROM users WHERE username = ?").get(username)) {
    return res.status(409).json({ message: "Username already exists" });
  }
  if (
    department_id &&
    !db.prepare("SELECT id FROM departments WHERE id = ?").get(department_id)
  ) {
    return res.status(400).json({ message: "Department does not exist" });
  }

  const hash = bcrypt.hashSync(password, 10);
  const result = db
    .prepare(
      `INSERT INTO users
         (name, username, password_hash, role, department_id, email)
       VALUES (?, ?, ?, 'student', ?, ?)`,
    )
    .run(
      name.trim(),
      username.trim(),
      hash,
      department_id || null,
      email?.trim() || null,
    );

  res.status(201).json({
    message: "Student created",
    student: getStudent(result.lastInsertRowid),
  });
});

// PUT /students/:id  (password is optional; leave it out to keep the old one)
app.put("/students/:id", (req, res) => {
  const id = Number(req.params.id);
  const existing = getStudent(id);
  if (!existing) {
    return res.status(404).json({ message: "Student not found" });
  }

  const { name, username, password, department_id, email } = req.body;

  if (!name || !username) {
    return res.status(400).json({ message: "Name and username are required" });
  }
  if (password && password.length < 6) {
    return res
      .status(400)
      .json({ message: "Password must be at least 6 characters" });
  }
  if (
    email &&
    (typeof email !== "string" ||
      !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim()))
  ) {
    return res.status(400).json({ message: "Email address is invalid" });
  }
  if (
    db
      .prepare("SELECT id FROM users WHERE username = ? AND id != ?")
      .get(username, id)
  ) {
    return res.status(409).json({ message: "Username already exists" });
  }
  if (
    department_id &&
    !db.prepare("SELECT id FROM departments WHERE id = ?").get(department_id)
  ) {
    return res.status(400).json({ message: "Department does not exist" });
  }

  db.prepare(
    `UPDATE users SET name = ?, username = ?, department_id = ?, email = ?
     WHERE id = ?`,
  ).run(
    name.trim(),
    username.trim(),
    department_id || null,
    email === undefined ? existing.email : email?.trim() || null,
    id,
  );

  if (password) {
    db.prepare("UPDATE users SET password_hash = ? WHERE id = ?").run(
      bcrypt.hashSync(password, 10),
      id,
    );
  }

  res.json({ message: "Student updated", student: getStudent(id) });
});

// DELETE /students/:id
app.delete("/students/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!getStudent(id)) {
    return res.status(404).json({ message: "Student not found" });
  }
  db.prepare("DELETE FROM users WHERE id = ?").run(id);
  res.json({ message: "Student deleted" });
});

// ---------- Lecturers ----------

// Helper: get one lecturer (with department name) or undefined
function getLecturer(id) {
  return db
    .prepare(
      `SELECT u.id, u.name, u.username, u.department_id, d.name AS department_name
       FROM users u
       LEFT JOIN departments d ON u.department_id = d.id
       WHERE u.id = ? AND u.role = 'lecturer'`,
    )
    .get(id);
}

// GET /lecturers  (optional: ?search=text)
app.get("/lecturers", (req, res) => {
  const search = `%${(req.query.search || "").trim()}%`;
  const lecturers = db
    .prepare(
      `SELECT u.id, u.name, u.username, u.department_id, d.name AS department_name
       FROM users u
       LEFT JOIN departments d ON u.department_id = d.id
       WHERE u.role = 'lecturer' AND (u.name LIKE ? OR u.username LIKE ?)
       ORDER BY u.name`,
    )
    .all(search, search);
  res.json(lecturers);
});

// POST /lecturers
app.post("/lecturers", (req, res) => {
  const { name, username, password, department_id } = req.body;

  if (!name || !username || !password) {
    return res
      .status(400)
      .json({ message: "Name, username and password are required" });
  }
  if (password.length < 6) {
    return res
      .status(400)
      .json({ message: "Password must be at least 6 characters" });
  }
  if (db.prepare("SELECT id FROM users WHERE username = ?").get(username)) {
    return res.status(409).json({ message: "Username already exists" });
  }
  if (
    department_id &&
    !db.prepare("SELECT id FROM departments WHERE id = ?").get(department_id)
  ) {
    return res.status(400).json({ message: "Department does not exist" });
  }

  const hash = bcrypt.hashSync(password, 10);
  const result = db
    .prepare(
      `INSERT INTO users (name, username, password_hash, role, department_id)
       VALUES (?, ?, ?, 'lecturer', ?)`,
    )
    .run(name.trim(), username.trim(), hash, department_id || null);

  res.status(201).json({
    message: "Lecturer created",
    lecturer: getLecturer(result.lastInsertRowid),
  });
});

// PUT /lecturers/:id  (password is optional; leave it out to keep the old one)
app.put("/lecturers/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!getLecturer(id)) {
    return res.status(404).json({ message: "Lecturer not found" });
  }

  const { name, username, password, department_id } = req.body;

  if (!name || !username) {
    return res.status(400).json({ message: "Name and username are required" });
  }
  if (password && password.length < 6) {
    return res
      .status(400)
      .json({ message: "Password must be at least 6 characters" });
  }
  if (
    db
      .prepare("SELECT id FROM users WHERE username = ? AND id != ?")
      .get(username, id)
  ) {
    return res.status(409).json({ message: "Username already exists" });
  }
  if (
    department_id &&
    !db.prepare("SELECT id FROM departments WHERE id = ?").get(department_id)
  ) {
    return res.status(400).json({ message: "Department does not exist" });
  }

  db.prepare(
    "UPDATE users SET name = ?, username = ?, department_id = ? WHERE id = ?",
  ).run(name.trim(), username.trim(), department_id || null, id);

  if (password) {
    db.prepare("UPDATE users SET password_hash = ? WHERE id = ?").run(
      bcrypt.hashSync(password, 10),
      id,
    );
  }

  res.json({ message: "Lecturer updated", lecturer: getLecturer(id) });
});

// DELETE /lecturers/:id
// Courses taught by this lecturer are kept; their lecturer_id becomes empty.
app.delete("/lecturers/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!getLecturer(id)) {
    return res.status(404).json({ message: "Lecturer not found" });
  }
  db.prepare("DELETE FROM users WHERE id = ?").run(id);
  res.json({ message: "Lecturer deleted" });
});

// ---------- Department Heads ----------

// Helper: get one head (with department name) or undefined
function getHead(id) {
  return db
    .prepare(
      `SELECT u.id, u.name, u.username, u.department_id, d.name AS department_name
       FROM users u
       LEFT JOIN departments d ON u.department_id = d.id
       WHERE u.id = ? AND u.role = 'head'`,
    )
    .get(id);
}

// GET /heads  (optional: ?search=text)
app.get("/heads", (req, res) => {
  const search = `%${(req.query.search || "").trim()}%`;
  const heads = db
    .prepare(
      `SELECT u.id, u.name, u.username, u.department_id, d.name AS department_name
       FROM users u
       LEFT JOIN departments d ON u.department_id = d.id
       WHERE u.role = 'head' AND (u.name LIKE ? OR u.username LIKE ?)
       ORDER BY u.name`,
    )
    .all(search, search);
  res.json(heads);
});

// POST /heads
app.post("/heads", (req, res) => {
  const { name, username, password, department_id } = req.body;

  if (!name || !username || !password) {
    return res
      .status(400)
      .json({ message: "Name, username and password are required" });
  }
  if (password.length < 6) {
    return res
      .status(400)
      .json({ message: "Password must be at least 6 characters" });
  }
  if (db.prepare("SELECT id FROM users WHERE username = ?").get(username)) {
    return res.status(409).json({ message: "Username already exists" });
  }
  if (
    department_id &&
    !db.prepare("SELECT id FROM departments WHERE id = ?").get(department_id)
  ) {
    return res.status(400).json({ message: "Department does not exist" });
  }

  const hash = bcrypt.hashSync(password, 10);
  const result = db
    .prepare(
      `INSERT INTO users (name, username, password_hash, role, department_id)
       VALUES (?, ?, ?, 'head', ?)`,
    )
    .run(name.trim(), username.trim(), hash, department_id || null);

  res.status(201).json({
    message: "Department head created",
    head: getHead(result.lastInsertRowid),
  });
});

// PUT /heads/:id  (password is optional; leave it out to keep the old one)
app.put("/heads/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!getHead(id)) {
    return res.status(404).json({ message: "Department head not found" });
  }

  const { name, username, password, department_id } = req.body;

  if (!name || !username) {
    return res.status(400).json({ message: "Name and username are required" });
  }
  if (password && password.length < 6) {
    return res
      .status(400)
      .json({ message: "Password must be at least 6 characters" });
  }
  if (
    db
      .prepare("SELECT id FROM users WHERE username = ? AND id != ?")
      .get(username, id)
  ) {
    return res.status(409).json({ message: "Username already exists" });
  }
  if (
    department_id &&
    !db.prepare("SELECT id FROM departments WHERE id = ?").get(department_id)
  ) {
    return res.status(400).json({ message: "Department does not exist" });
  }

  db.prepare(
    "UPDATE users SET name = ?, username = ?, department_id = ? WHERE id = ?",
  ).run(name.trim(), username.trim(), department_id || null, id);

  if (password) {
    db.prepare("UPDATE users SET password_hash = ? WHERE id = ?").run(
      bcrypt.hashSync(password, 10),
      id,
    );
  }

  res.json({ message: "Department head updated", head: getHead(id) });
});

// DELETE /heads/:id
// If this user is the head of a department, that department's head_id becomes empty.
app.delete("/heads/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!getHead(id)) {
    return res.status(404).json({ message: "Department head not found" });
  }
  db.prepare("DELETE FROM users WHERE id = ?").run(id);
  res.json({ message: "Department head deleted" });
});

// ---------- Departments ----------

// Helper: get one department (with the head's name) or undefined
function getDepartment(id) {
  return db
    .prepare(
      `SELECT d.id, d.name, d.head_id, h.name AS head_name
       FROM departments d
       LEFT JOIN users h ON d.head_id = h.id
       WHERE d.id = ?`,
    )
    .get(id);
}

// GET /departments  (optional: ?search=text)
app.get("/departments", (req, res) => {
  const search = `%${(req.query.search || "").trim()}%`;
  const departments = db
    .prepare(
      `SELECT d.id, d.name, d.head_id, h.name AS head_name
       FROM departments d
       LEFT JOIN users h ON d.head_id = h.id
       WHERE d.name LIKE ?
       ORDER BY d.name`,
    )
    .all(search);
  res.json(departments);
});

// POST /departments
app.post("/departments", (req, res) => {
  const { name, head_id } = req.body;

  if (!name || !name.trim()) {
    return res.status(400).json({ message: "Department name is required" });
  }
  if (
    db.prepare("SELECT id FROM departments WHERE name = ?").get(name.trim())
  ) {
    return res.status(409).json({ message: "Department name already exists" });
  }
  if (
    head_id &&
    !db
      .prepare("SELECT id FROM users WHERE id = ? AND role = 'head'")
      .get(head_id)
  ) {
    return res
      .status(400)
      .json({ message: "Head must be an existing user with the head role" });
  }

  const result = db
    .prepare("INSERT INTO departments (name, head_id) VALUES (?, ?)")
    .run(name.trim(), head_id || null);

  res.status(201).json({
    message: "Department created",
    department: getDepartment(result.lastInsertRowid),
  });
});

// PUT /departments/:id
app.put("/departments/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!getDepartment(id)) {
    return res.status(404).json({ message: "Department not found" });
  }

  const { name, head_id } = req.body;

  if (!name || !name.trim()) {
    return res.status(400).json({ message: "Department name is required" });
  }
  if (
    db
      .prepare("SELECT id FROM departments WHERE name = ? AND id != ?")
      .get(name.trim(), id)
  ) {
    return res.status(409).json({ message: "Department name already exists" });
  }
  if (
    head_id &&
    !db
      .prepare("SELECT id FROM users WHERE id = ? AND role = 'head'")
      .get(head_id)
  ) {
    return res
      .status(400)
      .json({ message: "Head must be an existing user with the head role" });
  }

  db.prepare("UPDATE departments SET name = ?, head_id = ? WHERE id = ?").run(
    name.trim(),
    head_id || null,
    id,
  );

  res.json({ message: "Department updated", department: getDepartment(id) });
});

// DELETE /departments/:id
// Users and courses in this department are kept; their department_id becomes empty.
app.delete("/departments/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!getDepartment(id)) {
    return res.status(404).json({ message: "Department not found" });
  }
  db.prepare("DELETE FROM departments WHERE id = ?").run(id);
  res.json({ message: "Department deleted" });
});

// ---------- Courses ----------

// Helper: get one course (with department and lecturer names) or undefined
function getCourse(id) {
  return db
    .prepare(
      `SELECT c.id, c.code, c.name, c.department_id, d.name AS department_name,
              c.lecturer_id, l.name AS lecturer_name
       FROM courses c
       LEFT JOIN departments d ON c.department_id = d.id
       LEFT JOIN users l ON c.lecturer_id = l.id
       WHERE c.id = ?`,
    )
    .get(id);
}

// GET /courses  (optional: ?search=text)
app.get("/courses", (req, res) => {
  const search = `%${(req.query.search || "").trim()}%`;
  const courses = db
    .prepare(
      `SELECT c.id, c.code, c.name, c.department_id, d.name AS department_name,
              c.lecturer_id, l.name AS lecturer_name
       FROM courses c
       LEFT JOIN departments d ON c.department_id = d.id
       LEFT JOIN users l ON c.lecturer_id = l.id
       WHERE c.code LIKE ? OR c.name LIKE ?
       ORDER BY c.code`,
    )
    .all(search, search);
  res.json(courses);
});

// POST /courses
app.post("/courses", (req, res) => {
  const { code, name, department_id, lecturer_id } = req.body;

  if (!code || !code.trim() || !name || !name.trim()) {
    return res
      .status(400)
      .json({ message: "Course code and name are required" });
  }
  if (db.prepare("SELECT id FROM courses WHERE code = ?").get(code.trim())) {
    return res.status(409).json({ message: "Course code already exists" });
  }
  if (
    department_id &&
    !db.prepare("SELECT id FROM departments WHERE id = ?").get(department_id)
  ) {
    return res.status(400).json({ message: "Department does not exist" });
  }
  if (
    lecturer_id &&
    !db
      .prepare("SELECT id FROM users WHERE id = ? AND role = 'lecturer'")
      .get(lecturer_id)
  ) {
    return res.status(400).json({
      message: "Lecturer must be an existing user with the lecturer role",
    });
  }

  const result = db
    .prepare(
      "INSERT INTO courses (code, name, department_id, lecturer_id) VALUES (?, ?, ?, ?)",
    )
    .run(code.trim(), name.trim(), department_id || null, lecturer_id || null);

  res.status(201).json({
    message: "Course created",
    course: getCourse(result.lastInsertRowid),
  });
});

// PUT /courses/:id
app.put("/courses/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!getCourse(id)) {
    return res.status(404).json({ message: "Course not found" });
  }

  const { code, name, department_id, lecturer_id } = req.body;

  if (!code || !code.trim() || !name || !name.trim()) {
    return res
      .status(400)
      .json({ message: "Course code and name are required" });
  }
  if (
    db
      .prepare("SELECT id FROM courses WHERE code = ? AND id != ?")
      .get(code.trim(), id)
  ) {
    return res.status(409).json({ message: "Course code already exists" });
  }
  if (
    department_id &&
    !db.prepare("SELECT id FROM departments WHERE id = ?").get(department_id)
  ) {
    return res.status(400).json({ message: "Department does not exist" });
  }
  if (
    lecturer_id &&
    !db
      .prepare("SELECT id FROM users WHERE id = ? AND role = 'lecturer'")
      .get(lecturer_id)
  ) {
    return res.status(400).json({
      message: "Lecturer must be an existing user with the lecturer role",
    });
  }

  db.prepare(
    "UPDATE courses SET code = ?, name = ?, department_id = ?, lecturer_id = ? WHERE id = ?",
  ).run(
    code.trim(),
    name.trim(),
    department_id || null,
    lecturer_id || null,
    id,
  );

  res.json({ message: "Course updated", course: getCourse(id) });
});

// DELETE /courses/:id
// Also removes this course's enrollments, attendance, grades and timetable rows.
app.delete("/courses/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!getCourse(id)) {
    return res.status(404).json({ message: "Course not found" });
  }
  db.prepare("DELETE FROM courses WHERE id = ?").run(id);
  res.json({ message: "Course deleted" });
});

// ---------- Enrollments ----------

// Helper: get one enrollment (with student and course info) or undefined
function getEnrollment(id) {
  return db
    .prepare(
      `SELECT e.id, e.student_id, s.name AS student_name, s.username AS student_username,
              e.course_id, c.code AS course_code, c.name AS course_name
       FROM enrollments e
       JOIN users s ON e.student_id = s.id
       JOIN courses c ON e.course_id = c.id
       WHERE e.id = ?`,
    )
    .get(id);
}

// GET /enrollments  (optional filters: ?course_id=1  and/or  ?student_id=3)
app.get("/enrollments", (req, res) => {
  const conditions = [];
  const params = [];

  if (req.query.course_id) {
    conditions.push("e.course_id = ?");
    params.push(Number(req.query.course_id));
  }
  if (req.query.student_id) {
    conditions.push("e.student_id = ?");
    params.push(Number(req.query.student_id));
  }

  const where = conditions.length ? `WHERE ${conditions.join(" AND ")}` : "";

  const enrollments = db
    .prepare(
      `SELECT e.id, e.student_id, s.name AS student_name, s.username AS student_username,
              e.course_id, c.code AS course_code, c.name AS course_name
       FROM enrollments e
       JOIN users s ON e.student_id = s.id
       JOIN courses c ON e.course_id = c.id
       ${where}
       ORDER BY c.code, s.name`,
    )
    .all(...params);

  res.json(enrollments);
});

// POST /enrollments  (body: student_id, course_id)
app.post("/enrollments", (req, res) => {
  const { student_id, course_id } = req.body;

  if (!student_id || !course_id) {
    return res.status(400).json({ message: "Student and course are required" });
  }
  if (!getStudent(student_id)) {
    return res.status(400).json({ message: "Student does not exist" });
  }
  if (!getCourse(course_id)) {
    return res.status(400).json({ message: "Course does not exist" });
  }
  if (
    db
      .prepare(
        "SELECT id FROM enrollments WHERE student_id = ? AND course_id = ?",
      )
      .get(student_id, course_id)
  ) {
    return res
      .status(409)
      .json({ message: "Student is already enrolled in this course" });
  }

  const result = db
    .prepare("INSERT INTO enrollments (student_id, course_id) VALUES (?, ?)")
    .run(student_id, course_id);

  res.status(201).json({
    message: "Student enrolled",
    enrollment: getEnrollment(result.lastInsertRowid),
  });
});

// DELETE /enrollments/:id
app.delete("/enrollments/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!getEnrollment(id)) {
    return res.status(404).json({ message: "Enrollment not found" });
  }
  db.prepare("DELETE FROM enrollments WHERE id = ?").run(id);
  res.json({ message: "Enrollment removed" });
});

// ---------- Lecturer: my courses ----------

// GET /lecturer/courses?lecturer_id=2  (courses taught by this lecturer, with student count)
app.get("/lecturer/courses", (req, res) => {
  const lecturerId = Number(req.query.lecturer_id);
  if (!lecturerId) {
    return res.status(400).json({ message: "lecturer_id is required" });
  }
  if (!getLecturer(lecturerId)) {
    return res.status(404).json({ message: "Lecturer not found" });
  }

  const courses = db
    .prepare(
      `SELECT c.id, c.code, c.name, c.department_id, d.name AS department_name,
              (SELECT COUNT(*) FROM enrollments e WHERE e.course_id = c.id) AS student_count
       FROM courses c
       LEFT JOIN departments d ON c.department_id = d.id
       WHERE c.lecturer_id = ?
       ORDER BY c.code`,
    )
    .all(lecturerId);

  res.json(courses);
});

// ---------- Attendance ----------

const ATTENDANCE_STATUSES = ["present", "absent", "late"];

// Helper: is this a real date written as YYYY-MM-DD ?
function isValidDate(value) {
  if (typeof value !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(value))
    return false;
  const d = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === value;
}

// GET /attendance?course_id=1&date=2026-11-28
// Every enrolled student of the course, with the saved status (null = not taken yet)
app.get("/attendance", (req, res) => {
  const courseId = Number(req.query.course_id);
  const date = req.query.date;

  if (!courseId || !date) {
    return res.status(400).json({ message: "course_id and date are required" });
  }
  if (!isValidDate(date)) {
    return res
      .status(400)
      .json({ message: "Date must be in the format YYYY-MM-DD" });
  }
  if (!getCourse(courseId)) {
    return res.status(404).json({ message: "Course not found" });
  }

  const rows = db
    .prepare(
      `SELECT s.id AS student_id, s.name AS student_name, s.username AS student_username,
              a.status
       FROM enrollments e
       JOIN users s ON e.student_id = s.id
       LEFT JOIN attendance a
         ON a.student_id = s.id AND a.course_id = e.course_id AND a.date = ?
       WHERE e.course_id = ?
       ORDER BY s.name`,
    )
    .all(date, courseId);

  res.json(rows);
});

// POST /attendance
// Body: { course_id, date, lecturer_id (optional), records: [{ student_id, status }] }
// Saving the same course + date again updates the old records.
app.post("/attendance", (req, res) => {
  const { course_id, date, lecturer_id, records } = req.body;

  if (!course_id || !date) {
    return res.status(400).json({ message: "course_id and date are required" });
  }
  if (!isValidDate(date)) {
    return res
      .status(400)
      .json({ message: "Date must be in the format YYYY-MM-DD" });
  }
  const course = getCourse(course_id);
  if (!course) {
    return res.status(404).json({ message: "Course not found" });
  }
  if (lecturer_id && course.lecturer_id !== Number(lecturer_id)) {
    return res
      .status(403)
      .json({ message: "This course is not taught by this lecturer" });
  }
  if (!Array.isArray(records) || records.length === 0) {
    return res
      .status(400)
      .json({ message: "records must be a non-empty list" });
  }

  const enrolled = new Set(
    db
      .prepare("SELECT student_id FROM enrollments WHERE course_id = ?")
      .all(course_id)
      .map((row) => row.student_id),
  );

  for (const record of records) {
    if (!ATTENDANCE_STATUSES.includes(record.status)) {
      return res
        .status(400)
        .json({ message: "Status must be present, absent or late" });
    }
    if (!enrolled.has(Number(record.student_id))) {
      return res.status(400).json({
        message: `Student ${record.student_id} is not enrolled in this course`,
      });
    }
  }

  const save = db.prepare(
    `INSERT INTO attendance (course_id, student_id, date, status)
     VALUES (?, ?, ?, ?)
     ON CONFLICT (course_id, student_id, date) DO UPDATE SET status = excluded.status`,
  );
  const saveAll = db.transaction((list) => {
    for (const record of list) {
      save.run(course_id, Number(record.student_id), date, record.status);
    }
  });
  saveAll(records);

  res.json({ message: "Attendance saved", saved: records.length });
});

// ---------- Grades ----------

// Score limits: midterm out of 40, final out of 60, total = midterm + final (out of 100).
// Change these two numbers if your teacher uses a different split.
const MIDTERM_MAX = 40;
const FINAL_MAX = 60;

// Helper: is this a number between 0 and max ?
function isScore(value, max) {
  if (value === null || value === undefined || value === "") return false;
  const n = Number(value);
  return Number.isFinite(n) && n >= 0 && n <= max;
}

// GET /grades?course_id=1
// Every enrolled student of the course, with saved scores (null = not entered yet)
app.get("/grades", (req, res) => {
  const courseId = Number(req.query.course_id);
  if (!courseId) {
    return res.status(400).json({ message: "course_id is required" });
  }
  if (!getCourse(courseId)) {
    return res.status(404).json({ message: "Course not found" });
  }

  const rows = db
    .prepare(
      `SELECT s.id AS student_id, s.name AS student_name, s.username AS student_username,
              g.midterm, g.final, g.total
       FROM enrollments e
       JOIN users s ON e.student_id = s.id
       LEFT JOIN grades g ON g.student_id = s.id AND g.course_id = e.course_id
       WHERE e.course_id = ?
       ORDER BY s.name`,
    )
    .all(courseId);

  res.json(rows);
});

// POST /grades
// Body: { course_id, lecturer_id (optional), records: [{ student_id, midterm, final }] }
// Saving again for the same student and course updates the old scores.
app.post("/grades", (req, res) => {
  const { course_id, lecturer_id, records } = req.body;

  if (!course_id) {
    return res.status(400).json({ message: "course_id is required" });
  }
  const course = getCourse(course_id);
  if (!course) {
    return res.status(404).json({ message: "Course not found" });
  }
  if (lecturer_id && course.lecturer_id !== Number(lecturer_id)) {
    return res
      .status(403)
      .json({ message: "This course is not taught by this lecturer" });
  }
  if (!Array.isArray(records) || records.length === 0) {
    return res
      .status(400)
      .json({ message: "records must be a non-empty list" });
  }

  const enrolled = new Set(
    db
      .prepare("SELECT student_id FROM enrollments WHERE course_id = ?")
      .all(course_id)
      .map((row) => row.student_id),
  );

  for (const record of records) {
    if (!enrolled.has(Number(record.student_id))) {
      return res.status(400).json({
        message: `Student ${record.student_id} is not enrolled in this course`,
      });
    }
    if (!isScore(record.midterm, MIDTERM_MAX)) {
      return res.status(400).json({
        message: `Midterm must be a number between 0 and ${MIDTERM_MAX}`,
      });
    }
    if (!isScore(record.final, FINAL_MAX)) {
      return res
        .status(400)
        .json({ message: `Final must be a number between 0 and ${FINAL_MAX}` });
    }
  }

  const save = db.prepare(
    `INSERT INTO grades (course_id, student_id, midterm, final, total)
     VALUES (?, ?, ?, ?, ?)
     ON CONFLICT (course_id, student_id) DO UPDATE SET
       midterm = excluded.midterm, final = excluded.final, total = excluded.total`,
  );
  const saveAll = db.transaction((list) => {
    for (const record of list) {
      const midterm = Number(record.midterm);
      const final = Number(record.final);
      save.run(
        course_id,
        Number(record.student_id),
        midterm,
        final,
        midterm + final,
      );
    }
  });
  saveAll(records);

  res.json({ message: "Grades saved", saved: records.length });
});

// ---------- Student: my courses, attendance and grades ----------

// A student is "low attendance" when the percentage is below this number.
const ATTENDANCE_WARNING = 75;

// Helper: turn a total score (0-100) into a letter and grade points (4.0 scale).
// Change these limits if your teacher uses a different scale.
function gradeInfo(total) {
  if (total >= 85) return { letter: "A", points: 4.0 };
  if (total >= 70) return { letter: "B", points: 3.0 };
  if (total >= 55) return { letter: "C", points: 2.0 };
  if (total >= 40) return { letter: "D", points: 1.0 };
  return { letter: "F", points: 0.0 };
}

// Helper: read student_id from the query, or send an error and return null
function requireStudent(req, res) {
  const studentId = Number(req.query.student_id);
  if (!studentId) {
    res.status(400).json({ message: "student_id is required" });
    return null;
  }
  if (!getStudent(studentId)) {
    res.status(404).json({ message: "Student not found" });
    return null;
  }
  return studentId;
}

// GET /student/courses?student_id=3  (courses this student is enrolled in)
app.get("/student/courses", (req, res) => {
  const studentId = requireStudent(req, res);
  if (!studentId) return;

  const courses = db
    .prepare(
      `SELECT c.id, c.code, c.name, c.department_id, d.name AS department_name,
              c.lecturer_id, l.name AS lecturer_name
       FROM enrollments e
       JOIN courses c ON e.course_id = c.id
       LEFT JOIN departments d ON c.department_id = d.id
       LEFT JOIN users l ON c.lecturer_id = l.id
       WHERE e.student_id = ?
       ORDER BY c.code`,
    )
    .all(studentId);

  res.json(courses);
});

// GET /student/attendance?student_id=3  (optional: &course_id=1 adds the day-by-day records)
// One summary per enrolled course: counts, percentage, and a low-attendance warning.
app.get("/student/attendance", (req, res) => {
  const studentId = requireStudent(req, res);
  if (!studentId) return;

  const courseId = req.query.course_id ? Number(req.query.course_id) : null;

  const rows = db
    .prepare(
      `SELECT c.id AS course_id, c.code AS course_code, c.name AS course_name,
              COALESCE(SUM(CASE WHEN a.status = 'present' THEN 1 ELSE 0 END), 0) AS present,
              COALESCE(SUM(CASE WHEN a.status = 'late' THEN 1 ELSE 0 END), 0) AS late,
              COALESCE(SUM(CASE WHEN a.status = 'absent' THEN 1 ELSE 0 END), 0) AS absent,
              COUNT(a.id) AS total
       FROM enrollments e
       JOIN courses c ON e.course_id = c.id
       LEFT JOIN attendance a ON a.course_id = c.id AND a.student_id = e.student_id
       WHERE e.student_id = ? ${courseId ? "AND c.id = ?" : ""}
       GROUP BY c.id
       ORDER BY c.code`,
    )
    .all(...(courseId ? [studentId, courseId] : [studentId]));

  const result = rows.map((row) => {
    // Late counts as attended.
    const percentage =
      row.total > 0
        ? Math.round(((row.present + row.late) / row.total) * 1000) / 10
        : null;

    const summary = {
      ...row,
      percentage,
      low_attendance: percentage !== null && percentage < ATTENDANCE_WARNING,
    };

    if (courseId) {
      summary.records = db
        .prepare(
          `SELECT date, status FROM attendance
           WHERE student_id = ? AND course_id = ?
           ORDER BY date DESC`,
        )
        .all(studentId, row.course_id);
    }
    return summary;
  });

  res.json(result);
});

// GET /student/grades?student_id=3
// Returns { gpa, courses: [...] }. Courses with no grades yet are left out of the GPA.
app.get("/student/grades", (req, res) => {
  const studentId = requireStudent(req, res);
  if (!studentId) return;

  const rows = db
    .prepare(
      `SELECT c.id AS course_id, c.code AS course_code, c.name AS course_name,
              g.midterm, g.final, g.total
       FROM enrollments e
       JOIN courses c ON e.course_id = c.id
       LEFT JOIN grades g ON g.course_id = c.id AND g.student_id = e.student_id
       WHERE e.student_id = ?
       ORDER BY c.code`,
    )
    .all(studentId);

  const courses = rows.map((row) => {
    if (row.total === null) {
      return { ...row, letter: null, points: null };
    }
    return { ...row, ...gradeInfo(row.total) };
  });

  const graded = courses.filter((course) => course.points !== null);
  const gpa =
    graded.length > 0
      ? Math.round(
          (graded.reduce((sum, c) => sum + c.points, 0) / graded.length) * 100,
        ) / 100
      : null;

  res.json({ gpa, courses });
});

app.listen(PORT, () => {
  console.log(`UMS API running at http://localhost:${PORT}`);
});

// ---------- Timetable ----------

const DAYS = [
  "Monday",
  "Tuesday",
  "Wednesday",
  "Thursday",
  "Friday",
  "Saturday",
  "Sunday",
];

// Times are written as 24-hour HH:MM, for example 08:00 or 14:30
const TIME_PATTERN = /^([01]\d|2[0-3]):[0-5]\d$/;

// Sorts days from Monday to Sunday inside SQL
const DAY_ORDER = `CASE t.day
  WHEN 'Monday' THEN 1 WHEN 'Tuesday' THEN 2 WHEN 'Wednesday' THEN 3
  WHEN 'Thursday' THEN 4 WHEN 'Friday' THEN 5 WHEN 'Saturday' THEN 6
  WHEN 'Sunday' THEN 7 END`;

// Shared SELECT: one class with its course and lecturer info
const TIMETABLE_SELECT = `SELECT t.id, t.course_id, c.code AS course_code, c.name AS course_name,
        c.lecturer_id, l.name AS lecturer_name,
        t.day, t.start_time, t.end_time, t.room
 FROM timetable t
 JOIN courses c ON t.course_id = c.id
 LEFT JOIN users l ON c.lecturer_id = l.id`;

// Helper: get one timetable entry or undefined
function getTimetableEntry(id) {
  return db.prepare(`${TIMETABLE_SELECT} WHERE t.id = ?`).get(id);
}

// Helper: check a timetable body. Returns { status, message } on a problem, or null if OK.
// ignoreId is the entry being edited (use 0 when adding a new one).
function checkTimetable(body, ignoreId) {
  const { course_id, day, start_time, end_time } = body;
  const room = body.room ? String(body.room).trim() : "";

  if (!course_id || !day || !start_time || !end_time) {
    return {
      status: 400,
      message: "Course, day, start time and end time are required",
    };
  }
  const course = getCourse(course_id);
  if (!course) {
    return { status: 400, message: "Course does not exist" };
  }
  if (!DAYS.includes(day)) {
    return { status: 400, message: "Day must be Monday to Sunday" };
  }
  if (!TIME_PATTERN.test(start_time) || !TIME_PATTERN.test(end_time)) {
    return {
      status: 400,
      message: "Time must be in the format HH:MM (24-hour), for example 08:00",
    };
  }
  if (start_time >= end_time) {
    return { status: 400, message: "End time must be after start time" };
  }

  // Same room, same day, overlapping time
  if (room) {
    const roomClash = db
      .prepare(
        `SELECT c.code FROM timetable t
         JOIN courses c ON t.course_id = c.id
         WHERE t.day = ? AND LOWER(t.room) = LOWER(?) AND t.id != ?
           AND t.start_time < ? AND t.end_time > ?`,
      )
      .get(day, room, ignoreId, end_time, start_time);
    if (roomClash) {
      return {
        status: 409,
        message: `Room ${room} is already used by ${roomClash.code} at that time`,
      };
    }
  }

  // Same lecturer, same day, overlapping time
  if (course.lecturer_id) {
    const lecturerClash = db
      .prepare(
        `SELECT c.code FROM timetable t
         JOIN courses c ON t.course_id = c.id
         WHERE t.day = ? AND c.lecturer_id = ? AND t.id != ?
           AND t.start_time < ? AND t.end_time > ?`,
      )
      .get(day, course.lecturer_id, ignoreId, end_time, start_time);
    if (lecturerClash) {
      return {
        status: 409,
        message: `This lecturer already teaches ${lecturerClash.code} at that time`,
      };
    }
  }

  return null;
}

// GET /timetable  (optional filters: ?course_id=1  and/or  ?day=Monday)
app.get("/timetable", (req, res) => {
  const conditions = [];
  const params = [];

  if (req.query.course_id) {
    conditions.push("t.course_id = ?");
    params.push(Number(req.query.course_id));
  }
  if (req.query.day) {
    if (!DAYS.includes(req.query.day)) {
      return res.status(400).json({ message: "Day must be Monday to Sunday" });
    }
    conditions.push("t.day = ?");
    params.push(req.query.day);
  }

  const where = conditions.length ? `WHERE ${conditions.join(" AND ")}` : "";

  const rows = db
    .prepare(`${TIMETABLE_SELECT} ${where} ORDER BY ${DAY_ORDER}, t.start_time`)
    .all(...params);

  res.json(rows);
});

// POST /timetable  (body: course_id, day, start_time, end_time, room)
app.post("/timetable", (req, res) => {
  const problem = checkTimetable(req.body, 0);
  if (problem) {
    return res.status(problem.status).json({ message: problem.message });
  }

  const { course_id, day, start_time, end_time } = req.body;
  const room = req.body.room ? String(req.body.room).trim() : null;

  const result = db
    .prepare(
      `INSERT INTO timetable (course_id, day, start_time, end_time, room)
       VALUES (?, ?, ?, ?, ?)`,
    )
    .run(Number(course_id), day, start_time, end_time, room || null);

  res.status(201).json({
    message: "Class added to the timetable",
    timetable: getTimetableEntry(result.lastInsertRowid),
  });
});

// PUT /timetable/:id
app.put("/timetable/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!getTimetableEntry(id)) {
    return res.status(404).json({ message: "Timetable entry not found" });
  }

  const problem = checkTimetable(req.body, id);
  if (problem) {
    return res.status(problem.status).json({ message: problem.message });
  }

  const { course_id, day, start_time, end_time } = req.body;
  const room = req.body.room ? String(req.body.room).trim() : null;

  db.prepare(
    `UPDATE timetable
     SET course_id = ?, day = ?, start_time = ?, end_time = ?, room = ?
     WHERE id = ?`,
  ).run(Number(course_id), day, start_time, end_time, room || null, id);

  res.json({
    message: "Timetable updated",
    timetable: getTimetableEntry(id),
  });
});

// DELETE /timetable/:id
app.delete("/timetable/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!getTimetableEntry(id)) {
    return res.status(404).json({ message: "Timetable entry not found" });
  }
  db.prepare("DELETE FROM timetable WHERE id = ?").run(id);
  res.json({ message: "Timetable entry deleted" });
});

// GET /lecturer/timetable?lecturer_id=2  (classes of the courses this lecturer teaches)
app.get("/lecturer/timetable", (req, res) => {
  const lecturerId = Number(req.query.lecturer_id);
  if (!lecturerId) {
    return res.status(400).json({ message: "lecturer_id is required" });
  }
  if (!getLecturer(lecturerId)) {
    return res.status(404).json({ message: "Lecturer not found" });
  }

  const rows = db
    .prepare(
      `${TIMETABLE_SELECT} WHERE c.lecturer_id = ? ORDER BY ${DAY_ORDER}, t.start_time`,
    )
    .all(lecturerId);

  res.json(rows);
});

// GET /student/timetable?student_id=3  (classes of the courses this student is enrolled in)
app.get("/student/timetable", (req, res) => {
  const studentId = requireStudent(req, res);
  if (!studentId) return;

  const rows = db
    .prepare(
      `${TIMETABLE_SELECT}
       JOIN enrollments e ON e.course_id = c.id
       WHERE e.student_id = ?
       ORDER BY ${DAY_ORDER}, t.start_time`,
    )
    .all(studentId);

  res.json(rows);
});

// ---------- Dashboard ----------

// GET /dashboard                  -> the whole university (for Admin)
// GET /dashboard?department_id=1  -> one department (for Department Head)
app.get("/dashboard", (req, res) => {
  let departmentId = null;
  let department = null;

  if (req.query.department_id) {
    departmentId = Number(req.query.department_id);
    if (!departmentId) {
      return res
        .status(400)
        .json({ message: "department_id must be a number" });
    }
    department = getDepartment(departmentId);
    if (!department) {
      return res.status(404).json({ message: "Department not found" });
    }
  }

  // When departmentId is null, "? IS NULL" is true, so every department is counted.
  const scope = [departmentId, departmentId];

  const students = db
    .prepare(
      `SELECT COUNT(*) AS n FROM users
       WHERE role = 'student' AND (? IS NULL OR department_id = ?)`,
    )
    .get(...scope).n;

  const lecturers = db
    .prepare(
      `SELECT COUNT(*) AS n FROM users
       WHERE role = 'lecturer' AND (? IS NULL OR department_id = ?)`,
    )
    .get(...scope).n;

  const courseCount = db
    .prepare(
      `SELECT COUNT(*) AS n FROM courses
       WHERE (? IS NULL OR department_id = ?)`,
    )
    .get(...scope).n;

  const enrollmentCount = db
    .prepare(
      `SELECT COUNT(*) AS n FROM enrollments e
       JOIN courses c ON e.course_id = c.id
       WHERE (? IS NULL OR c.department_id = ?)`,
    )
    .get(...scope).n;

  // Average attendance (late counts as attended)
  const attendance = db
    .prepare(
      `SELECT COALESCE(SUM(CASE WHEN a.status IN ('present', 'late') THEN 1 ELSE 0 END), 0) AS attended,
              COUNT(a.id) AS total
       FROM attendance a
       JOIN courses c ON a.course_id = c.id
       WHERE (? IS NULL OR c.department_id = ?)`,
    )
    .get(...scope);
  const averageAttendance =
    attendance.total > 0
      ? Math.round((attendance.attended / attendance.total) * 1000) / 10
      : null;

  // Average total grade
  const gradeRow = db
    .prepare(
      `SELECT AVG(g.total) AS average
       FROM grades g
       JOIN courses c ON g.course_id = c.id
       WHERE (? IS NULL OR c.department_id = ?)`,
    )
    .get(...scope);
  const averageGrade =
    gradeRow.average === null ? null : Math.round(gradeRow.average * 10) / 10;

  // Students whose attendance is below the warning limit
  const lowAttendanceStudents = db
    .prepare(
      `SELECT COUNT(*) AS n FROM (
         SELECT a.student_id
         FROM attendance a
         JOIN courses c ON a.course_id = c.id
         WHERE (? IS NULL OR c.department_id = ?)
         GROUP BY a.student_id
         HAVING (SUM(CASE WHEN a.status IN ('present', 'late') THEN 1.0 ELSE 0 END)
                 / COUNT(a.id)) * 100 < ?
       )`,
    )
    .get(...scope, ATTENDANCE_WARNING).n;

  // One report row per course
  const courses = db
    .prepare(
      `SELECT c.id, c.code, c.name, d.name AS department_name, l.name AS lecturer_name,
              (SELECT COUNT(*) FROM enrollments e WHERE e.course_id = c.id) AS student_count,
              (SELECT ROUND(100.0 * SUM(CASE WHEN a.status IN ('present', 'late') THEN 1 ELSE 0 END) / COUNT(*), 1)
                 FROM attendance a WHERE a.course_id = c.id) AS attendance_percentage,
              (SELECT ROUND(AVG(g.total), 1) FROM grades g WHERE g.course_id = c.id) AS average_grade
       FROM courses c
       LEFT JOIN departments d ON c.department_id = d.id
       LEFT JOIN users l ON c.lecturer_id = l.id
       WHERE (? IS NULL OR c.department_id = ?)
       ORDER BY c.code`,
    )
    .all(...scope);

  const result = {
    scope: department ? "department" : "university",
    department: department
      ? { id: department.id, name: department.name }
      : null,
    totals: {
      students,
      lecturers,
      courses: courseCount,
      enrollments: enrollmentCount,
    },
    average_attendance: averageAttendance,
    average_grade: averageGrade,
    low_attendance_students: lowAttendanceStudents,
    courses,
  };

  // Admin view: also a summary for every department
  if (!department) {
    result.totals.departments = db
      .prepare("SELECT COUNT(*) AS n FROM departments")
      .get().n;

    result.departments = db
      .prepare(
        `SELECT d.id, d.name, h.name AS head_name,
                (SELECT COUNT(*) FROM users u WHERE u.role = 'student' AND u.department_id = d.id) AS students,
                (SELECT COUNT(*) FROM users u WHERE u.role = 'lecturer' AND u.department_id = d.id) AS lecturers,
                (SELECT COUNT(*) FROM courses c WHERE c.department_id = d.id) AS courses
         FROM departments d
         LEFT JOIN users h ON d.head_id = h.id
         ORDER BY d.name`,
      )
      .all();
  }

  res.json(result);
});
