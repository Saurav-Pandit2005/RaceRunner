import mongoose from 'mongoose';
const schema = new mongoose.Schema({
  name: { type: String, required: true, trim: true, maxlength: 80 },
  email: { type: String, required: true, trim: true, lowercase: true, unique: true, maxlength: 254 },
  avatarBase64: { type: String, default: null, maxlength: 65536 },
  age: { type: Number, default: null, min: 1, max: 120 },
  height: { type: Number, default: null, min: 0, max: 300 },
  weight: { type: Number, default: null, min: 0, max: 500 },
  defaultTarget: { type: Number, default: 5, min: 0, max: 1000 },
  useMiles: { type: Boolean, default: false },
  password: { type: String, required: true, select: false },
}, { timestamps: true });
export default mongoose.model('User', schema);
