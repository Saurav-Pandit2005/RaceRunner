import { Router } from 'express';
import protect from '../middleware/authMiddleware.js';
import { getProfile, updateProfile, getSettings, updateSettings } from '../controllers/userController.js';
const router = Router();
router.use(protect);
router.route('/profile').get(getProfile).put(updateProfile);
router.route('/settings').get(getSettings).put(updateSettings);
export default router;
