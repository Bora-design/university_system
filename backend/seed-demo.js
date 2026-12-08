// Demo data for the UMS database.
// Run AFTER seed.js:   node seed.js   then   node seed-demo.js
// Safe to run twice: it stops if the demo data already exists.

const bcrypt = require('bcryptjs');
const db = require('./database');

if (db.prepare("SELECT id FROM users WHERE username = 'student2'").get()) {
  console.log('Demo data already exists. Nothing was added.');
  process.exit(0);
}

// Same "random" numbers every time, so everyone gets the same demo data
function makeRandom(seed) {
  return function () {
    seed = (seed + 0x6d2b79f5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
const random = makeRandom(2026);

function idOf(sql, ...params) {
  const row = db.prepare(sql).get(...params);
  return row ? row.id : null;
}

const lecturerHash = bcrypt.hashSync('lecturer123', 10);
const studentHash = bcrypt.hashSync('student123', 10);
const headHash = bcrypt.hashSync('head123', 10);

const insertUser = db.prepare(
  'INSERT INTO users (name, username, password_hash, role, department_id) VALUES (?, ?, ?, ?, ?)'
);

// Creates the user, or returns the existing user's id if the username is taken
function addUser(name, username, hash, role, departmentId) {
  const existing = idOf('SELECT id FROM users WHERE username = ?', username);
  if (existing) return existing;
  return Number(
    insertUser.run(name, username, hash, role, departmentId).lastInsertRowid
  );
}

const build = db.transaction(() => {
  // ----- Departments -----
  const deptNames = {
    IT: 'Information Technology',
    BA: 'Business Administration',
    EN: 'English',
  };
  const insertDept = db.prepare('INSERT OR IGNORE INTO departments (name) VALUES (?)');
  const dept = {};
  for (const key of Object.keys(deptNames)) {
    insertDept.run(deptNames[key]);
    dept[key] = idOf('SELECT id FROM departments WHERE name = ?', deptNames[key]);
  }

  // ----- Department heads -----
  const headBA = addUser('Prum Sokheng', 'head2', headHash, 'head', dept.BA);
  const headEN = addUser('Nuon Chantrea', 'head3', headHash, 'head', dept.EN);
  const setHead = db.prepare('UPDATE departments SET head_id = ? WHERE id = ?');
  setHead.run(headBA, dept.BA);
  setHead.run(headEN, dept.EN);
  const headIT = idOf("SELECT id FROM users WHERE username = 'head1'");
  if (headIT) {
    db.prepare(
      'UPDATE departments SET head_id = ? WHERE id = ? AND head_id IS NULL'
    ).run(headIT, dept.IT);
  }

  // ----- Lecturers (lecturer1 already exists from seed.js) -----
  const lecturerList = [
    ['Sok Vannak', 'lecturer2', 'IT'],
    ['Chea Sophea', 'lecturer3', 'IT'],
    ['Keo Rithy', 'lecturer4', 'BA'],
    ['Pich Sreymom', 'lecturer5', 'BA'],
    ['Lim Chanthou', 'lecturer6', 'EN'],
    ['Heng Dara', 'lecturer7', 'EN'],
  ];
  const lecturer = {
    lecturer1: idOf("SELECT id FROM users WHERE username = 'lecturer1'"),
  };
  for (const [name, username, key] of lecturerList) {
    lecturer[username] = addUser(name, username, lecturerHash, 'lecturer', dept[key]);
  }

  // ----- Courses -----
  const courseList = [
    ['IT101', 'Mobile App Development', 'IT', 'lecturer1'],
    ['IT102', 'Database Systems', 'IT', 'lecturer2'],
    ['IT103', 'Web Development', 'IT', 'lecturer3'],
    ['BA101', 'Principles of Management', 'BA', 'lecturer4'],
    ['BA102', 'Marketing Basics', 'BA', 'lecturer5'],
    ['BA103', 'Financial Accounting', 'BA', 'lecturer4'],
    ['EN101', 'English Grammar', 'EN', 'lecturer6'],
    ['EN102', 'Academic Writing', 'EN', 'lecturer7'],
  ];
  const insertCourse = db.prepare(
    'INSERT OR IGNORE INTO courses (code, name, department_id, lecturer_id) VALUES (?, ?, ?, ?)'
  );
  const courses = [];
  for (const [code, name, key, lecturerKey] of courseList) {
    insertCourse.run(code, name, dept[key], lecturer[lecturerKey]);
    courses.push({
      id: idOf('SELECT id FROM courses WHERE code = ?', code),
      code,
      dept: key,
    });
  }

  // ----- Students (student1 already exists from seed.js) -----
  const studentNames = [
    'Sok Dara', 'Chan Sreyleak', 'Heng Vuthy', 'Kim Sovann', 'Lim Sokha',
    'Meas Piseth', 'Ouk Channary', 'Pheng Rathana', 'Rith Vanna', 'Sam Bopha',
    'Tep Samnang', 'Un Chenda', 'Van Sothea', 'Yim Sopheak', 'Chea Mony',
    'Dy Kosal', 'Eng Sreypich', 'Han Vibol', 'Khem Soriya', 'Leng Rotha',
    'Mao Veasna', 'Nhem Sokunthea', 'Prum Dalin', 'Roeun Makara',
  ];
  const students = [];
  const demoStudent = idOf("SELECT id FROM users WHERE username = 'student1'");
  if (demoStudent) students.push({ id: demoStudent, dept: 'IT' });
  studentNames.forEach((name, i) => {
    const key = i < 11 ? 'IT' : i < 19 ? 'BA' : 'EN';
    const id = addUser(name, `student${i + 2}`, studentHash, 'student', dept[key]);
    students.push({ id, dept: key });
  });

  // ----- Enrollments: every student takes the courses of their department -----
  const insertEnrollment = db.prepare(
    'INSERT OR IGNORE INTO enrollments (student_id, course_id) VALUES (?, ?)'
  );
  const enrolled = [];
  students.forEach((student, n) => {
    const weak = n % 6 === 2; // a few weaker students: low attendance, low grades
    for (const course of courses) {
      if (course.dept === student.dept) {
        insertEnrollment.run(student.id, course.id);
        enrolled.push({ student: student.id, course, weak });
      }
    }
  });

  // ----- Timetable (no room clash, no lecturer clash) -----
  const slots = {
    IT101: [['Monday', '08:00', '09:30', 'A101'], ['Wednesday', '08:00', '09:30', 'A101']],
    IT102: [['Monday', '10:00', '11:30', 'A102'], ['Thursday', '10:00', '11:30', 'A102']],
    IT103: [['Tuesday', '08:00', '09:30', 'A103'], ['Friday', '08:00', '09:30', 'A103']],
    BA101: [['Monday', '08:00', '09:30', 'B201'], ['Wednesday', '10:00', '11:30', 'B201']],
    BA102: [['Tuesday', '10:00', '11:30', 'B202'], ['Thursday', '08:00', '09:30', 'B202']],
    BA103: [['Wednesday', '13:00', '14:30', 'B201'], ['Friday', '10:00', '11:30', 'B203']],
    EN101: [['Monday', '13:00', '14:30', 'C301'], ['Thursday', '13:00', '14:30', 'C301']],
    EN102: [['Tuesday', '13:00', '14:30', 'C302'], ['Friday', '13:00', '14:30', 'C302']],
  };
  const insertSlot = db.prepare(
    'INSERT INTO timetable (course_id, day, start_time, end_time, room) VALUES (?, ?, ?, ?, ?)'
  );
  for (const course of courses) {
    if (idOf('SELECT id FROM timetable WHERE course_id = ?', course.id)) continue;
    for (const [day, start, end, room] of slots[course.code]) {
      insertSlot.run(course.id, day, start, end, room);
    }
  }

  // ----- Attendance: 8 weekly classes (Oct 5 to Nov 23, 2026) -----
  const dates = [];
  for (let i = 0; i < 8; i++) {
    dates.push(new Date(Date.UTC(2026, 9, 5 + i * 7)).toISOString().slice(0, 10));
  }
  const insertAttendance = db.prepare(
    'INSERT OR IGNORE INTO attendance (course_id, student_id, date, status) VALUES (?, ?, ?, ?)'
  );
  for (const row of enrolled) {
    const absentChance = row.weak ? 0.4 : 0.08;
    for (const date of dates) {
      const r = random();
      const status =
        r < absentChance ? 'absent' : r < absentChance + 0.08 ? 'late' : 'present';
      insertAttendance.run(row.course.id, row.student, date, status);
    }
  }

  // ----- Grades: midterm out of 40, final out of 60 -----
  const insertGrade = db.prepare(
    'INSERT OR IGNORE INTO grades (course_id, student_id, midterm, final, total) VALUES (?, ?, ?, ?, ?)'
  );
  const clamp = (n, max) => Math.max(0, Math.min(max, n));
  for (const row of enrolled) {
    // EN102 is left without grades on purpose, to test the "no grades yet" case
    if (row.course.code === 'EN102') continue;
    const level = row.weak ? 0.3 + random() * 0.25 : 0.55 + random() * 0.45;
    const midterm = clamp(Math.round(40 * (level + (random() - 0.5) * 0.2)), 40);
    const final = clamp(Math.round(60 * (level + (random() - 0.5) * 0.2)), 60);
    insertGrade.run(row.course.id, row.student, midterm, final, midterm + final);
  }
});

build();

const count = (table) => db.prepare(`SELECT COUNT(*) AS n FROM ${table}`).get().n;
console.log('Demo data added:');
console.log(`  departments : ${count('departments')}`);
console.log(`  users       : ${count('users')}`);
console.log(`  courses     : ${count('courses')}`);
console.log(`  enrollments : ${count('enrollments')}`);
console.log(`  timetable   : ${count('timetable')}`);
console.log(`  attendance  : ${count('attendance')}`);
console.log(`  grades      : ${count('grades')}`);
console.log('');
console.log('Demo logins:');
console.log('  head2, head3            / head123');
console.log('  lecturer2 ... lecturer7 / lecturer123');
console.log('  student2 ... student25  / student123');