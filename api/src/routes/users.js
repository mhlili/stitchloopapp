import { Router } from 'express';
import { pool } from '../db.js';
import { requireAuth } from '../middleware/auth.js';

const router = Router();
router.use(requireAuth);

// GET /users/me -> current user's profile + follower/following counts
router.get('/me', async (req, res) => {
  const [[user]] = await pool.query(
    `SELECT u.user_id,
            u.username,
            u.email,
            u.profile_photo_url,
            u.created_at,
            (SELECT COUNT(*) FROM follows WHERE following_id = u.user_id) AS follower_count,
            (SELECT COUNT(*) FROM follows WHERE follower_id = u.user_id)  AS following_count
     FROM users u
     WHERE u.user_id = ?`,
    [req.userId]
  );
  if (!user) return res.status(404).json({ error: 'User not found' });
  res.json(user);
});

// PATCH /users/me -> update username and/or profile_photo_url
router.patch('/me', async (req, res) => {
  const { username, profile_photo_url } = req.body;
  const updates = [];
  const params = [];

  if (username !== undefined) {
    const trimmed = String(username).trim();
    if (!trimmed) {
      return res.status(400).json({ error: 'username cannot be empty' });
    }
    updates.push('username = ?');
    params.push(trimmed);
  }

  if (profile_photo_url !== undefined) {
    updates.push('profile_photo_url = ?');
    params.push(profile_photo_url ? String(profile_photo_url).trim() : null);
  }

  if (updates.length === 0) {
    return res.status(400).json({ error: 'No fields to update' });
  }

  params.push(req.userId);

  try {
    await pool.query(
      `UPDATE users SET ${updates.join(', ')} WHERE user_id = ?`,
      params
    );
  } catch (err) {
    if (err.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({ error: 'Username is already taken' });
    }
    throw err;
  }

  const [[updated]] = await pool.query(
    `SELECT user_id, username, email, profile_photo_url, created_at
     FROM users WHERE user_id = ?`,
    [req.userId]
  );
  res.json(updated);
});

// GET /users/me/settings -> shipping address + reminder_after_days
router.get('/me/settings', async (req, res) => {
  const [[settings]] = await pool.query(
    `SELECT user_id,
            address_line1,
            address_line2,
            city,
            state,
            postal_code,
            country,
            reminder_after_days
     FROM user_settings
     WHERE user_id = ?`,
    [req.userId]
  );

  // Return defaults if no row exists yet in user_settings
  res.json(
    settings ?? {
      user_id: req.userId,
      address_line1: null,
      address_line2: null,
      city: null,
      state: null,
      postal_code: null,
      country: null,
      reminder_after_days: 30,
    }
  );
});

// PATCH /users/me/settings -> upsert user_settings (reminder_after_days & address)
router.patch('/me/settings', async (req, res) => {
  const {
    address_line1,
    address_line2,
    city,
    state,
    postal_code,
    country,
    reminder_after_days,
  } = req.body;

  if (reminder_after_days !== undefined) {
    const days = Number(reminder_after_days);
    if (!Number.isInteger(days) || days <= 0) {
      return res
        .status(400)
        .json({ error: 'reminder_after_days must be a positive integer' });
    }
  }

  // Ensure a row exists first so partial updates preserve existing fields
  await pool.query(
    `INSERT INTO user_settings (user_id) VALUES (?)
     ON DUPLICATE KEY UPDATE user_id = user_id`,
    [req.userId]
  );

  const fields = {
    address_line1,
    address_line2,
    city,
    state,
    postal_code,
    country,
    reminder_after_days,
  };

  const updates = [];
  const params = [];

  for (const [col, val] of Object.entries(fields)) {
    if (val !== undefined) {
      updates.push(`${col} = ?`);
      if (col === 'reminder_after_days') {
        params.push(Number(val));
      } else {
        params.push(val ? String(val).trim() : null);
      }
    }
  }

  if (updates.length > 0) {
    params.push(req.userId);
    await pool.query(
      `UPDATE user_settings SET ${updates.join(', ')} WHERE user_id = ?`,
      params
    );
  }

  const [[updated]] = await pool.query(
    `SELECT user_id,
            address_line1,
            address_line2,
            city,
            state,
            postal_code,
            country,
            reminder_after_days
     FROM user_settings
     WHERE user_id = ?`,
    [req.userId]
  );
  res.json(updated);
});

// GET /users/me/followers -> list of users following me
router.get('/me/followers', async (req, res) => {
  const [rows] = await pool.query(
    `SELECT u.user_id,
            u.username,
            u.profile_photo_url,
            f.created_at AS followed_at,
            EXISTS (
              SELECT 1 FROM follows f2
              WHERE f2.follower_id = ? AND f2.following_id = u.user_id
            ) AS is_following
     FROM follows f
     JOIN users u ON u.user_id = f.follower_id
     WHERE f.following_id = ?
     ORDER BY f.created_at DESC`,
    [req.userId, req.userId]
  );
  res.json(rows);
});

// GET /users/me/following -> list of users I follow
router.get('/me/following', async (req, res) => {
  const [rows] = await pool.query(
    `SELECT u.user_id,
            u.username,
            u.profile_photo_url,
            f.created_at AS followed_at,
            1 AS is_following
     FROM follows f
     JOIN users u ON u.user_id = f.following_id
     WHERE f.follower_id = ?
     ORDER BY f.created_at DESC`,
    [req.userId]
  );
  res.json(rows);
});

// GET /users/me/stats?month=YYYY-MM -> the Stats screen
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

// GET /users/me/transactions  -> transaction history: items I sold and bought, newest first
// Buyer and seller come from the transactions table, not items.user_id, because
// an item's owner changes when it's bought. The sale price is listings.price.
router.get('/me/transactions', async (req, res) => {
  const [rows] = await pool.query(
    `SELECT t.transaction_id, 'sold' AS type, i.item_id, i.item_name, l.price,
            buyer.username AS other_username, t.purchased_at,
            (SELECT img.image_url FROM item_images img
              WHERE img.item_id = i.item_id
              ORDER BY img.sort_order LIMIT 1) AS image_url
     FROM transactions t
     JOIN listings l    ON l.listing_id = t.listing_id
     JOIN items i       ON i.item_id = l.item_id
     JOIN users buyer   ON buyer.user_id = t.buyer_id
     WHERE t.seller_id = ?

     UNION ALL

     SELECT t.transaction_id, 'bought', i.item_id, i.item_name, l.price,
            seller.username, t.purchased_at,
            (SELECT img.image_url FROM item_images img
              WHERE img.item_id = i.item_id
              ORDER BY img.sort_order LIMIT 1)
     FROM transactions t
     JOIN listings l    ON l.listing_id = t.listing_id
     JOIN items i       ON i.item_id = l.item_id
     JOIN users seller  ON seller.user_id = t.seller_id
     WHERE t.buyer_id = ?

     ORDER BY purchased_at DESC, transaction_id DESC
     LIMIT 100`,
    [req.userId, req.userId]
  );
  res.json(rows);
});

// GET /users/me/notifications -> list notifications + unread count
router.get('/me/notifications', async (req, res) => {
  const [rows] = await pool.query(
    `SELECT notification_id, notification_type, message, is_read, created_at
     FROM notifications WHERE user_id = ?
     ORDER BY created_at DESC LIMIT 50`,
    [req.userId]
  );
  res.json(rows);
});

// PATCH /users/me/notifications/read -> mark one notification (body.notification_id) or all as read
router.patch('/me/notifications/read', async (req, res) => {
  const { notification_id } = req.body ?? {};

  if (notification_id !== undefined) {
    await pool.query(
      `UPDATE notifications
       SET is_read = TRUE
       WHERE user_id = ? AND notification_id = ?`,
      [req.userId, notification_id]
    );
  } else {
    await pool.query(
      `UPDATE notifications
       SET is_read = TRUE
       WHERE user_id = ? AND is_read = FALSE`,
      [req.userId]
    );
  }

  res.status(204).end();
});

// GET /users?q=search -> search users by username (excludes current user)
router.get('/', async (req, res) => {
  const q = String(req.query.q ?? '').trim();
  const [rows] = await pool.query(
    `SELECT u.user_id,
            u.username,
            u.profile_photo_url,
            EXISTS (
              SELECT 1 FROM follows f
              WHERE f.follower_id = ? AND f.following_id = u.user_id
            ) AS is_following,
            EXISTS (
              SELECT 1 FROM follows f
              WHERE f.follower_id = u.user_id AND f.following_id = ?
            ) AS follows_you
     FROM users u
     WHERE u.user_id <> ?
       AND (? = '' OR u.username LIKE CONCAT('%', ?, '%'))
     ORDER BY u.username ASC
     LIMIT 30`,
    [req.userId, req.userId, req.userId, q, q]
  );
  res.json(rows);
});

// GET /users/:id -> public profile view for another user
router.get('/:id', async (req, res) => {
  const [[user]] = await pool.query(
    `SELECT u.user_id,
            u.username,
            u.profile_photo_url,
            u.created_at,
            (SELECT COUNT(*) FROM follows WHERE following_id = u.user_id) AS follower_count,
            (SELECT COUNT(*) FROM follows WHERE follower_id = u.user_id)  AS following_count,
            EXISTS (
              SELECT 1 FROM follows
              WHERE follower_id = ? AND following_id = u.user_id
            ) AS is_following,
            EXISTS (
              SELECT 1 FROM follows
              WHERE follower_id = u.user_id AND following_id = ?
            ) AS follows_you
     FROM users u
     WHERE u.user_id = ?`,
    [req.userId, req.userId, req.params.id]
  );
  if (!user) return res.status(404).json({ error: 'User not found' });
  res.json(user);
});

// POST /users/:id/follow, DELETE /users/:id/follow
// trg_follows_no_self blocks following yourself; trg_follows_notify creates a notification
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