import { Router } from 'express';
import { pool } from '../db.js';
import { requireAuth } from '../middleware/auth.js';

const router = Router();
router.use(requireAuth);

// GET /users/me/stats?month=YYYY-MM  -> the Stats screen
// Cost per wear covers the whole wardrobe, all time, so it's the same for every month.
// Items sold and bought are counted for the chosen month (default: this month).
router.get('/me/stats', async (req, res) => {
  const now = new Date();
  const month = req.query.month
    ?? `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
  if (!/^\d{4}-(0[1-9]|1[0-2])$/.test(month)) {
    return res.status(400).json({ error: 'month must look like 2026-11' });
  }
  const monthStart = `${month}-01`;

  // Whole-wardrobe cost per wear: total spent / total wears.
  // Items with no purchase price are left out of both totals.
  const [[wardrobe]] = await pool.query(
    `SELECT ROUND(SUM(purchase_price) / NULLIF(SUM(wear_count), 0), 2) AS cost_per_wear,
            COALESCE(SUM(purchase_price), 0) AS total_spent,
            COALESCE(SUM(wear_count), 0)     AS total_wears
     FROM item_wear_stats
     WHERE user_id = ? AND purchase_price IS NOT NULL`,
    [req.userId]
  );

  // One pass over this user's transactions in the month counts both sides
  const [[counts]] = await pool.query(
    `SELECT COALESCE(SUM(seller_id = ?), 0) AS items_sold,
            COALESCE(SUM(buyer_id = ?), 0)  AS items_bought
     FROM transactions
     WHERE (seller_id = ? OR buyer_id = ?)
       AND purchased_at >= DATE(?)
       AND purchased_at <  DATE(?) + INTERVAL 1 MONTH`,
    [req.userId, req.userId, req.userId, req.userId, monthStart, monthStart]
  );

  res.json({ month, ...wardrobe, ...counts });
});

// GET /users/me/notifications
router.get('/me/notifications', async (req, res) => {
  const [rows] = await pool.query(
    `SELECT notification_id, notification_type, message, is_read, created_at
     FROM notifications WHERE user_id = ?
     ORDER BY created_at DESC LIMIT 50`,
    [req.userId]
  );
  res.json(rows);
});

// POST /users/:id/follow, DELETE /users/:id/follow
// trg_follows_no_self blocks following yourself
router.post('/:id/follow', async (req, res) => {
  await pool.query(
    // ON DUPLICATE KEY (not INSERT IGNORE) so the trigger's self-follow error still comes through
    `INSERT INTO follows (follower_id, following_id) VALUES (?, ?)
     ON DUPLICATE KEY UPDATE follower_id = follower_id`,
    [req.userId, req.params.id]
  );
  res.status(204).end();
});
router.delete('/:id/follow', async (req, res) => {
  await pool.query(
    'DELETE FROM follows WHERE follower_id = ? AND following_id = ?',
    [req.userId, req.params.id]
  );
  res.status(204).end();
});

export default router;