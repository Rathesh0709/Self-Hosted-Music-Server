import fs from "fs";
import path from "path";
import crypto from "crypto";
import { fileURLToPath } from "url";
import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";

/**
 * File-based auth: users live in data/users.json. Passwords are bcrypt-hashed;
 * sessions are stateless JWTs signed with JWT_SECRET.
 */

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const DATA_DIR = path.resolve(__dirname, "../../data");
const USERS_FILE = path.join(DATA_DIR, "users.json");

const JWT_SECRET = process.env.JWT_SECRET || "aura_dev_secret";
const TOKEN_TTL = "30d";

function ensureStore() {
  if (!fs.existsSync(DATA_DIR)) fs.mkdirSync(DATA_DIR, { recursive: true });
  if (!fs.existsSync(USERS_FILE)) fs.writeFileSync(USERS_FILE, "[]");
}

function readUsers() {
  ensureStore();
  try {
    return JSON.parse(fs.readFileSync(USERS_FILE, "utf-8")) || [];
  } catch {
    return [];
  }
}

function writeUsers(users) {
  ensureStore();
  fs.writeFileSync(USERS_FILE, JSON.stringify(users, null, 2));
}

/** Strip secrets before sending a user to the client. */
function publicUser(u) {
  return { id: u.id, email: u.email, name: u.name };
}

function sign(user) {
  return jwt.sign({ sub: user.id, email: user.email }, JWT_SECRET, {
    expiresIn: TOKEN_TTL,
  });
}

export async function registerUser({ email, name, password }) {
  email = String(email || "").trim().toLowerCase();
  name = String(name || "").trim();
  password = String(password || "");

  if (!email || !password) throw httpError(400, "Email and password are required");
  if (password.length < 6) throw httpError(400, "Password must be at least 6 characters");

  const users = readUsers();
  if (users.some((u) => u.email === email)) {
    throw httpError(409, "An account with that email already exists");
  }

  const user = {
    id: crypto.randomUUID(),
    email,
    name: name || email.split("@")[0],
    passwordHash: await bcrypt.hash(password, 10),
    createdAt: new Date().toISOString(),
  };
  users.push(user);
  writeUsers(users);

  return { token: sign(user), user: publicUser(user) };
}

export async function loginUser({ email, password }) {
  email = String(email || "").trim().toLowerCase();
  password = String(password || "");

  const users = readUsers();
  const user = users.find((u) => u.email === email);
  if (!user) throw httpError(401, "Invalid email or password");

  const ok = await bcrypt.compare(password, user.passwordHash);
  if (!ok) throw httpError(401, "Invalid email or password");

  return { token: sign(user), user: publicUser(user) };
}

export function userFromToken(token) {
  try {
    const payload = jwt.verify(token, JWT_SECRET);
    const user = readUsers().find((u) => u.id === payload.sub);
    return user ? publicUser(user) : null;
  } catch {
    return null;
  }
}

/** Express middleware: requires a valid Bearer token, sets req.user. */
export function requireAuth(req, res, next) {
  const header = req.headers.authorization || "";
  const token = header.startsWith("Bearer ") ? header.slice(7) : null;
  const user = token && userFromToken(token);
  if (!user) return res.status(401).json({ error: "Unauthorized" });
  req.user = user;
  next();
}

function httpError(status, message) {
  const e = new Error(message);
  e.status = status;
  return e;
}
