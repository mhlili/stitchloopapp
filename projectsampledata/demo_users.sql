-- =====================================================================
-- Stitch Loop: demo data for the final presentation
--
-- Creates demo profiles for the team: danna, jun, samara and scarlett
-- (emails ending in @demo.test, password pass123), and connects them to
-- the existing maggie@test.com. Each person gets wardrobe items with
-- photos, outfits tagged with those items, posts, follows, likes, saves,
-- listings, and two purchases between them.
--
-- It also adds Maggie's demo outfits (with their own new items), so all
-- the demo data lives in this one file.
--
-- Run the whole file with the plain lightning bolt.
-- Safe to re-run: part 1 deletes only the @demo.test users, everything that
-- depends on them, and the Maggie outfits and items this file adds (matched
-- by their photo links). Then everything is recreated. Maggie's other items
-- and outfits are never touched.
--
-- PHOTOS: item and outfit photos are image links (mostly Pinterest, a few
-- store images). Profile photos are still placehold.co placeholders.
-- To change a photo, replace its URL and re-run the file.
-- =====================================================================

SET SQL_SAFE_UPDATES = 0;

SET @m = (SELECT user_id FROM users WHERE email = 'maggie@test.com');
SELECT @m AS maggie_id;   -- should be 15; if it's NULL, stop and check the email


-- ---------------------------------------------------------------------
-- 1. Remove old demo data (commerce tables RESTRICT deletes, so they go first)
-- ---------------------------------------------------------------------
DELETE t FROM transactions t
JOIN listings l ON l.listing_id = t.listing_id
JOIN items i    ON i.item_id = l.item_id
WHERE t.buyer_id  IN (SELECT user_id FROM users WHERE email LIKE '%@demo.test')
   OR t.seller_id IN (SELECT user_id FROM users WHERE email LIKE '%@demo.test')
   OR l.user_id   IN (SELECT user_id FROM users WHERE email LIKE '%@demo.test')
   OR i.user_id   IN (SELECT user_id FROM users WHERE email LIKE '%@demo.test');

DELETE l FROM listings l
JOIN items i ON i.item_id = l.item_id
WHERE l.user_id IN (SELECT user_id FROM users WHERE email LIKE '%@demo.test')
   OR i.user_id IN (SELECT user_id FROM users WHERE email LIKE '%@demo.test');

-- Cascades to settings, follows, notifications, items (and their photos,
-- tags and outfit tags), outfits, posts, likes and saves
DELETE FROM users WHERE email LIKE '%@demo.test';

-- Maggie's demo outfits and items from the last run, matched by photo.
-- Outfits cascade to their item tags, posts, likes and saves; items
-- cascade to their photo rows.
DELETE FROM outfits
WHERE user_id = @m
  AND photo_url IN (
      'https://i.pinimg.com/1200x/04/68/38/046838464de0313481084790fd2d74eb.jpg'
  );

DELETE i
FROM items i
JOIN item_images img ON img.item_id = i.item_id
WHERE i.user_id = @m
  AND img.image_url IN (
      'https://i.pinimg.com/1200x/e2/22/e4/e222e4b09e92b6a7c6a496733b65ee2a.jpg',
      'https://m.media-amazon.com/images/I/81Yq6ak9PwL._AC_AIweblab1392912,T4_FMavif_SF1292,1758_PQ60_.jpg?aicid=detailPage-mediaBlock',
      'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTwuTzrs4WztlMPo4tI3IVx9cX_S4EEXOj917dx14Qeyvgh6TP-UxJ64ww&s=10',
      'https://i.pinimg.com/1200x/14/87/72/148772735747d28fe63897f0de2e761b.jpg',
      'https://i.pinimg.com/1200x/be/7f/f9/be7ff9cbbd888fbcb87ed09ea6a36d96.jpg'
  );

-- Notifications Maggie got from the old demo users (follows, likes)
DELETE FROM notifications
WHERE user_id = @m AND notification_type IN ('follow', 'like');


-- ---------------------------------------------------------------------
-- 2. Two helper procedures, used only while this script runs
--    (dropped again at the end)
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS demo_item;
DROP PROCEDURE IF EXISTS demo_outfit;

DELIMITER $$

-- Adds one item and its main photo. p_days_owned sets when it was acquired.
CREATE PROCEDURE demo_item(
    IN p_user INT, IN p_name VARCHAR(100), IN p_brand VARCHAR(100),
    IN p_category VARCHAR(50), IN p_color VARCHAR(50), IN p_size VARCHAR(20),
    IN p_price DECIMAL(10,2), IN p_days_owned INT, IN p_image VARCHAR(500),
    OUT p_item_id INT)
BEGIN
    INSERT INTO items (user_id, item_name, brand, category, color, size,
                       purchase_price, acquired_at, created_at)
    VALUES (p_user, p_name, p_brand, p_category, p_color, p_size, p_price,
            DATE_SUB(NOW(), INTERVAL p_days_owned DAY),
            DATE_SUB(NOW(), INTERVAL p_days_owned DAY));
    SET p_item_id = LAST_INSERT_ID();

    INSERT INTO item_images (item_id, image_url, sort_order)
    VALUES (p_item_id, p_image, 0);
END$$

-- Adds one outfit worn p_days_ago days ago. If p_caption isn't NULL,
-- the outfit is also posted to the feed with that caption.
CREATE PROCEDURE demo_outfit(
    IN p_user INT, IN p_days_ago INT, IN p_photo VARCHAR(500),
    IN p_caption VARCHAR(500), OUT p_outfit_id INT, OUT p_post_id INT)
BEGIN
    INSERT INTO outfits (user_id, photo_url, worn_on, created_at)
    VALUES (p_user, p_photo,
            DATE_SUB(CURDATE(), INTERVAL p_days_ago DAY),
            DATE_SUB(NOW(), INTERVAL p_days_ago DAY));
    SET p_outfit_id = LAST_INSERT_ID();
    SET p_post_id = NULL;

    IF p_caption IS NOT NULL THEN
        INSERT INTO posts (outfit_id, caption, created_at)
        VALUES (p_outfit_id, p_caption, DATE_SUB(NOW(), INTERVAL p_days_ago DAY));
        SET p_post_id = LAST_INSERT_ID();
    END IF;
END$$

DELIMITER ;


-- ---------------------------------------------------------------------
-- 3. Users and settings (same pass123 hash as the seed users)
-- ---------------------------------------------------------------------
INSERT INTO users (username, email, password_hash, profile_photo_url, created_at) VALUES
('danna',    'danna@demo.test',    '$2b$10$wLK9Cw1xJZ7iw6Njk97fwO4DNiuEOYWzDiWcLDo7IUpVR/HnKxpei', 'https://placehold.co/300x300/8E6C8A/FFFFFF/png?text=D', DATE_SUB(NOW(), INTERVAL 320 DAY)),
('jun',      'jun@demo.test',      '$2b$10$wLK9Cw1xJZ7iw6Njk97fwO4DNiuEOYWzDiWcLDo7IUpVR/HnKxpei', 'https://placehold.co/300x300/4A6B8A/FFFFFF/png?text=J', DATE_SUB(NOW(), INTERVAL 310 DAY)),
('samara',   'samara@demo.test',   '$2b$10$wLK9Cw1xJZ7iw6Njk97fwO4DNiuEOYWzDiWcLDo7IUpVR/HnKxpei', 'https://placehold.co/300x300/B5654A/FFFFFF/png?text=S', DATE_SUB(NOW(), INTERVAL 300 DAY)),
('scarlett', 'scarlett@demo.test', '$2b$10$wLK9Cw1xJZ7iw6Njk97fwO4DNiuEOYWzDiWcLDo7IUpVR/HnKxpei', 'https://placehold.co/300x300/556B4F/FFFFFF/png?text=S', DATE_SUB(NOW(), INTERVAL 290 DAY));

SET @danna    = (SELECT user_id FROM users WHERE email = 'danna@demo.test');
SET @jun      = (SELECT user_id FROM users WHERE email = 'jun@demo.test');
SET @samara   = (SELECT user_id FROM users WHERE email = 'samara@demo.test');
SET @scarlett = (SELECT user_id FROM users WHERE email = 'scarlett@demo.test');

INSERT INTO user_settings (user_id, address_line1, city, state, postal_code, country, reminder_after_days) VALUES
(@danna,    '360 Huntington Ave',   'Boston', 'MA', '02115', 'USA', 30),
(@jun,      '10 Forsyth St',        'Boston', 'MA', '02115', 'USA', 30),
(@samara,   '115 Forsyth St',       'Boston', 'MA', '02115', 'USA', 30),
(@scarlett, '716 Columbus Ave',     'Boston', 'MA', '02120', 'USA', 30);


-- ---------------------------------------------------------------------
-- 4. Wardrobe items (user, name, brand, category, color, size, price,
--    days owned, photo)
-- ---------------------------------------------------------------------

-- Danna
-- outfit 1: coastal chic
CALL demo_item(@danna, 'Brown Polka Dot Silk Scarf', 'Zara',        'accessories', 'brown',      'OS', 35.90, 200, 'https://i.pinimg.com/736x/6a/2d/40/6a2d40af10f1a3702346f348a82cad08.jpg', @d_silkscarf);
CALL demo_item(@danna, 'Blue Rain Jacket',           'Uniqlo',      'outerwear',   'light blue', 'S',  69.90, 260, 'https://i.pinimg.com/1200x/fa/42/33/fa42339d9e4b3a15a6e95415b5a4017e.jpg', @d_rainjacket);
CALL demo_item(@danna, 'Polka Dot Mini Skirt',       'Zara',        'bottoms',     'black',      'S',  39.90, 300, 'https://i.pinimg.com/1200x/46/8e/cb/468ecbe47a7d8c587e45a1afa95d9f29.jpg', @d_polkaskirt);
-- outfit 2: casual fit
CALL demo_item(@danna, 'Denim Jorts',                'Levi''s',     'bottoms',     'light blue', '26', 59.50, 150, 'https://i.pinimg.com/1200x/b6/d6/50/b6d6509123ee06d1e109b912285bae7d.jpg', @d_jorts);
CALL demo_item(@danna, 'White Tank Top',             'Aritzia',     'tops',        'white',      'S',  30.00, 180, 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcT5rVesp4SuDcGhx66Lioij_0I685VjcsJBWHi4fQXw_4L89Nk536KCuM03&s=10', @d_tank);
CALL demo_item(@danna, 'Gold Bangle Set',            'Revolve',     'accessories', 'gold',       'OS', 48.00, 220, 'https://is8.revolveassets.com/images/p4/n/z/PETM-WL881_V1.jpg', @d_bangles);
-- outfit 3: sweater weather
CALL demo_item(@danna, 'Brown and Blue Fuzzy Sweater', 'Free People', 'tops',      'brown',      'S',  98.00, 240, 'https://i.pinimg.com/1200x/97/dc/3b/97dc3b9b9dd0e603908489052560c9c1.jpg', @d_sweater);
CALL demo_item(@danna, 'La Roll Suede Bag',          'La Roll',     'accessories', 'brown',      'OS', 210.00, 280, 'https://i.pinimg.com/736x/f0/32/3d/f0323d0a0bd37ba1c4a208f3bf9a1912.jpg', @d_bag);
CALL demo_item(@danna, 'Light Wash Straight Jeans',  NULL,          'bottoms',     'light blue', '26', 88.00, 270, 'https://c-alm.com/cdn/shop/files/STRAIGHT_LIGHTFRONT.jpg?v=1788159771&width=1800', @d_jeans);

-- Jun
-- outfit 1: simple fit for class
CALL demo_item(@jun, 'Denim Jacket',          'Tillys',         'outerwear',   'blue',    'M',  59.99, 220, 'https://www.tillys.com/dw/image/v2/BFBK_PRD/on/demandware.static/-/Sites-master-catalog/default/dw15fd4b29/1000x1000/498/741/825/498741825.jpg?sw=800&sh=1028&q=100', @j_jacket);
CALL demo_item(@jun, 'Linen Pants',           'Aeropostale',    'bottoms',     'natural', 'M',  44.95, 200, 'https://www.aeropostale.com/dw/image/v2/BBSG_PRD/on/demandware.static/-/Sites-master-catalog-aeropostale/default/dw5c815844/86742465_047_main.jpg?sw=968&sh=1116&sm=fit&sfrm=jpg', @j_linen);
-- outfit 2: dinner fit
CALL demo_item(@jun, 'Brown Silk Lace Top',   'Urban Outfitters', 'tops',      'brown',   'S',  54.00, 180, 'https://i.pinimg.com/1200x/21/f4/86/21f48652b0d2d831cda87b5c04f3e0f3.jpg', @j_lacetop);
CALL demo_item(@jun, 'White Jeans',           'Abercrombie',    'bottoms',     'white',   '28', 89.00, 240, 'https://i.pinimg.com/1200x/2c/9d/b3/2c9db3c3588b3f287e60188842a28167.jpg', @j_whitejeans);
CALL demo_item(@jun, 'Cream Suede Bag',       'Madewell',       'accessories', 'cream',   'OS', 158.00, 260, 'https://i.pinimg.com/1200x/6c/ea/f8/6ceaf85dac0590589d4c01460fbd36a0.jpg', @j_bag);

-- Samara
-- outfit 1: polka dot fit
CALL demo_item(@samara, 'Polka Dot Tank',            'Brandy Melville', 'tops',        'black',   'S',   32.00, 140, 'https://i.pinimg.com/1200x/29/8f/ac/298fac8984293aec3e605c0714145675.jpg', @s_tank);
CALL demo_item(@samara, 'Suede Brown Belt',          'Madewell',        'accessories', 'brown',   'S',   45.00, 230, 'https://i.pinimg.com/1200x/16/b6/ab/16b6abd0e1c05549029f4c69a1055649.jpg', @s_belt);
CALL demo_item(@samara, 'Low Rise Wide Leg Jeans',   'Agolde',          'bottoms',     'blue',    '26', 198.00, 190, 'https://i.pinimg.com/736x/53/f4/d0/53f4d0d01f2d3235092dcd6bba978da8.jpg', @s_jeans);
-- outfit 2: snowport fit
CALL demo_item(@samara, 'Scally Cap',                'Goorin Bros',     'accessories', 'brown',   'M',   45.00, 100, 'https://i.pinimg.com/736x/38/de/90/38de90fcfe625b417c911d5210417ba5.jpg', @s_cap);
CALL demo_item(@samara, 'Beige Velvet Jacket',       'Zara',            'outerwear',   'beige',   'S',   89.90, 120, 'https://dnlc2p0nyuqvz.cloudfront.net/productImages/9785c817-d9d6-4f34-95a8-ad3601afd55c', @s_velvet);
-- outfit 3: shorts outfit
CALL demo_item(@samara, 'Lace Trim Shorts',          'Aritzia',         'bottoms',     'cream',   'S',   48.00, 170, 'https://i.pinimg.com/1200x/31/d9/7c/31d97ccfadd5b1a711f9978b1add292e.jpg', @s_shorts);
CALL demo_item(@samara, 'Brown Sweater',             'J.Crew',          'tops',        'brown',   'S',   79.50, 250, 'https://i.pinimg.com/1200x/2e/01/90/2e0190f861aaf66eb789b5ecb58eb120.jpg', @s_sweater);
CALL demo_item(@samara, 'Animal Print Shoes',        'Sam Edelman',     'shoes',       'leopard', '7.5', 120.00, 210, 'https://i.pinimg.com/1200x/6a/67/b2/6a67b2cdd2001c913cad92a4dfa2cfd8.jpg', @s_shoes);
-- no outfit: listed and sold to Danna below
CALL demo_item(@samara, 'Classic Denim Jacket',      'Levi''s',         'outerwear',   'blue',    'S',   98.00, 280, 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcT0cZnUsNf5z0A0vxt0GGIWEjeaZPj4Lxc1O9ptUELT9_1iCUV6psQqbLE&s=10', @s_denim);

-- Scarlett
-- outfit 1: cozy matching set
CALL demo_item(@scarlett, 'Black Matching Set',   'Aritzia',         'sets',        'black', 'S',  110.00, 130, 'https://i.pinimg.com/736x/4b/78/fd/4b78fd07d1fc0c8ccdc8a7922518c962.jpg', @c_set);
CALL demo_item(@scarlett, 'Glasses',              'Ray-Ban',         'accessories', 'black', 'OS', 165.00, 300, 'https://i.pinimg.com/1200x/59/28/dc/5928dc49d16f48f2c34426b7b9ea09e8.jpg', @c_glasses);
-- outfit 2: game fit
CALL demo_item(@scarlett, 'MLB Yankees Hat',      'New Era',         'accessories', 'navy',  'OS',  39.99, 200, 'https://i.pinimg.com/736x/cd/f9/62/cdf962bb56e647674400a9a45a8d4bf2.jpg', @c_hat);
CALL demo_item(@scarlett, 'Black Tube Top',       'Princess Polly',  'tops',        'black', 'S',   24.00, 160, 'https://i.pinimg.com/1200x/3b/64/54/3b64544e8297ec637b66ebc02cdfee67.jpg', @c_tube);
CALL demo_item(@scarlett, 'Camo Jorts',           'PacSun',          'bottoms',     'camo',  'S',   55.00, 180, 'https://i.pinimg.com/736x/54/2e/30/542e30e53f9dfcadff35859c545f6bd6.jpg', @c_jorts);

-- Maggie (new items for her demo outfit; her other items aren't touched)
-- outfit: statement necklace outfit
CALL demo_item(@m, 'Big Statement Necklace', 'Mango',             'accessories', 'gold',  'OS', 39.99,  90, 'https://i.pinimg.com/1200x/e2/22/e4/e222e4b09e92b6a7c6a496733b65ee2a.jpg', @m_necklace);
CALL demo_item(@m, 'Black Tank Top',         'Amazon Essentials', 'tops',        'black', 'S',  19.90, 200, 'https://m.media-amazon.com/images/I/81Yq6ak9PwL._AC_AIweblab1392912,T4_FMavif_SF1292,1758_PQ60_.jpg?aicid=detailPage-mediaBlock', @m_tank);
CALL demo_item(@m, 'Silver Buckle Belt',     'Free People',       'accessories', 'black', 'S',  38.00, 150, 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTwuTzrs4WztlMPo4tI3IVx9cX_S4EEXOj917dx14Qeyvgh6TP-UxJ64ww&s=10', @m_belt);
CALL demo_item(@m, 'Low Rise Jeans',         'Levi''s',           'bottoms',     'blue',  '27', 98.00, 240, 'https://i.pinimg.com/1200x/14/87/72/148772735747d28fe63897f0de2e761b.jpg', @m_jeans);
CALL demo_item(@m, 'Red Flats',              'Steve Madden',      'shoes',       'red',   '8',  89.00, 120, 'https://i.pinimg.com/1200x/be/7f/f9/be7ff9cbbd888fbcb87ed09ea6a36d96.jpg', @m_flats);


-- ---------------------------------------------------------------------
-- 5. Outfits (user, days ago, photo, caption or NULL = not posted),
--    then the items tagged in each one
--    Never-worn or not-worn-in-30-days items show up in Bottom of the
--    Closet: Danna's sweater and jeans, Jun's lace top, Samara's shorts outfit,
--    Scarlett's hat and tube top.
-- ---------------------------------------------------------------------

-- Danna (sweater weather was 40 days ago, so the sweater and jeans show
-- up in her Bottom of the Closet; the bag is listed from there)
CALL demo_outfit(@danna, 3,  'https://i.pinimg.com/736x/c5/96/e5/c596e524fb10d6ccdd0c9ab596f4db4e.jpg',  'coastal chic outfit', @d_o1, @d_p1);
CALL demo_outfit(@danna, 10, 'https://i.pinimg.com/736x/f8/85/ed/f885ed708fe002c8053fccd8744ecc8e.jpg',  'casual fit',          @d_o2, @d_p2);
CALL demo_outfit(@danna, 40, 'https://i.pinimg.com/1200x/f3/69/90/f3699097f1b149db431fa3adda4fc4c5.jpg', 'sweater weather',     @d_o3, @d_p3);
INSERT INTO outfit_items (outfit_id, item_id) VALUES
(@d_o1, @d_silkscarf), (@d_o1, @d_rainjacket), (@d_o1, @d_polkaskirt),
(@d_o2, @d_jorts),     (@d_o2, @d_tank),       (@d_o2, @d_bangles),
(@d_o3, @d_sweater),   (@d_o3, @d_bag),        (@d_o3, @d_jeans);

-- Jun (dinner fit was 35 days ago, so the lace top and white jeans show up
-- in his Bottom of the Closet; he lists the jeans from there)
CALL demo_outfit(@jun, 2,  'https://i.pinimg.com/1200x/72/25/59/7225597d1f346552c67e6ec02812ea27.jpg', 'simple fit for class', @j_o1, @j_p1);
CALL demo_outfit(@jun, 35, 'https://i.pinimg.com/736x/cf/57/14/cf5714252f2b789378ef45924450b9b5.jpg',  'dinner fit',           @j_o2, @j_p2);
INSERT INTO outfit_items (outfit_id, item_id) VALUES
(@j_o1, @j_jacket),  (@j_o1, @j_linen),
(@j_o2, @j_lacetop), (@j_o2, @j_whitejeans), (@j_o2, @j_bag);

-- Samara (the shorts outfit was 33 days ago, so those three pieces show up
-- in her Bottom of the Closet; her denim jacket has no outfit and is sold
-- to Danna below)
CALL demo_outfit(@samara, 1,  'https://i.pinimg.com/736x/e1/ad/8c/e1ad8ca0cb4e2faba240b6d583114b6d.jpg',  'polka dot fit',  @s_o1, @s_p1);
CALL demo_outfit(@samara, 8,  'https://i.pinimg.com/736x/3d/a8/0b/3da80b528316bfc7726219947b70fa20.jpg',  'snowport fit',   @s_o2, @s_p2);
CALL demo_outfit(@samara, 33, 'https://i.pinimg.com/1200x/3e/32/35/3e323522acc9c8bf2efa6ac02d03a803.jpg', 'shorts outfit',  @s_o3, @s_p3);
INSERT INTO outfit_items (outfit_id, item_id) VALUES
(@s_o1, @s_tank),   (@s_o1, @s_belt),    (@s_o1, @s_jeans),
(@s_o2, @s_cap),    (@s_o2, @s_velvet),
(@s_o3, @s_shorts), (@s_o3, @s_sweater), (@s_o3, @s_shoes);

-- Scarlett (the game fit was 35 days ago, during the World Series, so the
-- hat and tube top show up in her Bottom of the Closet; she lists the jorts
-- from there)
CALL demo_outfit(@scarlett, 4,  'https://i.pinimg.com/736x/78/3d/78/783d78180399a6c8925fb0fe0ad55c0b.jpg',  'cozy matching set', @c_o1, @c_p1);
CALL demo_outfit(@scarlett, 35, 'https://i.pinimg.com/1200x/77/7b/10/777b10cf99e1319d0b87450097db33b4.jpg', 'game fit',          @c_o2, @c_p2);
INSERT INTO outfit_items (outfit_id, item_id) VALUES
(@c_o1, @c_set), (@c_o1, @c_glasses),
(@c_o2, @c_hat), (@c_o2, @c_tube), (@c_o2, @c_jorts);

-- Maggie
CALL demo_outfit(@m, 6, 'https://i.pinimg.com/1200x/04/68/38/046838464de0313481084790fd2d74eb.jpg', 'statement necklace outfit', @m_o1, @m_p1);
INSERT INTO outfit_items (outfit_id, item_id) VALUES
(@m_o1, @m_necklace), (@m_o1, @m_tank), (@m_o1, @m_belt),
(@m_o1, @m_jeans),    (@m_o1, @m_flats);


-- ---------------------------------------------------------------------
-- 6. Follows (the follow trigger sends each person a notification)
--    Everyone follows everyone, except Jun hasn't followed Scarlett back,
--    so Jun's profile shows the "follows you" badge for Scarlett.
-- ---------------------------------------------------------------------
INSERT INTO follows (follower_id, following_id) VALUES
(@danna, @m), (@danna, @jun), (@danna, @samara), (@danna, @scarlett),
(@jun, @m),   (@jun, @danna), (@jun, @samara),
(@samara, @m), (@samara, @danna), (@samara, @jun), (@samara, @scarlett),
(@scarlett, @m), (@scarlett, @danna), (@scarlett, @jun), (@scarlett, @samara),
(@m, @danna), (@m, @jun), (@m, @samara), (@m, @scarlett);


-- ---------------------------------------------------------------------
-- 7. Likes and saves on the posts (the like trigger notifies the poster)
-- ---------------------------------------------------------------------
INSERT INTO post_likes (user_id, post_id) VALUES
(@jun, @d_p1), (@samara, @d_p1), (@scarlett, @d_p1), (@m, @d_p1),
(@samara, @d_p2), (@m, @d_p2),
(@scarlett, @d_p3), (@jun, @d_p3),
(@danna, @j_p1), (@samara, @j_p1),
(@scarlett, @j_p2), (@m, @j_p2),
(@danna, @s_p1), (@jun, @s_p1), (@scarlett, @s_p1), (@m, @s_p1),
(@danna, @s_p2), (@scarlett, @s_p2),
(@jun, @s_p3), (@m, @s_p3),
(@danna, @c_p1), (@jun, @c_p1), (@samara, @c_p1), (@m, @c_p1),
(@samara, @c_p2), (@m, @c_p2),
(@danna, @m_p1), (@jun, @m_p1), (@samara, @m_p1);

INSERT INTO post_saves (user_id, post_id) VALUES
(@samara, @d_p2), (@scarlett, @d_p2),
(@danna, @s_p1), (@scarlett, @s_p1),
(@danna, @c_p1), (@samara, @c_p1), (@m, @c_p1),
(@danna, @j_p2),
(@scarlett, @m_p1), (@samara, @m_p1);


-- ---------------------------------------------------------------------
-- 8. Listings (the owner trigger checks each person owns what they list)
--    Danna (suede bag), Jun (white jeans) and Scarlett (camo jorts) list
--    from Bottom of the Closet (source 'closet'), at the suggested half price.
-- ---------------------------------------------------------------------
INSERT INTO listings (item_id, user_id, price, source, listed_at) VALUES
(@d_bag,    @danna,   105.00,  'closet', DATE_SUB(NOW(), INTERVAL 5 DAY)),
(@j_bag,    @jun,      80.00,  'manual', DATE_SUB(NOW(), INTERVAL 9 DAY)),
(@s_denim,  @samara,   55.00,  'manual', DATE_SUB(NOW(), INTERVAL 6 DAY)),
(@c_jorts,  @scarlett,  27.50, 'closet', DATE_SUB(NOW(), INTERVAL 3 DAY)),
(@j_whitejeans, @jun,  44.50,  'closet', DATE_SUB(NOW(), INTERVAL 2 DAY));

SET @l_denim = (SELECT listing_id FROM listings WHERE item_id = @s_denim AND status = 'active');
SET @l_bag   = (SELECT listing_id FROM listings WHERE item_id = @j_bag   AND status = 'active');


-- ---------------------------------------------------------------------
-- 9. Two purchases through the real purchase procedure: it records the
--    sale, closes the listing, moves the item to the buyer and notifies
--    both people.
-- ---------------------------------------------------------------------
CALL purchase_listing(@l_denim, @danna);     -- Danna buys Samara's denim jacket
CALL purchase_listing(@l_bag,   @scarlett);  -- Scarlett buys Jun's cream suede bag


-- ---------------------------------------------------------------------
-- 10. Clean up the helpers and check the result
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS demo_item;
DROP PROCEDURE IF EXISTS demo_outfit;

SET SQL_SAFE_UPDATES = 1;

-- Expected: maggie 24 items (her 19 + 5 for her demo outfit) and 4 outfits
-- (her 3 real ones + 1); danna 10 (9 + the denim jacket)
-- and 3 posts,
-- jun 4 (5 - the bag he sells) with 2 outfits and 2 posts;
-- samara 8 (9 - the denim jacket she sells) with 3 outfits and 3 posts;
-- scarlett 6 (5 + Jun's bag) with 2 outfits and 2 posts; 2 sales.
SELECT u.username,
       (SELECT COUNT(*) FROM items i   WHERE i.user_id = u.user_id) AS items,
       (SELECT COUNT(*) FROM outfits o WHERE o.user_id = u.user_id) AS outfits,
       (SELECT COUNT(*) FROM posts p JOIN outfits o ON o.outfit_id = p.outfit_id
         WHERE o.user_id = u.user_id)                                AS posts,
       (SELECT COUNT(*) FROM follows f WHERE f.follower_id = u.user_id)  AS following,
       (SELECT COUNT(*) FROM follows f WHERE f.following_id = u.user_id) AS followers,
       (SELECT COUNT(*) FROM listings l WHERE l.user_id = u.user_id AND l.status = 'active') AS active_listings,
       (SELECT COUNT(*) FROM transactions t WHERE t.seller_id = u.user_id) AS sold,
       (SELECT COUNT(*) FROM transactions t WHERE t.buyer_id  = u.user_id) AS bought
FROM users u
ORDER BY u.user_id;
