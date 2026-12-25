import User from '../models/User.js';
import { validAvatar } from '../utils/avatarValidation.js';
const profile = u => ({ name: u.name, email: u.email, age: u.age ?? null, height: u.height ?? null, weight: u.weight ?? null, avatarBase64: u.avatarBase64 ?? null });
const settings = u => ({ defaultTarget: u.defaultTarget ?? 5, useMiles: u.useMiles ?? false });
const invalid = res => res.status(400).json({ success: false, message: 'Invalid profile or preferences' });
const number = (v, max, integer = false) => v === null || (typeof v === 'number' && Number.isFinite(v) && v > 0 && v <= max && (!integer || Number.isInteger(v)));
const object = v => v && typeof v === 'object' && !Array.isArray(v);
export function getProfile(req,res) { return res.json({ success: true, profile: profile(req.user) }); }
export function getSettings(req,res) { return res.json({ success: true, settings: settings(req.user) }); }
export async function updateProfile(req,res,next) {
  const b = req.body;
  if (!object(b)) return invalid(res);
  const keys = Object.keys(b);
  let changes;
  if (keys.length === 1 && keys[0] === 'avatarBase64') {
    if (!validAvatar(b.avatarBase64)) return res.status(400).json({
      success: false, message: 'Invalid profile photo. Choose a smaller JPEG photo.'
    });
    changes = { avatarBase64: b.avatarBase64 };
  } else {
    if (keys.some(k => !['name','age','height','weight'].includes(k)) ||
        typeof b.name !== 'string' || !b.name.trim() ||
        b.name.trim().length > 80 || !number(b.age,120,true) ||
        !number(b.height,300) || !number(b.weight,500)) return invalid(res);
    changes = { name:b.name.trim(), age:b.age, height:b.height, weight:b.weight };
  }
  try {
    // Only update the selected fields. Metadata changes never clear a photo.
    const u = await User.findByIdAndUpdate(req.user.id, { $set: changes }, { new:true, runValidators:true });
    if (!u) return res.status(401).json({success:false,message:'Account unavailable'});
    return res.json({success:true,profile:profile(u)});
  } catch(e) { return next(e); }
}
export async function updateSettings(req,res,next) {
  const b = req.body;
  if (!object(b) || Object.keys(b).some(k => !['defaultTarget','useMiles'].includes(k)) || typeof b.defaultTarget !== 'number' || !number(b.defaultTarget,1000) || typeof b.useMiles !== 'boolean') return invalid(res);
  try {
    const u = await User.findByIdAndUpdate(req.user.id, { $set: { defaultTarget:b.defaultTarget, useMiles:b.useMiles } }, {new:true,runValidators:true});
    if (!u) return res.status(401).json({success:false,message:'Account unavailable'});
    return res.json({success:true,settings:settings(u)});
  } catch(e) { return next(e); }
}
