-- =====================================================================
-- Wardrobe queries: the SQL behind the Wardrobe tab, the item detail
-- page and the edit screen (api/src/routes/items.js)
-- Run in Workbench with the seed data and maggie_setup.sql loaded.
-- Run step 0 first. Steps 3, 4 and 5 change data, so they run inside a
-- transaction and end with ROLLBACK: nothing is saved.
-- =====================================================================

-- 0. Test values: the logged-in user and the item being opened
SELECT user_id INTO @user FROM users WHERE email = 'maggie@test.com';
SELECT item_id INTO @item FROM items
WHERE user_id = @user AND item_name = 'Leather Loafers';

-- 1. GET /items: the Wardrobe grid.
--    Wear count and cost per wear come from the item_wear_stats view;
--    is_listed is 1 when the item has an active listing.
--    Expected: Maggie's 14 items, newest first, e.g.
--    Leather Loafers | 140.00 | 3 wears | 46.67 per wear | is_listed 0
--    Never-worn items have a NULL cost_per_wear (NULLIF avoids dividing by 0).
SELECT s.item_id, s.item_name, s.purchase_price, s.wear_count, s.cost_per_wear,
       (SELECT img.image_url FROM item_images img
         WHERE img.item_id = s.item_id
         ORDER BY img.sort_order LIMIT 1) AS image_url,
       EXISTS (SELECT 1 FROM listings l
                WHERE l.item_id = s.item_id AND l.status = 'active') AS is_listed
FROM item_wear_stats s
WHERE s.user_id = @user
ORDER BY s.item_id DESC;

-- 2. GET /items/:id: the item detail page, as three queries.
--    AND i.user_id = @user means you only get the item if you own it;
--    for someone else's item this returns no rows (the API sends a 404).
--    Expected: Leather Loafers | Dr. Martens | shoes | black | 8 | NULL notes
--              | 140.00 | 3 wears | 46.67 | last worn 2026-11-22 | is_listed 0
SELECT i.item_id, i.item_name, i.brand, i.category, i.color, i.size,
       i.notes, i.purchase_price,
       s.wear_count, s.cost_per_wear, s.last_worn_on,
       EXISTS (SELECT 1 FROM listings l
                WHERE l.item_id = i.item_id AND l.status = 'active') AS is_listed
FROM items i
JOIN item_wear_stats s ON s.item_id = i.item_id
WHERE i.item_id = @item AND i.user_id = @user;

--    Its photos, main photo (sort_order 0) first. Expected: 1 placeholder URL
SELECT image_url FROM item_images
WHERE item_id = @item
ORDER BY sort_order;

--    Its tags, through the item_tags join table. Expected: workwear
SELECT t.tag_name
FROM item_tags it
JOIN tags t ON t.tag_id = it.tag_id
WHERE it.item_id = @item
ORDER BY t.tag_name;

-- 3. PATCH /items/:id: save the edit form.
--    The form sends every field; blank fields are saved as NULL.
--    Expected inside the transaction: color 'dark brown', notes 'Runs small'.
--    After ROLLBACK: back to 'black' and NULL.
START TRANSACTION;
UPDATE items
SET item_name = 'Leather Loafers', brand = 'Dr. Martens', category = 'shoes',
    color = 'dark brown', size = '8', notes = 'Runs small', purchase_price = 140.00
WHERE item_id = @item AND user_id = @user;
SELECT item_name, color, notes FROM items WHERE item_id = @item;
ROLLBACK;
SELECT item_name, color, notes FROM items WHERE item_id = @item;

-- 4. PUT /items/:id/tags: replace the item's tags, as one transaction.
--    Delete the old links, then insert each tag (or reuse it if the name
--    already exists) and link it. Expected inside: fall, workwear.
--    After ROLLBACK: only workwear. (The API runs this with withTransaction
--    and COMMITs instead.)
START TRANSACTION;
DELETE FROM item_tags WHERE item_id = @item;
INSERT INTO tags (tag_name) VALUES ('workwear')
  ON DUPLICATE KEY UPDATE tag_id = LAST_INSERT_ID(tag_id);
INSERT INTO item_tags (item_id, tag_id) VALUES (@item, LAST_INSERT_ID());
INSERT INTO tags (tag_name) VALUES ('fall')
  ON DUPLICATE KEY UPDATE tag_id = LAST_INSERT_ID(tag_id);
INSERT INTO item_tags (item_id, tag_id) VALUES (@item, LAST_INSERT_ID());
SELECT t.tag_name FROM item_tags it JOIN tags t ON t.tag_id = it.tag_id
WHERE it.item_id = @item ORDER BY t.tag_name;
ROLLBACK;
SELECT t.tag_name FROM item_tags it JOIN tags t ON t.tag_id = it.tag_id
WHERE it.item_id = @item ORDER BY t.tag_name;

-- 5. PUT /items/:id/images: replace the item's photos, as one transaction.
--    The list order becomes sort_order, so the first photo (0) is the main one.
--    Expected inside: 2 rows, the new photo at sort_order 0.
--    After ROLLBACK: the original single photo.
START TRANSACTION;
DELETE FROM item_images WHERE item_id = @item;
INSERT INTO item_images (item_id, image_url, sort_order)
VALUES (@item, 'https://example.com/new-main-photo.jpg', 0),
       (@item, 'https://placehold.co/600x600/222222/FFFFFF/png?text=Leather+Loafers', 1);
SELECT image_url, sort_order FROM item_images WHERE item_id = @item ORDER BY sort_order;
ROLLBACK;
SELECT image_url, sort_order FROM item_images WHERE item_id = @item ORDER BY sort_order;
