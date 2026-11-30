-- =====================================================================
-- Stitch Loop: Marketplace, Transactions page, and Feed queries
-- Run against the seed data (projectsampledata/seed.sql).
-- Change @me to the user you want to test as.
-- In the API, @me becomes ? and the value comes from req.userId.
-- =====================================================================

-- Find seed user ids to test with
SELECT user_id, username FROM users WHERE email LIKE '%@seed.test';


-- ---------------------------------------------------------------------
-- 1. Marketplace
-- Every active listing except my own, newest first, with the main photo.
-- The seller is listings.user_id (seller at listing time).
-- ---------------------------------------------------------------------
SET @me = 2;

SELECT l.listing_id, l.price, l.listed_at,
       i.item_id, i.item_name, i.brand, i.size,
       u.username AS seller,
       (SELECT img.image_url FROM item_images img
        WHERE img.item_id = i.item_id
        ORDER BY img.sort_order LIMIT 1) AS photo
FROM listings l
JOIN items i ON i.item_id = l.item_id
JOIN users u ON u.user_id = l.user_id
WHERE l.status = 'active'
  AND l.user_id <> @me
ORDER BY l.listed_at DESC;

-- Expected result (as user ___):
--


-- ---------------------------------------------------------------------
-- 2. Transactions page
-- Items I sold and items I bought, in one list, newest first.
-- Buyer and seller come from the transactions table, not items.user_id,
-- because an item's owner changes when it is bought.
-- The sale price is listings.price.
-- ---------------------------------------------------------------------
SET @me = 2;

SELECT 'sold' AS type, i.item_name, l.price,
       buyer.username AS other_person, t.purchased_at
FROM transactions t
JOIN listings l ON l.listing_id = t.listing_id
JOIN items i ON i.item_id = l.item_id
JOIN users buyer ON buyer.user_id = t.buyer_id
WHERE t.seller_id = @me

UNION ALL

SELECT 'bought', i.item_name, l.price,
       seller.username, t.purchased_at
FROM transactions t
JOIN listings l ON l.listing_id = t.listing_id
JOIN items i ON i.item_id = l.item_id
JOIN users seller ON seller.user_id = t.seller_id
WHERE t.buyer_id = @me

ORDER BY purchased_at DESC;

-- Expected result (as user ___):
--


-- ---------------------------------------------------------------------
-- 3. Following feed
-- Posts from people I follow, newest first, with like counts.
-- posts has no user_id; the author comes from posts -> outfits.user_id.
-- ---------------------------------------------------------------------
SET @me = 2;

SELECT p.post_id, p.caption, p.created_at,
       o.outfit_id, o.photo_url,
       u.username AS author,
       (SELECT COUNT(*) FROM post_likes pl
        WHERE pl.post_id = p.post_id) AS like_count
FROM follows f
JOIN outfits o ON o.user_id = f.following_id
JOIN posts p ON p.outfit_id = o.outfit_id
JOIN users u ON u.user_id = o.user_id
WHERE f.follower_id = @me
ORDER BY p.created_at DESC
LIMIT 20;

-- Expected result (as user ___):
--
