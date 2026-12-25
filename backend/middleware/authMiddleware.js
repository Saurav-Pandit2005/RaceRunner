import jwt from 'jsonwebtoken';
import User from '../models/User.js';
export default async function protect(req, res, next) {
  const token = /^Bearer (\S+)$/i.exec(req.headers.authorization || '')?.[1];
  const unauthorized = () => res.status(401).json({ success: false, message: 'Invalid or expired authentication' });
  if (!token) return unauthorized();
  let payload;
  try { payload = jwt.verify(token, process.env.JWT_SECRET, { algorithms: ['HS256'], issuer: 'racerunner', audience: 'racerunner-app' }); } catch { return unauthorized(); }
  if (typeof payload.sub !== 'string' || !/^[a-f0-9]{24}$/i.test(payload.sub)) return unauthorized();
  try { req.user = await User.findById(payload.sub); if (!req.user) return unauthorized(); return next(); } catch (error) { return next(error); }
}
