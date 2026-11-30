-- =====================================================================
-- Stitch Loop: fake seed data for testing
-- Run AFTER schema.sql, in MySQL Workbench (with the tunnel open).
--
-- Safe to re-run: it first deletes only the seed users (emails ending in
-- @seed.test) and everything that depends on them, then recreates them.
-- Other people's test data is left alone.
--
-- Every seed user logs in with password: pass123
--   ava@seed.test  ben@seed.test  chloe@seed.test
--   dev@seed.test  ella@seed.test finn@seed.test
-- =====================================================================

-- Workbench blocks DELETEs that don't filter on a key column; allow them for this script
SET SQL_SAFE_UPDATES = 0;

-- ---------------------------------------------------------------------
-- 1. Remove old seed data (order matters: commerce tables RESTRICT deletes)
-- ---------------------------------------------------------------------
DELETE t FROM transactions t
JOIN listings l ON l.listing_id = t.listing_id
JOIN items i    ON i.item_id = l.item_id
WHERE t.buyer_id  IN (SELECT user_id FROM users WHERE email LIKE '%@seed.test')
   OR t.seller_id IN (SELECT user_id FROM users WHERE email LIKE '%@seed.test')
   OR l.user_id   IN (SELECT user_id FROM users WHERE email LIKE '%@seed.test')
   OR i.user_id   IN (SELECT user_id FROM users WHERE email LIKE '%@seed.test');

DELETE l FROM listings l
JOIN items i ON i.item_id = l.item_id
WHERE l.user_id IN (SELECT user_id FROM users WHERE email LIKE '%@seed.test')
   OR i.user_id IN (SELECT user_id FROM users WHERE email LIKE '%@seed.test');

-- Cascades to settings, follows, notifications, items (and their images,
-- tags, outfit tags), outfits, posts, likes and saves
DELETE FROM users WHERE email LIKE '%@seed.test';

-- ---------------------------------------------------------------------
-- 2. Users and settings
-- ---------------------------------------------------------------------
INSERT INTO users (username, email, password_hash, profile_photo_url, created_at) VALUES ('ava_wears', 'ava@seed.test', '$2b$10$wLK9Cw1xJZ7iw6Njk97fwO4DNiuEOYWzDiWcLDo7IUpVR/HnKxpei', 'https://placehold.co/300x300/8E6C8A/FFFFFF/png?text=A', DATE_SUB(NOW(), INTERVAL 420 DAY));
SET @u_0 = LAST_INSERT_ID();
INSERT INTO user_settings (user_id, address_line1, city, state, postal_code, country, reminder_after_days) VALUES (@u_0, '12 Bleecker St', 'New York', 'NY', '10012', 'USA', 30);

INSERT INTO users (username, email, password_hash, profile_photo_url, created_at) VALUES ('ben.thrifts', 'ben@seed.test', '$2b$10$wLK9Cw1xJZ7iw6Njk97fwO4DNiuEOYWzDiWcLDo7IUpVR/HnKxpei', 'https://placehold.co/300x300/4A6B8A/FFFFFF/png?text=B', DATE_SUB(NOW(), INTERVAL 410 DAY));
SET @u_1 = LAST_INSERT_ID();
INSERT INTO user_settings (user_id, address_line1, city, state, postal_code, country, reminder_after_days) VALUES (@u_1, '480 Court St', 'Brooklyn', 'NY', '11231', 'USA', 14);

INSERT INTO users (username, email, password_hash, profile_photo_url, created_at) VALUES ('chloe_closet', 'chloe@seed.test', '$2b$10$wLK9Cw1xJZ7iw6Njk97fwO4DNiuEOYWzDiWcLDo7IUpVR/HnKxpei', 'https://placehold.co/300x300/B5654A/FFFFFF/png?text=C', DATE_SUB(NOW(), INTERVAL 400 DAY));
SET @u_2 = LAST_INSERT_ID();
INSERT INTO user_settings (user_id, address_line1, city, state, postal_code, country, reminder_after_days) VALUES (@u_2, '77 Elm St', 'Jersey City', 'NJ', '07302', 'USA', 30);

INSERT INTO users (username, email, password_hash, profile_photo_url, created_at) VALUES ('dev_denim', 'dev@seed.test', '$2b$10$wLK9Cw1xJZ7iw6Njk97fwO4DNiuEOYWzDiWcLDo7IUpVR/HnKxpei', 'https://placehold.co/300x300/3B5B7A/FFFFFF/png?text=D', DATE_SUB(NOW(), INTERVAL 390 DAY));
SET @u_3 = LAST_INSERT_ID();
INSERT INTO user_settings (user_id, address_line1, city, state, postal_code, country, reminder_after_days) VALUES (@u_3, '301 W 110th St', 'New York', 'NY', '10026', 'USA', 21);

INSERT INTO users (username, email, password_hash, profile_photo_url, created_at) VALUES ('ella.vintage', 'ella@seed.test', '$2b$10$wLK9Cw1xJZ7iw6Njk97fwO4DNiuEOYWzDiWcLDo7IUpVR/HnKxpei', 'https://placehold.co/300x300/A08850/FFFFFF/png?text=E', DATE_SUB(NOW(), INTERVAL 380 DAY));
SET @u_4 = LAST_INSERT_ID();
INSERT INTO user_settings (user_id, address_line1, city, state, postal_code, country, reminder_after_days) VALUES (@u_4, '9 Grove St', 'Hoboken', 'NJ', '07030', 'USA', 30);

INSERT INTO users (username, email, password_hash, profile_photo_url, created_at) VALUES ('finn_fits', 'finn@seed.test', '$2b$10$wLK9Cw1xJZ7iw6Njk97fwO4DNiuEOYWzDiWcLDo7IUpVR/HnKxpei', 'https://placehold.co/300x300/556B4F/FFFFFF/png?text=F', DATE_SUB(NOW(), INTERVAL 370 DAY));
SET @u_5 = LAST_INSERT_ID();
INSERT INTO user_settings (user_id, address_line1, city, state, postal_code, country, reminder_after_days) VALUES (@u_5, '55 Water St', 'Brooklyn', 'NY', '11201', 'USA', 45);

-- ---------------------------------------------------------------------
-- 3. Follows (one-directional)
-- ---------------------------------------------------------------------
INSERT INTO follows (follower_id, following_id, created_at) VALUES
    (@u_0, @u_1, DATE_SUB(NOW(), INTERVAL 102 DAY)),
    (@u_0, @u_2, DATE_SUB(NOW(), INTERVAL 58 DAY)),
    (@u_0, @u_4, DATE_SUB(NOW(), INTERVAL 121 DAY)),
    (@u_1, @u_0, DATE_SUB(NOW(), INTERVAL 186 DAY)),
    (@u_1, @u_3, DATE_SUB(NOW(), INTERVAL 32 DAY)),
    (@u_2, @u_0, DATE_SUB(NOW(), INTERVAL 38 DAY)),
    (@u_2, @u_1, DATE_SUB(NOW(), INTERVAL 157 DAY)),
    (@u_2, @u_4, DATE_SUB(NOW(), INTERVAL 44 DAY)),
    (@u_2, @u_5, DATE_SUB(NOW(), INTERVAL 113 DAY)),
    (@u_3, @u_0, DATE_SUB(NOW(), INTERVAL 169 DAY)),
    (@u_3, @u_5, DATE_SUB(NOW(), INTERVAL 34 DAY)),
    (@u_4, @u_2, DATE_SUB(NOW(), INTERVAL 149 DAY)),
    (@u_4, @u_0, DATE_SUB(NOW(), INTERVAL 74 DAY)),
    (@u_4, @u_5, DATE_SUB(NOW(), INTERVAL 29 DAY)),
    (@u_5, @u_4, DATE_SUB(NOW(), INTERVAL 42 DAY)),
    (@u_5, @u_2, DATE_SUB(NOW(), INTERVAL 131 DAY));

-- ---------------------------------------------------------------------
-- 4. Items, with one photo each
--    acquired_at is in the past so older outfits count as wears
-- ---------------------------------------------------------------------
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_0, 'Flower Print Dress', 'Zara', 'dresses', 'cream', 'M', NULL, 15.00, DATE_SUB(NOW(), INTERVAL 200 DAY), DATE_SUB(NOW(), INTERVAL 200 DAY));
SET @i_0 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_0, 'https://placehold.co/600x600/D9C7B0/222222/png?text=Flower+Print+Dress', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_0, 'Grey Tank Top', 'Uniqlo', 'tops', 'grey', 'S', NULL, 10.00, DATE_SUB(NOW(), INTERVAL 150 DAY), DATE_SUB(NOW(), INTERVAL 150 DAY));
SET @i_1 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_1, 'https://placehold.co/600x600/8C8C8C/FFFFFF/png?text=Grey+Tank+Top', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_0, 'Green Cargo Pants', 'Dickies', 'bottoms', 'olive', '28', 'Hem is slightly frayed', 27.00, DATE_SUB(NOW(), INTERVAL 180 DAY), DATE_SUB(NOW(), INTERVAL 180 DAY));
SET @i_2 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_2, 'https://placehold.co/600x600/5E6B3A/FFFFFF/png?text=Green+Cargo+Pants', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_0, 'Beige Windbreaker', NULL, 'outerwear', 'beige', 'M', 'Thrifted', 18.00, DATE_SUB(NOW(), INTERVAL 120 DAY), DATE_SUB(NOW(), INTERVAL 120 DAY));
SET @i_3 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_3, 'https://placehold.co/600x600/C8B48C/222222/png?text=Beige+Windbreaker', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_0, 'Pink Sweater', 'Aritzia', 'tops', 'pink', 'M', NULL, 45.00, DATE_SUB(NOW(), INTERVAL 12 DAY), DATE_SUB(NOW(), INTERVAL 12 DAY));
SET @i_4 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_4, 'https://placehold.co/600x600/E3A9B8/222222/png?text=Pink+Sweater', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_1, 'Black Track Pants', 'Adidas', 'bottoms', 'black', 'L', NULL, 40.00, DATE_SUB(NOW(), INTERVAL 160 DAY), DATE_SUB(NOW(), INTERVAL 160 DAY));
SET @i_5 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_5, 'https://placehold.co/600x600/222222/FFFFFF/png?text=Black+Track+Pants', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_1, 'White Graphic Tee', NULL, 'tops', 'white', 'L', 'Thrifted, 90s print', 8.00, DATE_SUB(NOW(), INTERVAL 140 DAY), DATE_SUB(NOW(), INTERVAL 140 DAY));
SET @i_6 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_6, 'https://placehold.co/600x600/BBBBBB/222222/png?text=White+Graphic+Tee', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_1, 'Green Windbreaker', 'Patagonia', 'outerwear', 'green', 'L', NULL, 90.00, DATE_SUB(NOW(), INTERVAL 300 DAY), DATE_SUB(NOW(), INTERVAL 300 DAY));
SET @i_7 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_7, 'https://placehold.co/600x600/2F5D4A/FFFFFF/png?text=Green+Windbreaker', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_1, 'Grey Hoodie', 'Champion', 'tops', 'grey', 'XL', NULL, 35.00, DATE_SUB(NOW(), INTERVAL 100 DAY), DATE_SUB(NOW(), INTERVAL 100 DAY));
SET @i_8 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_8, 'https://placehold.co/600x600/777777/FFFFFF/png?text=Grey+Hoodie', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_2, 'Lace Trimmed Top', NULL, 'tops', 'white', 'S', 'Hand wash only', 12.00, DATE_SUB(NOW(), INTERVAL 90 DAY), DATE_SUB(NOW(), INTERVAL 90 DAY));
SET @i_9 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_9, 'https://placehold.co/600x600/CFC6BE/222222/png?text=Lace+Trimmed+Top', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_2, 'Black Mini Skirt', 'Zara', 'bottoms', 'black', 'S', NULL, 25.00, DATE_SUB(NOW(), INTERVAL 110 DAY), DATE_SUB(NOW(), INTERVAL 110 DAY));
SET @i_10 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_10, 'https://placehold.co/600x600/1E1E1E/FFFFFF/png?text=Black+Mini+Skirt', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_2, 'Red Tee', 'Uniqlo', 'tops', 'red', 'S', NULL, 10.00, DATE_SUB(NOW(), INTERVAL 60 DAY), DATE_SUB(NOW(), INTERVAL 60 DAY));
SET @i_11 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_11, 'https://placehold.co/600x600/A63A32/FFFFFF/png?text=Red+Tee', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_2, 'Fleece Collared Shirt', 'Patagonia', 'outerwear', 'cream', 'M', NULL, 60.00, DATE_SUB(NOW(), INTERVAL 200 DAY), DATE_SUB(NOW(), INTERVAL 200 DAY));
SET @i_12 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_12, 'https://placehold.co/600x600/D8D0BC/222222/png?text=Fleece+Collared+Shirt', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_3, 'Light Wash Jeans', 'Levi''s', 'bottoms', 'blue', '32', NULL, 70.00, DATE_SUB(NOW(), INTERVAL 365 DAY), DATE_SUB(NOW(), INTERVAL 365 DAY));
SET @i_13 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_13, 'https://placehold.co/600x600/7D9CC0/FFFFFF/png?text=Light+Wash+Jeans', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_3, 'Denim Jacket', 'Levi''s', 'outerwear', 'blue', 'M', NULL, 80.00, DATE_SUB(NOW(), INTERVAL 250 DAY), DATE_SUB(NOW(), INTERVAL 250 DAY));
SET @i_14 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_14, 'https://placehold.co/600x600/3E5F8A/FFFFFF/png?text=Denim+Jacket', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_3, 'Navy Crewneck', 'J.Crew', 'tops', 'navy', 'M', NULL, 40.00, DATE_SUB(NOW(), INTERVAL 80 DAY), DATE_SUB(NOW(), INTERVAL 80 DAY));
SET @i_15 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_15, 'https://placehold.co/600x600/26324F/FFFFFF/png?text=Navy+Crewneck', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_3, 'Plaid Flannel', NULL, 'tops', 'red', 'L', 'Thrifted', 14.00, DATE_SUB(NOW(), INTERVAL 45 DAY), DATE_SUB(NOW(), INTERVAL 45 DAY));
SET @i_16 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_16, 'https://placehold.co/600x600/8A3B33/FFFFFF/png?text=Plaid+Flannel', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_4, 'Floral Midi Skirt', NULL, 'bottoms', 'yellow', 'S', 'Thrifted', 16.00, DATE_SUB(NOW(), INTERVAL 220 DAY), DATE_SUB(NOW(), INTERVAL 220 DAY));
SET @i_17 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_17, 'https://placehold.co/600x600/D9B24A/222222/png?text=Floral+Midi+Skirt', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_4, 'Cream Cardigan', 'Madewell', 'tops', 'cream', 'S', NULL, 55.00, DATE_SUB(NOW(), INTERVAL 130 DAY), DATE_SUB(NOW(), INTERVAL 130 DAY));
SET @i_18 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_18, 'https://placehold.co/600x600/E6DCC6/222222/png?text=Cream+Cardigan', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_4, 'Brown Leather Boots', 'Dr. Martens', 'shoes', 'brown', '7', 'Resoled once', 150.00, DATE_SUB(NOW(), INTERVAL 400 DAY), DATE_SUB(NOW(), INTERVAL 400 DAY));
SET @i_19 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_19, 'https://placehold.co/600x600/5C3A21/FFFFFF/png?text=Brown+Leather+Boots', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_4, 'Striped Button-Up', NULL, 'tops', 'blue', 'M', NULL, 9.00, DATE_SUB(NOW(), INTERVAL 70 DAY), DATE_SUB(NOW(), INTERVAL 70 DAY));
SET @i_20 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_20, 'https://placehold.co/600x600/6F8FB5/FFFFFF/png?text=Striped+Button-Up', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_5, 'Black Puffer', 'Uniqlo', 'outerwear', 'black', 'M', NULL, 80.00, DATE_SUB(NOW(), INTERVAL 300 DAY), DATE_SUB(NOW(), INTERVAL 300 DAY));
SET @i_21 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_21, 'https://placehold.co/600x600/2A2A2A/FFFFFF/png?text=Black+Puffer', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_5, 'Olive Chinos', 'Gap', 'bottoms', 'olive', '30', NULL, 45.00, DATE_SUB(NOW(), INTERVAL 150 DAY), DATE_SUB(NOW(), INTERVAL 150 DAY));
SET @i_22 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_22, 'https://placehold.co/600x600/6B6B3E/FFFFFF/png?text=Olive+Chinos', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_5, 'White Sneakers', 'Converse', 'shoes', 'white', '10', NULL, 60.00, DATE_SUB(NOW(), INTERVAL 200 DAY), DATE_SUB(NOW(), INTERVAL 200 DAY));
SET @i_23 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_23, 'https://placehold.co/600x600/DDDDDD/222222/png?text=White+Sneakers', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_5, 'Oversized Band Tee', NULL, 'tops', 'black', 'L', 'Thrifted', 7.00, DATE_SUB(NOW(), INTERVAL 50 DAY), DATE_SUB(NOW(), INTERVAL 50 DAY));
SET @i_24 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_24, 'https://placehold.co/600x600/333333/FFFFFF/png?text=Oversized+Band+Tee', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_0, 'Black Slip Dress', 'Aritzia', 'dresses', 'black', 'S', NULL, 68.00, DATE_SUB(NOW(), INTERVAL 240 DAY), DATE_SUB(NOW(), INTERVAL 240 DAY));
SET @i_25 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_25, 'https://placehold.co/600x600/1E1E1E/FFFFFF/png?text=Black+Slip+Dress', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_0, 'Denim Shorts', 'Levi''s', 'bottoms', 'blue', '27', 'Too small now', 40.00, DATE_SUB(NOW(), INTERVAL 300 DAY), DATE_SUB(NOW(), INTERVAL 300 DAY));
SET @i_26 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_26, 'https://placehold.co/600x600/7D9CC0/FFFFFF/png?text=Denim+Shorts', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_1, 'Corduroy Jacket', NULL, 'outerwear', 'brown', 'L', 'Thrifted', 30.00, DATE_SUB(NOW(), INTERVAL 200 DAY), DATE_SUB(NOW(), INTERVAL 200 DAY));
SET @i_27 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_27, 'https://placehold.co/600x600/6B4A2E/FFFFFF/png?text=Corduroy+Jacket', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_2, 'Satin Midi Skirt', 'Zara', 'bottoms', 'green', 'S', NULL, 35.00, DATE_SUB(NOW(), INTERVAL 150 DAY), DATE_SUB(NOW(), INTERVAL 150 DAY));
SET @i_28 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_28, 'https://placehold.co/600x600/3E6B4F/FFFFFF/png?text=Satin+Midi+Skirt', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_3, 'Wool Overcoat', NULL, 'outerwear', 'grey', 'M', 'Needs dry cleaning', 120.00, DATE_SUB(NOW(), INTERVAL 330 DAY), DATE_SUB(NOW(), INTERVAL 330 DAY));
SET @i_29 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_29, 'https://placehold.co/600x600/5A5A5A/FFFFFF/png?text=Wool+Overcoat', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_4, 'Silk Scarf', NULL, 'accessories', 'red', 'OS', NULL, 20.00, DATE_SUB(NOW(), INTERVAL 180 DAY), DATE_SUB(NOW(), INTERVAL 180 DAY));
SET @i_30 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_30, 'https://placehold.co/600x600/9C2F3A/FFFFFF/png?text=Silk+Scarf', 0);
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at) VALUES (@u_5, 'Graphic Hoodie', 'Champion', 'tops', 'green', 'L', NULL, 50.00, DATE_SUB(NOW(), INTERVAL 260 DAY), DATE_SUB(NOW(), INTERVAL 260 DAY));
SET @i_31 = LAST_INSERT_ID();
INSERT INTO item_images (item_id, image_url, sort_order) VALUES (@i_31, 'https://placehold.co/600x600/2F5D3A/FFFFFF/png?text=Graphic+Hoodie', 0);

-- ---------------------------------------------------------------------
-- 5. Tags
-- ---------------------------------------------------------------------
INSERT INTO tags (tag_name) VALUES ('basics'), ('cozy'), ('denim'), ('going out'), ('outdoors'), ('sporty'), ('summer'), ('vintage'), ('workwear')
    ON DUPLICATE KEY UPDATE tag_name = tag_name;
INSERT INTO item_tags (item_id, tag_id)
SELECT @i_0, tag_id FROM tags WHERE tag_name = 'vintage'
UNION ALL SELECT @i_0, tag_id FROM tags WHERE tag_name = 'summer'
UNION ALL SELECT @i_1, tag_id FROM tags WHERE tag_name = 'basics'
UNION ALL SELECT @i_2, tag_id FROM tags WHERE tag_name = 'workwear'
UNION ALL SELECT @i_3, tag_id FROM tags WHERE tag_name = 'vintage'
UNION ALL SELECT @i_3, tag_id FROM tags WHERE tag_name = 'outdoors'
UNION ALL SELECT @i_4, tag_id FROM tags WHERE tag_name = 'cozy'
UNION ALL SELECT @i_5, tag_id FROM tags WHERE tag_name = 'sporty'
UNION ALL SELECT @i_6, tag_id FROM tags WHERE tag_name = 'basics'
UNION ALL SELECT @i_6, tag_id FROM tags WHERE tag_name = 'vintage'
UNION ALL SELECT @i_7, tag_id FROM tags WHERE tag_name = 'outdoors'
UNION ALL SELECT @i_8, tag_id FROM tags WHERE tag_name = 'cozy'
UNION ALL SELECT @i_8, tag_id FROM tags WHERE tag_name = 'basics'
UNION ALL SELECT @i_9, tag_id FROM tags WHERE tag_name = 'vintage'
UNION ALL SELECT @i_10, tag_id FROM tags WHERE tag_name = 'going out'
UNION ALL SELECT @i_11, tag_id FROM tags WHERE tag_name = 'basics'
UNION ALL SELECT @i_11, tag_id FROM tags WHERE tag_name = 'summer'
UNION ALL SELECT @i_12, tag_id FROM tags WHERE tag_name = 'cozy'
UNION ALL SELECT @i_12, tag_id FROM tags WHERE tag_name = 'outdoors'
UNION ALL SELECT @i_13, tag_id FROM tags WHERE tag_name = 'denim'
UNION ALL SELECT @i_13, tag_id FROM tags WHERE tag_name = 'basics'
UNION ALL SELECT @i_14, tag_id FROM tags WHERE tag_name = 'denim'
UNION ALL SELECT @i_14, tag_id FROM tags WHERE tag_name = 'vintage'
UNION ALL SELECT @i_15, tag_id FROM tags WHERE tag_name = 'basics'
UNION ALL SELECT @i_15, tag_id FROM tags WHERE tag_name = 'workwear'
UNION ALL SELECT @i_16, tag_id FROM tags WHERE tag_name = 'cozy'
UNION ALL SELECT @i_16, tag_id FROM tags WHERE tag_name = 'vintage'
UNION ALL SELECT @i_17, tag_id FROM tags WHERE tag_name = 'vintage'
UNION ALL SELECT @i_17, tag_id FROM tags WHERE tag_name = 'summer'
UNION ALL SELECT @i_18, tag_id FROM tags WHERE tag_name = 'cozy'
UNION ALL SELECT @i_19, tag_id FROM tags WHERE tag_name = 'vintage'
UNION ALL SELECT @i_20, tag_id FROM tags WHERE tag_name = 'workwear'
UNION ALL SELECT @i_20, tag_id FROM tags WHERE tag_name = 'vintage'
UNION ALL SELECT @i_21, tag_id FROM tags WHERE tag_name = 'outdoors'
UNION ALL SELECT @i_21, tag_id FROM tags WHERE tag_name = 'cozy'
UNION ALL SELECT @i_22, tag_id FROM tags WHERE tag_name = 'workwear'
UNION ALL SELECT @i_23, tag_id FROM tags WHERE tag_name = 'basics'
UNION ALL SELECT @i_24, tag_id FROM tags WHERE tag_name = 'vintage'
UNION ALL SELECT @i_25, tag_id FROM tags WHERE tag_name = 'going out'
UNION ALL SELECT @i_26, tag_id FROM tags WHERE tag_name = 'denim'
UNION ALL SELECT @i_26, tag_id FROM tags WHERE tag_name = 'summer'
UNION ALL SELECT @i_27, tag_id FROM tags WHERE tag_name = 'vintage'
UNION ALL SELECT @i_28, tag_id FROM tags WHERE tag_name = 'going out'
UNION ALL SELECT @i_29, tag_id FROM tags WHERE tag_name = 'workwear'
UNION ALL SELECT @i_30, tag_id FROM tags WHERE tag_name = 'vintage'
UNION ALL SELECT @i_31, tag_id FROM tags WHERE tag_name = 'cozy';

-- ---------------------------------------------------------------------
-- 6. Outfits, their tagged items, and posts
--    (inserted before any purchases, so every tagged item is owned by
--    the outfit's user, as trg_outfit_items_owner requires)
-- ---------------------------------------------------------------------
INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_0, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ava+outfit+1', DATE_SUB(CURDATE(), INTERVAL 3 DAY), DATE_SUB(NOW(), INTERVAL 3 DAY));
SET @o_0 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_0, @i_1), (@o_0, @i_2);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_0, 'cargo season never ends', DATE_SUB(NOW(), INTERVAL 3 DAY));
SET @p_0 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_0, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ava+outfit+2', DATE_SUB(CURDATE(), INTERVAL 10 DAY), DATE_SUB(NOW(), INTERVAL 10 DAY));
SET @o_1 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_1, @i_0);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_1, 'first sunny day of the year', DATE_SUB(NOW(), INTERVAL 10 DAY));
SET @p_1 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_0, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ava+outfit+3', DATE_SUB(CURDATE(), INTERVAL 18 DAY), DATE_SUB(NOW(), INTERVAL 18 DAY));
SET @o_2 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_2, @i_1), (@o_2, @i_2);

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_0, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ava+outfit+4', DATE_SUB(CURDATE(), INTERVAL 30 DAY), DATE_SUB(NOW(), INTERVAL 30 DAY));
SET @o_3 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_3, @i_0), (@o_3, @i_1);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_3, 'dress over a tank, always', DATE_SUB(NOW(), INTERVAL 30 DAY));
SET @p_3 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_0, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ava+outfit+5', DATE_SUB(CURDATE(), INTERVAL 95 DAY), DATE_SUB(NOW(), INTERVAL 95 DAY));
SET @o_4 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_4, @i_3), (@o_4, @i_2);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_4, 'windy one', DATE_SUB(NOW(), INTERVAL 95 DAY));
SET @p_4 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_1, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ben+outfit+6', DATE_SUB(CURDATE(), INTERVAL 1 DAY), DATE_SUB(NOW(), INTERVAL 1 DAY));
SET @o_5 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_5, @i_6), (@o_5, @i_5);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_5, 'lazy sunday uniform', DATE_SUB(NOW(), INTERVAL 1 DAY));
SET @p_5 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_1, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ben+outfit+7', DATE_SUB(CURDATE(), INTERVAL 4 DAY), DATE_SUB(NOW(), INTERVAL 4 DAY));
SET @o_6 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_6, @i_8), (@o_6, @i_5);

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_1, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ben+outfit+8', DATE_SUB(CURDATE(), INTERVAL 12 DAY), DATE_SUB(NOW(), INTERVAL 12 DAY));
SET @o_7 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_7, @i_6), (@o_7, @i_5);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_7, 'thrift haul tee', DATE_SUB(NOW(), INTERVAL 12 DAY));
SET @p_7 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_1, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ben+outfit+9', DATE_SUB(CURDATE(), INTERVAL 25 DAY), DATE_SUB(NOW(), INTERVAL 25 DAY));
SET @o_8 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_8, @i_7), (@o_8, @i_8), (@o_8, @i_5);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_8, 'hiking-ish', DATE_SUB(NOW(), INTERVAL 25 DAY));
SET @p_8 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_2, 'https://placehold.co/600x800/EEEEEE/555555/png?text=chloe+outfit+10', DATE_SUB(CURDATE(), INTERVAL 2 DAY), DATE_SUB(NOW(), INTERVAL 2 DAY));
SET @o_9 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_9, @i_9), (@o_9, @i_10);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_9, 'dinner fit', DATE_SUB(NOW(), INTERVAL 2 DAY));
SET @p_9 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_2, 'https://placehold.co/600x800/EEEEEE/555555/png?text=chloe+outfit+11', DATE_SUB(CURDATE(), INTERVAL 7 DAY), DATE_SUB(NOW(), INTERVAL 7 DAY));
SET @o_10 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_10, @i_11), (@o_10, @i_10);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_10, 'red + black', DATE_SUB(NOW(), INTERVAL 7 DAY));
SET @p_10 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_2, 'https://placehold.co/600x800/EEEEEE/555555/png?text=chloe+outfit+12', DATE_SUB(CURDATE(), INTERVAL 15 DAY), DATE_SUB(NOW(), INTERVAL 15 DAY));
SET @o_11 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_11, @i_11), (@o_11, @i_10);

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_2, 'https://placehold.co/600x800/EEEEEE/555555/png?text=chloe+outfit+13', DATE_SUB(CURDATE(), INTERVAL 80 DAY), DATE_SUB(NOW(), INTERVAL 80 DAY));
SET @o_12 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_12, @i_12), (@o_12, @i_10);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_12, 'cozy but cute', DATE_SUB(NOW(), INTERVAL 80 DAY));
SET @p_12 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_3, 'https://placehold.co/600x800/EEEEEE/555555/png?text=dev+outfit+14', DATE_SUB(CURDATE(), INTERVAL 5 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY));
SET @o_13 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_13, @i_15), (@o_13, @i_13);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_13, 'office casual', DATE_SUB(NOW(), INTERVAL 5 DAY));
SET @p_13 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_3, 'https://placehold.co/600x800/EEEEEE/555555/png?text=dev+outfit+15', DATE_SUB(CURDATE(), INTERVAL 9 DAY), DATE_SUB(NOW(), INTERVAL 9 DAY));
SET @o_14 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_14, @i_16), (@o_14, @i_13);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_14, 'flannel weather', DATE_SUB(NOW(), INTERVAL 9 DAY));
SET @p_14 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_3, 'https://placehold.co/600x800/EEEEEE/555555/png?text=dev+outfit+16', DATE_SUB(CURDATE(), INTERVAL 20 DAY), DATE_SUB(NOW(), INTERVAL 20 DAY));
SET @o_15 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_15, @i_15), (@o_15, @i_13);

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_3, 'https://placehold.co/600x800/EEEEEE/555555/png?text=dev+outfit+17', DATE_SUB(CURDATE(), INTERVAL 40 DAY), DATE_SUB(NOW(), INTERVAL 40 DAY));
SET @o_16 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_16, @i_16), (@o_16, @i_13);

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_4, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ella+outfit+18', DATE_SUB(CURDATE(), INTERVAL 1 DAY), DATE_SUB(NOW(), INTERVAL 1 DAY));
SET @o_17 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_17, @i_18), (@o_17, @i_17);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_17, 'soft colors today', DATE_SUB(NOW(), INTERVAL 1 DAY));
SET @p_17 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_4, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ella+outfit+19', DATE_SUB(CURDATE(), INTERVAL 6 DAY), DATE_SUB(NOW(), INTERVAL 6 DAY));
SET @o_18 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_18, @i_20), (@o_18, @i_17), (@o_18, @i_19);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_18, 'stripes and florals', DATE_SUB(NOW(), INTERVAL 6 DAY));
SET @p_18 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_4, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ella+outfit+20', DATE_SUB(CURDATE(), INTERVAL 14 DAY), DATE_SUB(NOW(), INTERVAL 14 DAY));
SET @o_19 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_19, @i_18), (@o_19, @i_20), (@o_19, @i_17);

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_4, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ella+outfit+21', DATE_SUB(CURDATE(), INTERVAL 60 DAY), DATE_SUB(NOW(), INTERVAL 60 DAY));
SET @o_20 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_20, @i_19), (@o_20, @i_17);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_20, 'boots season', DATE_SUB(NOW(), INTERVAL 60 DAY));
SET @p_20 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_5, 'https://placehold.co/600x800/EEEEEE/555555/png?text=finn+outfit+22', DATE_SUB(CURDATE(), INTERVAL 2 DAY), DATE_SUB(NOW(), INTERVAL 2 DAY));
SET @o_21 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_21, @i_24), (@o_21, @i_22), (@o_21, @i_23);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_21, 'simple', DATE_SUB(NOW(), INTERVAL 2 DAY));
SET @p_21 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_5, 'https://placehold.co/600x800/EEEEEE/555555/png?text=finn+outfit+23', DATE_SUB(CURDATE(), INTERVAL 8 DAY), DATE_SUB(NOW(), INTERVAL 8 DAY));
SET @o_22 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_22, @i_24), (@o_22, @i_22), (@o_22, @i_23);

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_5, 'https://placehold.co/600x800/EEEEEE/555555/png?text=finn+outfit+24', DATE_SUB(CURDATE(), INTERVAL 21 DAY), DATE_SUB(NOW(), INTERVAL 21 DAY));
SET @o_23 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_23, @i_22), (@o_23, @i_23);
INSERT INTO posts (outfit_id, caption, created_at) VALUES (@o_23, 'new chinos', DATE_SUB(NOW(), INTERVAL 21 DAY));
SET @p_23 = LAST_INSERT_ID();

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_0, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ava+outfit+25', DATE_SUB(CURDATE(), INTERVAL 70 DAY), DATE_SUB(NOW(), INTERVAL 70 DAY));
SET @o_24 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_24, @i_25);

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_1, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ben+outfit+26', DATE_SUB(CURDATE(), INTERVAL 40 DAY), DATE_SUB(NOW(), INTERVAL 40 DAY));
SET @o_25 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_25, @i_27), (@o_25, @i_5);

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_2, 'https://placehold.co/600x800/EEEEEE/555555/png?text=chloe+outfit+27', DATE_SUB(CURDATE(), INTERVAL 50 DAY), DATE_SUB(NOW(), INTERVAL 50 DAY));
SET @o_26 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_26, @i_28), (@o_26, @i_9);

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_4, 'https://placehold.co/600x800/EEEEEE/555555/png?text=ella+outfit+28', DATE_SUB(CURDATE(), INTERVAL 90 DAY), DATE_SUB(NOW(), INTERVAL 90 DAY));
SET @o_27 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_27, @i_30), (@o_27, @i_17);

INSERT INTO outfits (user_id, photo_url, worn_on, created_at) VALUES (@u_5, 'https://placehold.co/600x800/EEEEEE/555555/png?text=finn+outfit+29', DATE_SUB(CURDATE(), INTERVAL 60 DAY), DATE_SUB(NOW(), INTERVAL 60 DAY));
SET @o_28 = LAST_INSERT_ID();
INSERT INTO outfit_items (outfit_id, item_id) VALUES (@o_28, @i_31), (@o_28, @i_22);

-- ---------------------------------------------------------------------
-- 7. Likes and saves (from people who follow the post's author)
-- ---------------------------------------------------------------------
INSERT INTO post_likes (user_id, post_id, created_at) VALUES
    (@u_1, @p_0, DATE_SUB(NOW(), INTERVAL 2 DAY)),
    (@u_2, @p_0, DATE_SUB(NOW(), INTERVAL 2 DAY)),
    (@u_3, @p_0, DATE_SUB(NOW(), INTERVAL 2 DAY)),
    (@u_4, @p_0, DATE_SUB(NOW(), INTERVAL 2 DAY)),
    (@u_1, @p_1, DATE_SUB(NOW(), INTERVAL 9 DAY)),
    (@u_2, @p_1, DATE_SUB(NOW(), INTERVAL 9 DAY)),
    (@u_3, @p_1, DATE_SUB(NOW(), INTERVAL 9 DAY)),
    (@u_4, @p_1, DATE_SUB(NOW(), INTERVAL 9 DAY)),
    (@u_1, @p_3, DATE_SUB(NOW(), INTERVAL 29 DAY)),
    (@u_2, @p_3, DATE_SUB(NOW(), INTERVAL 29 DAY)),
    (@u_3, @p_3, DATE_SUB(NOW(), INTERVAL 29 DAY)),
    (@u_4, @p_3, DATE_SUB(NOW(), INTERVAL 29 DAY)),
    (@u_1, @p_4, DATE_SUB(NOW(), INTERVAL 94 DAY)),
    (@u_2, @p_4, DATE_SUB(NOW(), INTERVAL 94 DAY)),
    (@u_0, @p_5, DATE_SUB(NOW(), INTERVAL 0 DAY)),
    (@u_0, @p_7, DATE_SUB(NOW(), INTERVAL 11 DAY)),
    (@u_2, @p_7, DATE_SUB(NOW(), INTERVAL 11 DAY)),
    (@u_0, @p_8, DATE_SUB(NOW(), INTERVAL 24 DAY)),
    (@u_2, @p_8, DATE_SUB(NOW(), INTERVAL 24 DAY)),
    (@u_0, @p_9, DATE_SUB(NOW(), INTERVAL 1 DAY)),
    (@u_4, @p_9, DATE_SUB(NOW(), INTERVAL 1 DAY)),
    (@u_5, @p_9, DATE_SUB(NOW(), INTERVAL 1 DAY)),
    (@u_4, @p_10, DATE_SUB(NOW(), INTERVAL 6 DAY)),
    (@u_5, @p_10, DATE_SUB(NOW(), INTERVAL 6 DAY)),
    (@u_0, @p_12, DATE_SUB(NOW(), INTERVAL 79 DAY)),
    (@u_4, @p_12, DATE_SUB(NOW(), INTERVAL 79 DAY)),
    (@u_5, @p_12, DATE_SUB(NOW(), INTERVAL 79 DAY)),
    (@u_1, @p_13, DATE_SUB(NOW(), INTERVAL 4 DAY)),
    (@u_1, @p_14, DATE_SUB(NOW(), INTERVAL 8 DAY)),
    (@u_2, @p_17, DATE_SUB(NOW(), INTERVAL 0 DAY)),
    (@u_5, @p_17, DATE_SUB(NOW(), INTERVAL 0 DAY)),
    (@u_0, @p_18, DATE_SUB(NOW(), INTERVAL 5 DAY)),
    (@u_2, @p_18, DATE_SUB(NOW(), INTERVAL 5 DAY)),
    (@u_5, @p_18, DATE_SUB(NOW(), INTERVAL 5 DAY)),
    (@u_0, @p_20, DATE_SUB(NOW(), INTERVAL 59 DAY)),
    (@u_2, @p_20, DATE_SUB(NOW(), INTERVAL 59 DAY)),
    (@u_5, @p_20, DATE_SUB(NOW(), INTERVAL 59 DAY)),
    (@u_2, @p_21, DATE_SUB(NOW(), INTERVAL 1 DAY)),
    (@u_4, @p_21, DATE_SUB(NOW(), INTERVAL 1 DAY)),
    (@u_2, @p_23, DATE_SUB(NOW(), INTERVAL 20 DAY)),
    (@u_3, @p_23, DATE_SUB(NOW(), INTERVAL 20 DAY));
INSERT INTO post_saves (user_id, post_id, created_at) VALUES
    (@u_2, @p_0, DATE_SUB(NOW(), INTERVAL 2 DAY)),
    (@u_3, @p_1, DATE_SUB(NOW(), INTERVAL 9 DAY)),
    (@u_2, @p_3, DATE_SUB(NOW(), INTERVAL 29 DAY)),
    (@u_3, @p_3, DATE_SUB(NOW(), INTERVAL 29 DAY)),
    (@u_0, @p_5, DATE_SUB(NOW(), INTERVAL 0 DAY)),
    (@u_2, @p_5, DATE_SUB(NOW(), INTERVAL 0 DAY)),
    (@u_0, @p_8, DATE_SUB(NOW(), INTERVAL 24 DAY)),
    (@u_2, @p_8, DATE_SUB(NOW(), INTERVAL 24 DAY)),
    (@u_0, @p_12, DATE_SUB(NOW(), INTERVAL 79 DAY)),
    (@u_0, @p_20, DATE_SUB(NOW(), INTERVAL 59 DAY)),
    (@u_2, @p_23, DATE_SUB(NOW(), INTERVAL 20 DAY)),
    (@u_3, @p_23, DATE_SUB(NOW(), INTERVAL 20 DAY)),
    (@u_4, @p_23, DATE_SUB(NOW(), INTERVAL 20 DAY));

-- Community: extra saves so the resale-candidate query has a clear result.
-- ava's Flower Print Dress (worn twice) gets saved by most of her followers.
-- Saves on 'windy one' hit her Beige Windbreaker (already listed, so the
-- query skips it) and her Green Cargo Pants (worn 3 times, also skipped).
INSERT INTO post_saves (user_id, post_id, created_at) VALUES
    (@u_1, @p_1, DATE_SUB(NOW(), INTERVAL 9 DAY)),
    (@u_4, @p_1, DATE_SUB(NOW(), INTERVAL 8 DAY)),
    (@u_1, @p_4, DATE_SUB(NOW(), INTERVAL 94 DAY)),
    (@u_3, @p_4, DATE_SUB(NOW(), INTERVAL 90 DAY));

-- ---------------------------------------------------------------------
-- 8. Listings and purchases
--    Purchases go through the real purchase_listing procedure, so the
--    transactions, ownership changes and notifications are all genuine.
-- ---------------------------------------------------------------------
INSERT INTO listings (item_id, user_id, price, source, listed_at) VALUES (@i_3, @u_0, 12.00, 'closet', DATE_SUB(NOW(), INTERVAL 5 DAY));
SET @l_0 = LAST_INSERT_ID();

INSERT INTO listings (item_id, user_id, price, source, listed_at) VALUES (@i_7, @u_1, 55.00, 'manual', DATE_SUB(NOW(), INTERVAL 3 DAY));
SET @l_1 = LAST_INSERT_ID();

INSERT INTO listings (item_id, user_id, price, source, listed_at) VALUES (@i_12, @u_2, 30.00, 'manual', DATE_SUB(NOW(), INTERVAL 8 DAY));
SET @l_2 = LAST_INSERT_ID();

INSERT INTO listings (item_id, user_id, price, source, listed_at) VALUES (@i_14, @u_3, 45.00, 'manual', DATE_SUB(NOW(), INTERVAL 2 DAY));
SET @l_3 = LAST_INSERT_ID();

INSERT INTO listings (item_id, user_id, price, source, listed_at) VALUES (@i_19, @u_4, 90.00, 'manual', DATE_SUB(NOW(), INTERVAL 10 DAY));
SET @l_4 = LAST_INSERT_ID();

INSERT INTO listings (item_id, user_id, price, source, listed_at) VALUES (@i_21, @u_5, 50.00, 'manual', DATE_SUB(NOW(), INTERVAL 6 DAY));
SET @l_5 = LAST_INSERT_ID();
CALL purchase_listing(@l_5, @u_3);

INSERT INTO listings (item_id, user_id, price, source, listed_at) VALUES (@i_11, @u_2, 6.00, 'manual', DATE_SUB(NOW(), INTERVAL 4 DAY));
SET @l_6 = LAST_INSERT_ID();
CALL purchase_listing(@l_6, @u_4);

INSERT INTO listings (item_id, user_id, price, source, listed_at) VALUES (@i_18, @u_4, 30.00, 'manual', DATE_SUB(NOW(), INTERVAL 7 DAY));
SET @l_7 = LAST_INSERT_ID();
CALL purchase_listing(@l_7, @u_0);

INSERT INTO listings (item_id, user_id, price, source, listed_at) VALUES (@i_6, @u_1, 5.00, 'manual', DATE_SUB(NOW(), INTERVAL 9 DAY));
SET @l_8 = LAST_INSERT_ID();
UPDATE listings SET status = 'cancelled' WHERE listing_id = @l_8;

-- ---------------------------------------------------------------------
-- 9. A few follow notifications
-- ---------------------------------------------------------------------
INSERT INTO notifications (user_id, notification_type, message, is_read, created_at) VALUES
    (@u_1, 'follow', 'ava_wears started following you', FALSE, DATE_SUB(NOW(), INTERVAL 5 DAY)),
    (@u_0, 'follow', 'ben.thrifts started following you', FALSE, DATE_SUB(NOW(), INTERVAL 1 DAY)),
    (@u_0, 'follow', 'chloe_closet started following you', FALSE, DATE_SUB(NOW(), INTERVAL 3 DAY)),
    (@u_0, 'follow', 'dev_denim started following you', FALSE, DATE_SUB(NOW(), INTERVAL 7 DAY));

SET SQL_SAFE_UPDATES = 1;

-- ---------------------------------------------------------------------
-- 10. Quick check: run these to see what got created
-- ---------------------------------------------------------------------
SELECT
    (SELECT COUNT(*) FROM users WHERE email LIKE '%@seed.test')               AS seed_users,
    (SELECT COUNT(*) FROM items i JOIN users u ON u.user_id = i.user_id
      WHERE u.email LIKE '%@seed.test')                                       AS items,
    (SELECT COUNT(*) FROM outfits o JOIN users u ON u.user_id = o.user_id
      WHERE u.email LIKE '%@seed.test')                                       AS outfits,
    (SELECT COUNT(*) FROM listings l JOIN users u ON u.user_id = l.user_id
      WHERE u.email LIKE '%@seed.test' AND l.status = 'active')               AS active_listings,
    (SELECT COUNT(*) FROM transactions t JOIN users u ON u.user_id = t.seller_id
      WHERE u.email LIKE '%@seed.test')                                       AS sales;

-- Cost per wear for ava's wardrobe
SELECT s.item_name, s.purchase_price, s.wear_count, s.cost_per_wear, s.days_since_worn
FROM item_wear_stats s JOIN users u ON u.user_id = s.user_id
WHERE u.username = 'ava_wears'
ORDER BY s.cost_per_wear;

-- Bottom of the Closet for every seed user
SELECT u.username, b.item_name, b.days_since_worn, b.reminder_after_days, b.suggested_price
FROM bottom_of_closet b JOIN users u ON u.user_id = b.user_id
WHERE u.email LIKE '%@seed.test'
ORDER BY u.username, b.days_since_worn DESC;
