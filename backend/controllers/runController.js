import RunSession from '../models/RunSession.js';
const serialize = r => ({ id: r.sessionId, date: r.date.toISOString(), distance: r.distance, targetDistance: r.targetDistance, duration: r.duration });
const validId = id => typeof id === 'string' && /^[a-zA-Z0-9_-]{1,80}$/.test(id);
const positive = (n, max) => typeof n === 'number' && Number.isFinite(n) && n > 0 && n <= max;
const fail = (res, status, message) => res.status(status).json({ success: false, message });
export async function saveRun(req, res, next) {
  const { id, date, distance, targetDistance, duration } = req.body || {};
  const parsed = typeof date === 'string' ? new Date(date) : new Date(NaN);
  if (!validId(id) || !Number.isFinite(parsed.getTime()) || !positive(distance, 2000) || !positive(targetDistance, 1000) || !Number.isInteger(duration) || !positive(duration, 604800)) return fail(res, 400, 'Invalid running session');
  const filter = { userId: req.user._id, sessionId: id };
  try {
    let run;
    try {
      run = await RunSession.findOneAndUpdate(filter, { $setOnInsert: { ...filter, date: parsed, distance, targetDistance, duration } }, { upsert: true, new: true, runValidators: true });
    } catch (error) {
      if (error.code !== 11000) throw error;
      run = await RunSession.findOne(filter);
      if (!run) throw error;
    }
    return res.json({ success: true, run: serialize(run) });
  } catch (error) { return next(error); }
}
export async function getRuns(req, res, next) {
  try { const runs = await RunSession.find({ userId: req.user._id }).sort({ date: -1 }); return res.json({ success: true, runs: runs.map(serialize) }); } catch (error) { return next(error); }
}
export async function getStats(req, res, next) {
  try {
    const [stats] = await RunSession.aggregate([{ $match: { userId: req.user._id } }, { $group: { _id: null, totalRuns: { $sum: 1 }, totalDistance: { $sum: '$distance' }, totalDuration: { $sum: '$duration' }, goalsHit: { $sum: { $cond: [{ $gte: ['$distance', '$targetDistance'] }, 1, 0] } } } }]);
    const { totalRuns = 0, totalDistance = 0, totalDuration = 0, goalsHit = 0 } = stats || {};
    return res.json({ success: true, stats: { totalRuns, totalDistance, totalDuration, goalsHit, averagePace: totalDistance ? totalDuration / totalDistance : 0 } });
  } catch (error) { return next(error); }
}
export async function getRun(req, res, next) {
  try { const run = await RunSession.findOne({ userId: req.user._id, sessionId: req.params.id }); return run ? res.json({ success: true, run: serialize(run) }) : fail(res, 404, 'Run not found'); } catch (error) { return next(error); }
}
export async function deleteRun(req, res, next) {
  try { await RunSession.deleteOne({ userId: req.user._id, sessionId: req.params.id }); return res.json({ success: true }); } catch (error) { return next(error); }
}
export async function clearRuns(req, res, next) {
  try { await RunSession.deleteMany({ userId: req.user._id }); return res.json({ success: true }); } catch (error) { return next(error); }
}
