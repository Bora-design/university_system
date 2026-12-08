const bcrypt = require("bcryptjs");
const db = require("./database");

// 1. Create one department (skipped if it already exists)
db.prepare("INSERT OR IGNORE INTO departments (name) VALUES (?)").run(
  "Information Technology",
);
const deptId = db
  .prepare("SELECT id FROM departments WHERE name = ?")
  .get("Information Technology").id;

// 2. Users to create (one per role)
const users = [
  {
    name: "System Admin",
    username: "admin",
    password: "admin123",
    role: "admin",
    department_id: null,
  },
  {
    name: "Demo Lecturer",
    username: "lecturer1",
    password: "lecturer123",
    role: "lecturer",
    department_id: deptId,
  },
  {
    name: "Demo Student",
    username: "student1",
    password: "student123",
    role: "student",
    department_id: deptId,
  },
  {
    name: "Demo Head",
    username: "head1",
    password: "head123",
    role: "head",
    department_id: deptId,
  },
];

const findUser = db.prepare("SELECT id FROM users WHERE username = ?");
const insertUser = db.prepare(
  "INSERT INTO users (name, username, password_hash, role, department_id) VALUES (?, ?, ?, ?, ?)",
);

for (const u of users) {
  if (findUser.get(u.username)) {
    console.log(`Skipped (already exists): ${u.username}`);
    continue;
  }
  // Turn the plain password into a hash (10 = how strong the hashing is)
  const hash = bcrypt.hashSync(u.password, 10);
  insertUser.run(u.name, u.username, hash, u.role, u.department_id);
  console.log(`Created: ${u.username} (${u.role})`);
}

// 3. Make head1 the head of the department
const head = findUser.get("head1");
db.prepare("UPDATE departments SET head_id = ? WHERE id = ?").run(
  head.id,
  deptId,
);

// 4. Show what is in the users table (without the password hash)
console.table(
  db.prepare("SELECT id, name, username, role, department_id FROM users").all(),
);
