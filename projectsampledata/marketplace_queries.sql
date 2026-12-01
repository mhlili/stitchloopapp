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


-- =====================================================================
-- Queries 4-6 cover the rest of api/src/routes/listings.js.
-- They look up the test user by email instead of a hardcoded id,
-- so they keep working if the seed users get different ids.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 4. My listings (GET /listings/mine)
-- My storefront: my active listings, newest first, with the main photo.
-- source is 'manual' or 'closet' (listed from Bottom of the Closet).
-- ---------------------------------------------------------------------
SET @me = (SELECT user_id FROM users WHERE email = 'ava@seed.test');

SELECT l.listing_id, l.price, l.source, l.listed_at,
       i.item_id, i.item_name,
       (SELECT img.image_url FROM item_images img
        WHERE img.item_id = i.item_id
        ORDER BY img.sort_order LIMIT 1) AS image_url
FROM listings l
JOIN items i ON i.item_id = l.item_id
WHERE l.user_id = @me AND l.status = 'active'
ORDER BY l.listed_at DESC;

-- Expected result (as ava):
--


-- ---------------------------------------------------------------------
-- 5. List an item for sale (POST /listings)
-- Puts one of my unlisted items up for sale at a price I choose.
-- source = 'manual' means it was listed by hand, not from Bottom of the Closet.
-- trg_listings_owner rejects the insert if I don't own the item, and the
-- unique index on listings.active_item_id rejects listing it twice.
-- Ends with ROLLBACK so nothing is saved.
-- ---------------------------------------------------------------------
SET @me = (SELECT user_id FROM users WHERE email = 'ava@seed.test');

SELECT item_id INTO @my_item
FROM items i
WHERE i.user_id = @me
  AND NOT EXISTS (SELECT 1 FROM listings l
                  WHERE l.item_id = i.item_id AND l.status = 'active')
LIMIT 1;

START TRANSACTION;

INSERT INTO listings (item_id, user_id, price, source)
VALUES (@my_item, @me, 12.00, 'manual');

SELECT listing_id, item_id, price, source, status
FROM listings WHERE listing_id = LAST_INSERT_ID();

ROLLBACK;

-- Expected result (as ava):
--


-- ---------------------------------------------------------------------
-- 6. Buy a listing (POST /listings/:id/purchase)
-- purchase_listing logs the transaction, marks the listing sold, gives
-- the item to the buyer, and notifies both users, all in one step.
--
-- WARNING: the procedure commits its own transaction, so this really
-- buys the item and cannot be rolled back. Run it only on your own test
-- database. On the shared database, re-running seed.sql to undo it wipes
-- the seed users' data for the whole team.
-- ---------------------------------------------------------------------
SET @me = (SELECT user_id FROM users WHERE email = 'ava@seed.test');

-- the newest listing that isn't mine
SELECT listing_id INTO @listing
FROM listings
WHERE status = 'active' AND user_id <> @me
ORDER BY listed_at DESC
LIMIT 1;

CALL purchase_listing(@listing, @me);

-- the listing is now sold, and I own the item at the sale price
SELECT l.listing_id, l.status, i.item_id,
       i.user_id AS new_owner, i.purchase_price, i.acquired_at
FROM listings l
JOIN items i ON i.item_id = l.item_id
WHERE l.listing_id = @listing;

-- Expected result (as ava):
--
