import { Router } from 'express';
import { pool, withTransaction } from '../db.js';
import { requireAuth } from '../middleware/auth.js';

const router = Router();
router.use(requireAuth);

// GET /items  -> my wardrobe, with cost-per-wear from the item_wear_stats view
router.get('/', async (req, res) => {
  const [rows] = await pool.query(
    `SELECT s.item_id, s.item_name, s.purchase_price, s.wear_count, s.cost_per_wear,
            (SELECT img.image_url FROM item_images img
              WHERE img.item_id = s.item_id
              ORDER BY img.sort_order LIMIT 1) AS image_url,
            EXISTS (SELECT 1 FROM listings l
                     WHERE l.item_id = s.item_id AND l.status = 'active') AS is_listed
     FROM item_wear_stats s
     WHERE s.user_id = ?
     ORDER BY s.item_id DESC`,
    [req.userId]
  );
  res.json(rows);
});

// GET /items/bottom-of-closet  -> the warnings page
// Items I haven't worn in at least my reminder_after_days, longest first,
// plus that number of days so the page can explain the list (or its absence).
router.get('/bottom-of-closet', async (req, res) => {
  const [[settings]] = await pool.query(
    `SELECT COALESCE(
       (SELECT reminder_after_days FROM user_settings WHERE user_id = ?), 30
     ) AS reminder_after_days`,
    [req.userId]
  );
  const [items] = await pool.query(
    `SELECT item_id, item_name, image_url, purchase_price, wear_count,
            cost_per_wear, last_worn_on, days_since_worn, suggested_price
     FROM bottom_of_closet
     WHERE user_id = ?
     ORDER BY days_since_worn DESC`,
    [req.userId]
  );
  res.json({ reminder_after_days: settings.reminder_after_days, items });
});

// GET /items/:id  -> one of my items, with its wear stats, photos and tags
// (must stay below /bottom-of-closet: /:id matches any word, so it would
// otherwise treat "bottom-of-closet" as an id)
router.get('/:id', async (req, res) => {
  // 1. The item and its wear stats. "AND i.user_id = ?" means you only
  //    get the item if you own it, so nobody can open someone else's item.
  const [[item]] = await pool.query(
    `SELECT i.item_id, i.item_name, i.brand, i.category, i.color, i.size,
            i.notes, i.purchase_price,
            s.wear_count, s.cost_per_wear, s.last_worn_on,
            EXISTS (SELECT 1 FROM listings l
                     WHERE l.item_id = i.item_id AND l.status = 'active') AS is_listed
     FROM items i
     JOIN item_wear_stats s ON s.item_id = i.item_id
     WHERE i.item_id = ? AND i.user_id = ?`,
    [req.params.id, req.userId]
  );
  if (!item) return res.status(404).json({ error: 'Item not found' });

  // 2. All of its photos, main photo (sort_order 0) first
  const [images] = await pool.query(
    'SELECT image_url FROM item_images WHERE item_id = ? ORDER BY sort_order',
    [req.params.id]
  );

  // 3. Its tags, through the item_tags join table
  const [tags] = await pool.query(
    `SELECT t.tag_name
     FROM item_tags it
     JOIN tags t ON t.tag_id = it.tag_id
     WHERE it.item_id = ?
     ORDER BY t.tag_name`,
    [req.params.id]
  );

  res.json({
    ...item,
    images: images.map((r) => r.image_url),
    tags: tags.map((r) => r.tag_name),
  });
});

// POST /items
// { item_name, brand, category, color, size, notes, purchase_price, image_urls: [], tags: [] }
router.post('/', async (req, res) => {
  const {
    item_name, brand, category, color, size, notes, purchase_price,
    image_urls = [], tags = [],
  } = req.body;
  if (!item_name) return res.status(400).json({ error: 'Item name is required' });

  const itemId = await withTransaction(async (conn) => {
    const [result] = await conn.query(
      `INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [req.userId, item_name, brand, category, color, size, notes, purchase_price]
    );
    const id = result.insertId;

    for (const [i, url] of image_urls.entries()) {
      await conn.query(
        'INSERT INTO item_images (item_id, image_url, sort_order) VALUES (?, ?, ?)',
        [id, url, i]
      );
    }

    for (const name of tags) {
      // Insert the tag if it's new; either way LAST_INSERT_ID() gives us its id
      const [tag] = await conn.query(
        `INSERT INTO tags (tag_name) VALUES (?)
         ON DUPLICATE KEY UPDATE tag_id = LAST_INSERT_ID(tag_id)`,
        [name.trim().toLowerCase()]
      );
      await conn.query('INSERT IGNORE INTO item_tags (item_id, tag_id) VALUES (?, ?)', [id, tag.insertId]);
    }
    return id;
  });

  res.status(201).json({ item_id: itemId });
});

export default router;