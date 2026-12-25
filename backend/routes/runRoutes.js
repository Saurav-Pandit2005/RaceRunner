import { Router } from 'express';
import protect from '../middleware/authMiddleware.js';
import { saveRun, getRuns, getStats, getRun, deleteRun, clearRuns } from '../controllers/runController.js';
const router = Router();
router.use(protect);
router.route('/').get(getRuns).post(saveRun).delete(clearRuns);
router.get('/stats', getStats);
router.route('/:id').get(getRun).delete(deleteRun);
export default router;
