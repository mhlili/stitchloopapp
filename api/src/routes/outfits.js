import { Router } from 'express';
import { pool, withTransaction } from '../db.js';
import { requireAuth } from '../middleware/auth.js';

const router = Router();
router.use(requireAuth);

// GET /outfits  -> my outfit history, newest first, with captions
router.get('/', async (req, res) => {
  const [rows] = await pool.query(
    `SELECT o.outfit_id, o.photo_url, o.worn_on, p.post_id, p.caption
     FROM outfits o
     LEFT JOIN posts p ON p.outfit_id = o.outfit_id
     WHERE o.user_id = ?
     ORDER BY o.worn_on DESC, o.outfit_id DESC`,
    [req.userId]
  );
  res.json(rows);
});

// GET /outfits/:id  -> one of my outfits, with its caption and tagged items
router.get('/:id', async (req, res) => {
  const [[outfit]] = await pool.query(
    `SELECT o.outfit_id, o.photo_url, o.worn_on, p.post_id, p.caption
     FROM outfits o
     LEFT JOIN posts p ON p.outfit_id = o.outfit_id
     WHERE o.outfit_id = ? AND o.user_id = ?`,
    [req.params.id, req.userId]
  );
  if (!outfit) return res.status(404).json({ error: 'Outfit not found' });

  const [items] = await pool.query(
    `SELECT i.item_id, i.item_name,
            (SELECT img.image_url FROM item_images img
              WHERE img.item_id = i.item_id
              ORDER BY img.sort_order LIMIT 1) AS image_url
     FROM outfit_items oi
     JOIN items i ON i.item_id = oi.item_id
     WHERE oi.outfit_id = ?
     ORDER BY i.item_name`,
    [req.params.id]
  );

  res.json({ ...outfit, items });
});

// POST /outfits
// { photo_url, worn_on: 'YYYY-MM-DD', item_ids: [], share: true|false, caption }
router.post('/', async (req, res) => {
  const { photo_url, worn_on, item_ids = [], share = false, caption = null } = req.body;
  if (!photo_url || !worn_on) {
    return res.status(400).json({ error: 'A photo and the date worn are required' });
  }

  const outfitId = await withTransaction(async (conn) => {
    const [result] = await conn.query(
      'INSERT INTO outfits (user_id, photo_url, worn_on) VALUES (?, ?, ?)',
      [req.userId, photo_url, worn_on]
    );
    const id = result.insertId;

    // trg_outfit_items_owner rejects items this user doesn't own,
    // which rolls back the whole outfit
    for (const itemId of item_ids) {
      await conn.query('INSERT INTO outfit_items (outfit_id, item_id) VALUES (?, ?)', [id, itemId]);
    }

    if (share) {
      await conn.query('INSERT INTO posts (outfit_id, caption) VALUES (?, ?)', [id, caption]);
    }
    return id;
  });

  res.status(201).json({ outfit_id: outfitId });
});

// PUT /outfits/:id  { photo_url, caption, item_ids: [] }
// Saves the post editor: the photo, the caption (posting the outfit), and its tags.
router.put('/:id', async (req, res) => {
  const { photo_url, caption, item_ids = [] } = req.body;
  if (!photo_url) return res.status(400).json({ error: 'A photo is required' });
  const cleanCaption = caption?.trim() ? caption.trim() : null;

  const found = await withTransaction(async (conn) => {
    // Lock the outfit row and confirm it's mine
    const [[outfit]] = await conn.query(
      'SELECT outfit_id FROM outfits WHERE outfit_id = ? AND user_id = ? FOR UPDATE',
      [req.params.id, req.userId]
    );
    if (!outfit) return false;

    await conn.query('UPDATE outfits SET photo_url = ? WHERE outfit_id = ?', [photo_url, req.params.id]);

    // Only add and remove the tags that changed. Re-inserting unchanged tags
    // would fail for items that have since been sold, because the trigger
    // only allows tagging items you currently own.
    const [current] = await conn.query(
      'SELECT item_id FROM outfit_items WHERE outfit_id = ?',
      [req.params.id]
    );
    const currentIds = new Set(current.map((r) => r.item_id));
    const wantedIds = new Set(item_ids.map(Number));

    const toRemove = [...currentIds].filter((id) => !wantedIds.has(id));
    const toAdd = [...wantedIds].filter((id) => !currentIds.has(id));

    if (toRemove.length > 0) {
      await conn.query(
        'DELETE FROM outfit_items WHERE outfit_id = ? AND item_id IN (?)',
        [req.params.id, toRemove]
      );
    }
    for (const itemId of toAdd) {
      await conn.query('INSERT INTO outfit_items (outfit_id, item_id) VALUES (?, ?)', [req.params.id, itemId]);
    }

    // Create the post, or update its caption if it already exists
    await conn.query(
      `INSERT INTO posts (outfit_id, caption) VALUES (?, ?) AS new
       ON DUPLICATE KEY UPDATE caption = new.caption`,
      [req.params.id, cleanCaption]
    );
    return true;
  });

  if (!found) return res.status(404).json({ error: 'Outfit not found' });
  res.status(204).end();
});

export default router;