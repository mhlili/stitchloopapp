-- =====================================================================
-- Adds the Bottom of the Closet test items to the EXISTING seed users,
-- without deleting anything. Use this instead of rerunning seed.sql when
-- you've added your own data to a seed user (like ava@seed.test).
--
-- Run AFTER migrate_closet_reminders.sql. Safe to run more than once:
-- an item that already exists for that user is skipped.
-- =====================================================================

INSERT IGNORE INTO tags (tag_name) VALUES ('cozy'), ('denim'), ('going out'), ('summer'), ('vintage'), ('workwear');

-- ava: Black Slip Dress
SET @u = (SELECT user_id FROM users WHERE email = 'ava@seed.test');
SET @new = @u IS NOT NULL AND NOT EXISTS (SELECT 1 FROM items WHERE user_id = @u AND item_name = 'Black Slip Dress');
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at)
SELECT @u, 'Black Slip Dress', 'Aritzia', 'dresses', 'black', 'S', NULL, 68.00,
       DATE_SUB(NOW(), INTERVAL 240 DAY), DATE_SUB(NOW(), INTERVAL 240 DAY)
FROM DUAL WHERE @new;
SET @i = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO item_images (item_id, image_url, sort_order) SELECT @i, 'https://placehold.co/600x600/1E1E1E/FFFFFF/png?text=Black+Slip+Dress', 0 FROM DUAL WHERE @new;
INSERT IGNORE INTO item_tags (item_id, tag_id) SELECT @i, tag_id FROM tags WHERE @new AND tag_name IN ('going out');
INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
SELECT @u, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ava+outfit+Black+Slip+Dress', DATE_SUB(CURDATE(), INTERVAL 70 DAY), DATE_SUB(NOW(), INTERVAL 70 DAY) FROM DUAL WHERE @new;
SET @o = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @o, item_id FROM items WHERE @new AND user_id = @u AND item_name IN ('Black Slip Dress');

-- ava: Denim Shorts
SET @u = (SELECT user_id FROM users WHERE email = 'ava@seed.test');
SET @new = @u IS NOT NULL AND NOT EXISTS (SELECT 1 FROM items WHERE user_id = @u AND item_name = 'Denim Shorts');
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at)
SELECT @u, 'Denim Shorts', 'Levi''s', 'bottoms', 'blue', '27', 'Too small now', 40.00,
       DATE_SUB(NOW(), INTERVAL 300 DAY), DATE_SUB(NOW(), INTERVAL 300 DAY)
FROM DUAL WHERE @new;
SET @i = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO item_images (item_id, image_url, sort_order) SELECT @i, 'https://placehold.co/600x600/7D9CC0/FFFFFF/png?text=Denim+Shorts', 0 FROM DUAL WHERE @new;
INSERT IGNORE INTO item_tags (item_id, tag_id) SELECT @i, tag_id FROM tags WHERE @new AND tag_name IN ('denim', 'summer');

-- ben: Corduroy Jacket
SET @u = (SELECT user_id FROM users WHERE email = 'ben@seed.test');
SET @new = @u IS NOT NULL AND NOT EXISTS (SELECT 1 FROM items WHERE user_id = @u AND item_name = 'Corduroy Jacket');
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at)
SELECT @u, 'Corduroy Jacket', NULL, 'outerwear', 'brown', 'L', 'Thrifted', 30.00,
       DATE_SUB(NOW(), INTERVAL 200 DAY), DATE_SUB(NOW(), INTERVAL 200 DAY)
FROM DUAL WHERE @new;
SET @i = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO item_images (item_id, image_url, sort_order) SELECT @i, 'https://placehold.co/600x600/6B4A2E/FFFFFF/png?text=Corduroy+Jacket', 0 FROM DUAL WHERE @new;
INSERT IGNORE INTO item_tags (item_id, tag_id) SELECT @i, tag_id FROM tags WHERE @new AND tag_name IN ('vintage');
INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
SELECT @u, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ben+outfit+Corduroy+Jacket', DATE_SUB(CURDATE(), INTERVAL 40 DAY), DATE_SUB(NOW(), INTERVAL 40 DAY) FROM DUAL WHERE @new;
SET @o = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @o, item_id FROM items WHERE @new AND user_id = @u AND item_name IN ('Corduroy Jacket', 'Black Track Pants');

-- chloe: Satin Midi Skirt
SET @u = (SELECT user_id FROM users WHERE email = 'chloe@seed.test');
SET @new = @u IS NOT NULL AND NOT EXISTS (SELECT 1 FROM items WHERE user_id = @u AND item_name = 'Satin Midi Skirt');
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at)
SELECT @u, 'Satin Midi Skirt', 'Zara', 'bottoms', 'green', 'S', NULL, 35.00,
       DATE_SUB(NOW(), INTERVAL 150 DAY), DATE_SUB(NOW(), INTERVAL 150 DAY)
FROM DUAL WHERE @new;
SET @i = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO item_images (item_id, image_url, sort_order) SELECT @i, 'https://placehold.co/600x600/3E6B4F/FFFFFF/png?text=Satin+Midi+Skirt', 0 FROM DUAL WHERE @new;
INSERT IGNORE INTO item_tags (item_id, tag_id) SELECT @i, tag_id FROM tags WHERE @new AND tag_name IN ('going out');
INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
SELECT @u, 'https://placehold.co/600x800/EEEEEE/555555/png?text=chloe+outfit+Satin+Midi+Skirt', DATE_SUB(CURDATE(), INTERVAL 50 DAY), DATE_SUB(NOW(), INTERVAL 50 DAY) FROM DUAL WHERE @new;
SET @o = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @o, item_id FROM items WHERE @new AND user_id = @u AND item_name IN ('Satin Midi Skirt', 'Lace Trimmed Top');

-- dev: Wool Overcoat
SET @u = (SELECT user_id FROM users WHERE email = 'dev@seed.test');
SET @new = @u IS NOT NULL AND NOT EXISTS (SELECT 1 FROM items WHERE user_id = @u AND item_name = 'Wool Overcoat');
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at)
SELECT @u, 'Wool Overcoat', NULL, 'outerwear', 'grey', 'M', 'Needs dry cleaning', 120.00,
       DATE_SUB(NOW(), INTERVAL 330 DAY), DATE_SUB(NOW(), INTERVAL 330 DAY)
FROM DUAL WHERE @new;
SET @i = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO item_images (item_id, image_url, sort_order) SELECT @i, 'https://placehold.co/600x600/5A5A5A/FFFFFF/png?text=Wool+Overcoat', 0 FROM DUAL WHERE @new;
INSERT IGNORE INTO item_tags (item_id, tag_id) SELECT @i, tag_id FROM tags WHERE @new AND tag_name IN ('workwear');

-- ella: Silk Scarf
SET @u = (SELECT user_id FROM users WHERE email = 'ella@seed.test');
SET @new = @u IS NOT NULL AND NOT EXISTS (SELECT 1 FROM items WHERE user_id = @u AND item_name = 'Silk Scarf');
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at)
SELECT @u, 'Silk Scarf', NULL, 'accessories', 'red', 'OS', NULL, 20.00,
       DATE_SUB(NOW(), INTERVAL 180 DAY), DATE_SUB(NOW(), INTERVAL 180 DAY)
FROM DUAL WHERE @new;
SET @i = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO item_images (item_id, image_url, sort_order) SELECT @i, 'https://placehold.co/600x600/9C2F3A/FFFFFF/png?text=Silk+Scarf', 0 FROM DUAL WHERE @new;
INSERT IGNORE INTO item_tags (item_id, tag_id) SELECT @i, tag_id FROM tags WHERE @new AND tag_name IN ('vintage');
INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
SELECT @u, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ella+outfit+Silk+Scarf', DATE_SUB(CURDATE(), INTERVAL 90 DAY), DATE_SUB(NOW(), INTERVAL 90 DAY) FROM DUAL WHERE @new;
SET @o = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @o, item_id FROM items WHERE @new AND user_id = @u AND item_name IN ('Silk Scarf', 'Floral Midi Skirt');

-- finn: Graphic Hoodie
SET @u = (SELECT user_id FROM users WHERE email = 'finn@seed.test');
SET @new = @u IS NOT NULL AND NOT EXISTS (SELECT 1 FROM items WHERE user_id = @u AND item_name = 'Graphic Hoodie');
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at)
SELECT @u, 'Graphic Hoodie', 'Champion', 'tops', 'green', 'L', NULL, 50.00,
       DATE_SUB(NOW(), INTERVAL 260 DAY), DATE_SUB(NOW(), INTERVAL 260 DAY)
FROM DUAL WHERE @new;
SET @i = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO item_images (item_id, image_url, sort_order) SELECT @i, 'https://placehold.co/600x600/2F5D3A/FFFFFF/png?text=Graphic+Hoodie', 0 FROM DUAL WHERE @new;
INSERT IGNORE INTO item_tags (item_id, tag_id) SELECT @i, tag_id FROM tags WHERE @new AND tag_name IN ('cozy');
INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
SELECT @u, 'https://placehold.co/600x800/EEEEEE/555555/png?text=finn+outfit+Graphic+Hoodie', DATE_SUB(CURDATE(), INTERVAL 60 DAY), DATE_SUB(NOW(), INTERVAL 60 DAY) FROM DUAL WHERE @new;
SET @o = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @o, item_id FROM items WHERE @new AND user_id = @u AND item_name IN ('Graphic Hoodie', 'Olive Chinos');

-- Check: every seed user's Bottom of the Closet
SELECT u.username, b.item_name, b.days_since_worn, b.reminder_after_days, b.suggested_price
FROM bottom_of_closet b JOIN users u ON u.user_id = b.user_id
WHERE u.email LIKE '%@seed.test'
ORDER BY u.username, b.days_since_worn DESC;
