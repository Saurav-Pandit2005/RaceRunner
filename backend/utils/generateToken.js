import jwt from 'jsonwebtoken';
export default function generateToken(id) {
  return jwt.sign({}, process.env.JWT_SECRET, { subject: String(id), algorithm: 'HS256', expiresIn: '7d', issuer: 'racerunner', audience: 'racerunner-app' });
}
