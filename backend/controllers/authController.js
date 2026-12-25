import bcrypt from 'bcryptjs';
import User from '../models/User.js';
import generateToken from '../utils/generateToken.js';
const publicUser = u => ({ id: String(u._id), name: u.name, email: u.email });
const fail = (res, status, message) => res.status(status).json({ success: false, message });
const emailValid = e => typeof e === 'string' && e.length <= 254 && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(e);
const passwordValid = p => typeof p === 'string' && p.length >= 8 && Buffer.byteLength(p, 'utf8') <= 72;
export async function register(req, res, next) {
  const { name, email, password } = req.body || {};
  if (typeof name !== 'string' || !name.trim() || name.trim().length > 80 || !emailValid(email) || !passwordValid(password)) return fail(res, 400, 'Valid name, email and password (8 characters minimum, 72 UTF-8 bytes maximum) required');
  try {
    const normalized = email.toLowerCase();
    if (await User.exists({ email: normalized })) return fail(res, 409, 'Email already registered');
    const user = await User.create({ name: name.trim(), email: normalized, password: await bcrypt.hash(password, 12) });
    return res.status(201).json({ success: true, token: generateToken(user.id), user: publicUser(user) });
  } catch (error) { if (error.code === 11000) return fail(res, 409, 'Email already registered'); return next(error); }
}
export async function login(req, res, next) {
  const { email, password } = req.body || {};
  if (!emailValid(email) || !passwordValid(password)) return fail(res, 400, 'Valid email and password required');
  try {
    const user = await User.findOne({ email: email.toLowerCase() }).select('+password');
    if (!user || !(await bcrypt.compare(password, user.password))) return fail(res, 401, 'Invalid email or password');
    return res.json({ success: true, token: generateToken(user.id), user: publicUser(user) });
  } catch (error) { return next(error); }
}
export function me(req, res) { return res.json({ success: true, user: publicUser(req.user) }); }
