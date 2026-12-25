import mongoose from 'mongoose';
const schema = new mongoose.Schema({
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  sessionId: { type: String, required: true, maxlength: 80 },
  date: { type: Date, required: true },
  distance: { type: Number, required: true, min: 0, max: 2000 },
  targetDistance: { type: Number, required: true, min: 0, max: 1000 },
  duration: { type: Number, required: true, min: 1, max: 604800 },
}, { timestamps: true });
schema.index({ userId: 1, sessionId: 1 }, { unique: true });
schema.index({ userId: 1, date: -1 });
export default mongoose.model('RunSession', schema);
