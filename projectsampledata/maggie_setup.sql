-- =====================================================================
-- Maggie: your own test user, with a copy of Ava's closet
--
-- Ava stays exactly as she is. Maggie (maggie@test.com, password pass123)
-- gets her own copies of:
--   - Ava's current wardrobe items, with their photos and tags
--   - Ava's outfits, including the ones you uploaded to Cloudinary,
--     re-tagged with Maggie's copies of the items
--   - the captions on your Cloudinary outfits, posted as Maggie's
-- plus new items and outfits of her own, follows, and two purchases.
--
-- The photos aren't uploaded again: both users' rows point to the same
-- image URLs, which is fine, since an image URL is just text.
--
-- Run the whole file once with the plain lightning bolt. Rerunning is
-- safe: each part skips work that's already done, and the purchases at
-- the end stop with "Listing not found" once they've happened.
-- Maggie's email doesn't end in @seed.test, so rerunning seed.sql never
-- deletes her.
-- =====================================================================


-- ---------------------------------------------------------------------
-- Part 1: create Maggie and her settings
-- ---------------------------------------------------------------------
INSERT INTO users (username, email, password_hash, profile_photo_url)
SELECT 'maggie', 'maggie@test.com', '$2b$10$wLK9Cw1xJZ7iw6Njk97fwO4DNiuEOYWzDiWcLDo7IUpVR/HnKxpei',
       'https://placehold.co/300x300/6B4A7A/FFFFFF/png?text=M'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM users WHERE email = 'maggie@test.com');

SET @m   = (SELECT user_id FROM users WHERE email = 'maggie@test.com');
SET @ava = (SELECT user_id FROM users WHERE email = 'ava@seed.test');

INSERT IGNORE INTO user_settings (user_id, address_line1, city, state, postal_code, country)
VALUES (@m, '200 Commonwealth Ave', 'Boston', 'MA', '02116', 'USA');

SELECT @m AS maggie_id, @ava AS ava_id;


-- ---------------------------------------------------------------------
-- Part 2: copy Ava's current wardrobe items to Maggie
-- Items are matched by name, so an item Maggie already has is skipped.
-- ---------------------------------------------------------------------
INSERT INTO items (user_id, item_name, brand, category, color, size, notes,
                   purchase_price, acquired_at, created_at)
SELECT @m, a.item_name, a.brand, a.category, a.color, a.size, a.notes,
       a.purchase_price, a.acquired_at, a.created_at
FROM items a
WHERE a.user_id = @ava
  AND NOT EXISTS (SELECT 1 FROM items x WHERE x.user_id = @m AND x.item_name = a.item_name)
ORDER BY a.item_id;

-- Their photos (same image URLs as Ava's)
INSERT INTO item_images (item_id, image_url, sort_order)
SELECT mi.item_id, img.image_url, img.sort_order
FROM items a
JOIN item_images img ON img.item_id = a.item_id
JOIN items mi ON mi.user_id = @m AND mi.item_name = a.item_name
WHERE a.user_id = @ava
  AND NOT EXISTS (SELECT 1 FROM item_images x WHERE x.item_id = mi.item_id);

-- Their tags
INSERT IGNORE INTO item_tags (item_id, tag_id)
SELECT mi.item_id, it.tag_id
FROM items a
JOIN item_tags it ON it.item_id = a.item_id
JOIN items mi ON mi.user_id = @m AND mi.item_name = a.item_name
WHERE a.user_id = @ava;


-- ---------------------------------------------------------------------
-- Part 3: copy Ava's outfits to Maggie
-- Each copied outfit needs its own new id before its tags can be copied,
-- so a short stored procedure walks through Ava's outfits one at a time
-- with a cursor. It's dropped again at the end of this file.
-- Skipped if Maggie already has outfits.
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS copy_outfits;

DELIMITER $$
CREATE PROCEDURE copy_outfits(IN p_from INT, IN p_to INT)
BEGIN
    DECLARE done      INT DEFAULT 0;
    DECLARE v_outfit  INT;
    DECLARE v_photo   VARCHAR(500);
    DECLARE v_worn    DATE;
    DECLARE v_created DATETIME;
    DECLARE v_new     INT;
    DECLARE cur CURSOR FOR
        SELECT outfit_id, photo_url, worn_on, created_at
        FROM outfits WHERE user_id = p_from
        ORDER BY outfit_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

    IF NOT EXISTS (SELECT 1 FROM outfits WHERE user_id = p_to) THEN
        OPEN cur;
        copy_loop: LOOP
            FETCH cur INTO v_outfit, v_photo, v_worn, v_created;
            IF done THEN LEAVE copy_loop; END IF;

            INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
            VALUES (p_to, v_photo, v_worn, v_created);
            SET v_new = LAST_INSERT_ID();

            -- Tag the copy with Maggie's item of the same name.
            -- (Items Ava has since sold have no copy, so they're skipped.)
            INSERT INTO outfit_items (outfit_id, item_id)
            SELECT v_new, mi.item_id
            FROM outfit_items oi
            JOIN items ai ON ai.item_id = oi.item_id
            JOIN items mi ON mi.user_id = p_to AND mi.item_name = ai.item_name
            WHERE oi.outfit_id = v_outfit;

            -- Post only your own uploads, so feeds don't show every
            -- seed post twice (once from Ava, once from Maggie)
            INSERT INTO posts (outfit_id, caption, created_at)
            SELECT v_new, p.caption, p.created_at
            FROM posts p
            WHERE p.outfit_id = v_outfit AND v_photo LIKE '%cloudinary%';
        END LOOP;
        CLOSE cur;
    END IF;
END$$
DELIMITER ;

CALL copy_outfits(@ava, @m);
DROP PROCEDURE copy_outfits;


-- ---------------------------------------------------------------------
-- Part 4: new items and outfits of Maggie's own
-- Skipped if Maggie already has the Wide Leg Jeans.
-- ---------------------------------------------------------------------
SET @u = @m;
SET @new = @u IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM items WHERE user_id = @u AND item_name = 'Wide Leg Jeans'
);

INSERT IGNORE INTO tags (tag_name) VALUES ('basics'), ('cozy'), ('denim'), ('outdoors'), ('vintage'), ('workwear');

-- Wide Leg Jeans
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at)
SELECT @u, 'Wide Leg Jeans', 'Levi''s', 'bottoms', 'blue', '28', NULL, 78.00,
       DATE_SUB(NOW(), INTERVAL 200 DAY), DATE_SUB(NOW(), INTERVAL 200 DAY)
FROM DUAL WHERE @new;
SET @i = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO item_images (item_id, image_url, sort_order) SELECT @i, 'https://placehold.co/600x600/4F6E96/FFFFFF/png?text=Wide+Leg+Jeans', 0 FROM DUAL WHERE @new;
INSERT IGNORE INTO item_tags (item_id, tag_id) SELECT @i, tag_id FROM tags WHERE @new AND tag_name IN ('denim');

-- Leather Loafers
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at)
SELECT @u, 'Leather Loafers', 'Dr. Martens', 'shoes', 'black', '8', NULL, 140.00,
       DATE_SUB(NOW(), INTERVAL 250 DAY), DATE_SUB(NOW(), INTERVAL 250 DAY)
FROM DUAL WHERE @new;
SET @i = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO item_images (item_id, image_url, sort_order) SELECT @i, 'https://placehold.co/600x600/222222/FFFFFF/png?text=Leather+Loafers', 0 FROM DUAL WHERE @new;
INSERT IGNORE INTO item_tags (item_id, tag_id) SELECT @i, tag_id FROM tags WHERE @new AND tag_name IN ('workwear');

-- Cream Knit Vest
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at)
SELECT @u, 'Cream Knit Vest', NULL, 'tops', 'cream', 'M', 'Thrifted', 14.00,
       DATE_SUB(NOW(), INTERVAL 100 DAY), DATE_SUB(NOW(), INTERVAL 100 DAY)
FROM DUAL WHERE @new;
SET @i = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO item_images (item_id, image_url, sort_order) SELECT @i, 'https://placehold.co/600x600/E6DCC6/222222/png?text=Cream+Knit+Vest', 0 FROM DUAL WHERE @new;
INSERT IGNORE INTO item_tags (item_id, tag_id) SELECT @i, tag_id FROM tags WHERE @new AND tag_name IN ('vintage', 'cozy');

-- Striped Tee
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at)
SELECT @u, 'Striped Tee', 'Uniqlo', 'tops', 'white', 'M', NULL, 15.00,
       DATE_SUB(NOW(), INTERVAL 150 DAY), DATE_SUB(NOW(), INTERVAL 150 DAY)
FROM DUAL WHERE @new;
SET @i = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO item_images (item_id, image_url, sort_order) SELECT @i, 'https://placehold.co/600x600/C9D3E0/222222/png?text=Striped+Tee', 0 FROM DUAL WHERE @new;
INSERT IGNORE INTO item_tags (item_id, tag_id) SELECT @i, tag_id FROM tags WHERE @new AND tag_name IN ('basics');

-- Puffer Vest
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at)
SELECT @u, 'Puffer Vest', NULL, 'outerwear', 'black', 'M', NULL, 35.00,
       DATE_SUB(NOW(), INTERVAL 280 DAY), DATE_SUB(NOW(), INTERVAL 280 DAY)
FROM DUAL WHERE @new;
SET @i = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO item_images (item_id, image_url, sort_order) SELECT @i, 'https://placehold.co/600x600/333333/FFFFFF/png?text=Puffer+Vest', 0 FROM DUAL WHERE @new;
INSERT IGNORE INTO item_tags (item_id, tag_id) SELECT @i, tag_id FROM tags WHERE @new AND tag_name IN ('outdoors');

-- Plaid Mini Skirt
INSERT INTO items (user_id, item_name, brand, category, color, size, notes, purchase_price, acquired_at, created_at)
SELECT @u, 'Plaid Mini Skirt', NULL, 'bottoms', 'red', 'S', 'Just thrifted', 18.00,
       DATE_SUB(NOW(), INTERVAL 5 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY)
FROM DUAL WHERE @new;
SET @i = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO item_images (item_id, image_url, sort_order) SELECT @i, 'https://placehold.co/600x600/9C3B33/FFFFFF/png?text=Plaid+Mini+Skirt', 0 FROM DUAL WHERE @new;
INSERT IGNORE INTO item_tags (item_id, tag_id) SELECT @i, tag_id FROM tags WHERE @new AND tag_name IN ('vintage');

-- Outfits wearing them (some posted, so Maggie's followers see them)
INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
SELECT @u, 'https://placehold.co/600x800/EEEEEE/555555/png?text=maggie+outfit+1', DATE_SUB(CURDATE(), INTERVAL 5 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY) FROM DUAL WHERE @new;
SET @o = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @o, item_id FROM items WHERE @new AND user_id = @u AND item_name IN ('Cream Knit Vest', 'Wide Leg Jeans');
INSERT INTO posts (outfit_id, caption, created_at) SELECT @o, 'knit vest season', DATE_SUB(NOW(), INTERVAL 5 DAY) FROM DUAL WHERE @new;

INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
SELECT @u, 'https://placehold.co/600x800/EEEEEE/555555/png?text=maggie+outfit+2', DATE_SUB(CURDATE(), INTERVAL 8 DAY), DATE_SUB(NOW(), INTERVAL 8 DAY) FROM DUAL WHERE @new;
SET @o = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @o, item_id FROM items WHERE @new AND user_id = @u AND item_name IN ('Wide Leg Jeans', 'Leather Loafers');

INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
SELECT @u, 'https://placehold.co/600x800/EEEEEE/555555/png?text=maggie+outfit+3', DATE_SUB(CURDATE(), INTERVAL 15 DAY), DATE_SUB(NOW(), INTERVAL 15 DAY) FROM DUAL WHERE @new;
SET @o = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @o, item_id FROM items WHERE @new AND user_id = @u AND item_name IN ('Wide Leg Jeans', 'Leather Loafers');
INSERT INTO posts (outfit_id, caption, created_at) SELECT @o, 'loafers with everything', DATE_SUB(NOW(), INTERVAL 15 DAY) FROM DUAL WHERE @new;

INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
SELECT @u, 'https://placehold.co/600x800/EEEEEE/555555/png?text=maggie+outfit+4', DATE_SUB(CURDATE(), INTERVAL 20 DAY), DATE_SUB(NOW(), INTERVAL 20 DAY) FROM DUAL WHERE @new;
SET @o = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @o, item_id FROM items WHERE @new AND user_id = @u AND item_name IN ('Cream Knit Vest');

INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
SELECT @u, 'https://placehold.co/600x800/EEEEEE/555555/png?text=maggie+outfit+5', DATE_SUB(CURDATE(), INTERVAL 25 DAY), DATE_SUB(NOW(), INTERVAL 25 DAY) FROM DUAL WHERE @new;
SET @o = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @o, item_id FROM items WHERE @new AND user_id = @u AND item_name IN ('Striped Tee', 'Wide Leg Jeans');
INSERT INTO posts (outfit_id, caption, created_at) SELECT @o, 'classic stripes', DATE_SUB(NOW(), INTERVAL 25 DAY) FROM DUAL WHERE @new;

INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
SELECT @u, 'https://placehold.co/600x800/EEEEEE/555555/png?text=maggie+outfit+6', DATE_SUB(CURDATE(), INTERVAL 33 DAY), DATE_SUB(NOW(), INTERVAL 33 DAY) FROM DUAL WHERE @new;
SET @o = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @o, item_id FROM items WHERE @new AND user_id = @u AND item_name IN ('Cream Knit Vest', 'Leather Loafers');

INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
SELECT @u, 'https://placehold.co/600x800/EEEEEE/555555/png?text=maggie+outfit+7', DATE_SUB(CURDATE(), INTERVAL 40 DAY), DATE_SUB(NOW(), INTERVAL 40 DAY) FROM DUAL WHERE @new;
SET @o = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @o, item_id FROM items WHERE @new AND user_id = @u AND item_name IN ('Wide Leg Jeans');

INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
SELECT @u, 'https://placehold.co/600x800/EEEEEE/555555/png?text=maggie+outfit+8', DATE_SUB(CURDATE(), INTERVAL 120 DAY), DATE_SUB(NOW(), INTERVAL 120 DAY) FROM DUAL WHERE @new;
SET @o = IF(@new, LAST_INSERT_ID(), NULL);
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @o, item_id FROM items WHERE @new AND user_id = @u AND item_name IN ('Puffer Vest', 'Wide Leg Jeans');


-- ---------------------------------------------------------------------
-- Part 5: follows, so Maggie's feed has posts and her posts reach others
-- ---------------------------------------------------------------------
INSERT IGNORE INTO follows (follower_id, following_id)
SELECT @m, user_id FROM users
WHERE email IN ('ava@seed.test', 'ben@seed.test', 'chloe@seed.test', 'ella@seed.test');

INSERT IGNORE INTO follows (follower_id, following_id)
SELECT user_id, @m FROM users
WHERE email IN ('ava@seed.test', 'chloe@seed.test', 'ella@seed.test', 'finn@seed.test');


-- ---------------------------------------------------------------------
-- Part 6: purchases, so Stats shows items sold and bought.
-- Happens once: on a rerun these items are already sold, so the file
-- stops here with "Listing not found". That's expected.
-- ---------------------------------------------------------------------

-- 6a. Maggie lists her Striped Tee and Chloe buys it (a sale)
INSERT INTO listings (item_id, user_id, price, listed_at)
SELECT item_id, @m, 8.00, DATE_SUB(NOW(), INTERVAL 2 DAY)
FROM items WHERE user_id = @m AND item_name = 'Striped Tee'
LIMIT 1;
-- Only use the new id if a row was really inserted (on a rerun, none is)
SET @tee_listing = IF(ROW_COUNT() > 0, LAST_INSERT_ID(), NULL);
CALL purchase_listing(@tee_listing, (SELECT user_id FROM users WHERE email = 'chloe@seed.test'));

-- 6b. Maggie buys Dev's Denim Jacket from the market (a buy)
SET @jacket_listing = NULL;
SELECT l.listing_id INTO @jacket_listing
FROM listings l JOIN items i ON i.item_id = l.item_id
WHERE i.item_name = 'Denim Jacket' AND l.status = 'active'
LIMIT 1;
CALL purchase_listing(@jacket_listing, @m);


-- ---------------------------------------------------------------------
-- Check: Maggie's data, with Ava's beside it to show Ava is unchanged
-- ---------------------------------------------------------------------
SELECT u.username,
  (SELECT COUNT(*) FROM items WHERE user_id = u.user_id)                          AS wardrobe_items,
  (SELECT COUNT(*) FROM outfits WHERE user_id = u.user_id)                        AS outfits,
  (SELECT COUNT(*) FROM outfits WHERE user_id = u.user_id
     AND photo_url LIKE '%cloudinary%')                                           AS cloudinary_outfits,
  (SELECT COUNT(*) FROM outfits o JOIN posts p ON p.outfit_id = o.outfit_id
     WHERE o.user_id = u.user_id)                                                 AS posts,
  (SELECT COUNT(*) FROM listings WHERE user_id = u.user_id AND status = 'active') AS active_listings,
  (SELECT COUNT(*) FROM bottom_of_closet WHERE user_id = u.user_id)               AS bottom_of_closet,
  (SELECT COUNT(*) FROM follows WHERE follower_id = u.user_id)                    AS following,
  (SELECT COUNT(*) FROM follows WHERE following_id = u.user_id)                   AS followers,
  (SELECT COUNT(*) FROM transactions WHERE seller_id = u.user_id)                 AS sold,
  (SELECT COUNT(*) FROM transactions WHERE buyer_id = u.user_id)                  AS bought
FROM users u
WHERE u.email IN ('maggie@test.com', 'ava@seed.test');


-- ---------------------------------------------------------------------
-- Later, ONLY after someone reruns seed.sql: the seed recreates the seed
-- users, which removes Maggie's follows and purchases with them (her own
-- items, outfits and photos are untouched). Rerun Parts 5 and 6 to
-- reconnect her. Ava's copy of your uploads is lost in a reseed, but
-- Maggie's copy stays.
-- ---------------------------------------------------------------------
