-- =====================================================================
-- Marketplace queries: the SQL behind api/src/routes/listings.js,
-- written so you can run and test each one in MySQL Workbench.
--
-- The API fills each ? from the request. Here, session variables
-- (@user, @listing, ...) stand in for those values.
-- Uses the seed data (run seed.sql first), logged in as Ava.
--
-- Run one block at a time: highlight it and press Cmd/Ctrl + Enter.
-- =====================================================================

-- =====================================================================
-- Stitch Loop: Marketplace queries (for groupXX_queries_and_output.pdf)
-- Tables: listings, transactions, plus items and users
-- Expected results assume projectsampledata/seed.sql has been run.
-- Run step 0 first.
-- =====================================================================


-- 0. Test values: the logged-in user and a listing they could buy
SET @me = (SELECT user_id FROM users WHERE email = 'ava@seed.test');

SELECT listing_id INTO @listing
FROM listings
WHERE status = 'active' AND user_id <> @me
ORDER BY listed_at DESC
LIMIT 1;


-- ---------------------------------------------------------------------
-- Q1. Browse the marketplace
-- Everything for sale except my own listings, newest first.
-- ---------------------------------------------------------------------
SELECT l.listing_id, l.price, i.item_name, i.size, u.username AS seller
FROM listings l
JOIN items i ON i.item_id = l.item_id
JOIN users u ON u.user_id = l.user_id
WHERE l.status = 'active'
  AND l.user_id <> @me
ORDER BY l.listed_at DESC;

-- Expected:
--   (run and fill in)


-- ---------------------------------------------------------------------
-- Q2. My listings
-- What I'm currently selling.
-- ---------------------------------------------------------------------
SELECT l.listing_id, l.price, l.listed_at, i.item_name
FROM listings l
JOIN items i ON i.item_id = l.item_id
WHERE l.status = 'active'
  AND l.user_id = @me
ORDER BY l.listed_at DESC;



-- ---------------------------------------------------------------------
-- Q3. List an item for sale
-- trg_listings_owner rejects the insert if I don't own the item.
-- Ends with ROLLBACK so nothing is saved.
-- ---------------------------------------------------------------------
SELECT item_id INTO @my_item
FROM items i
WHERE i.user_id = @me
  AND NOT EXISTS (SELECT 1 FROM listings l
                  WHERE l.item_id = i.item_id AND l.status = 'active')
LIMIT 1;

START TRANSACTION;
INSERT INTO listings (item_id, user_id, price) VALUES (@my_item, @me, 12.00);
SELECT listing_id, item_id, price, status FROM listings WHERE listing_id = LAST_INSERT_ID();
ROLLBACK;



-- ---------------------------------------------------------------------
-- Q4. Buy a listing
-- purchase_listing records the transaction, marks the listing sold,
-- gives the item to the buyer, and notifies both users in one step.
-- It saves its own changes, so re-run seed.sql to reset afterward.
-- ---------------------------------------------------------------------
CALL purchase_listing(@listing, @me);

SELECT l.status, i.user_id AS new_owner, i.purchase_price
FROM listings l
JOIN items i ON i.item_id = l.item_id
WHERE l.listing_id = @listing;


-- ---------------------------------------------------------------------
-- 4. List an item for sale
-- Puts one of my items up for sale at a price I choose.
-- source = 'manual' means it was listed by hand, not from Bottom of the Closet.
-- trg_listings_owner rejects the insert if I don't own the item.
-- Ends with ROLLBACK so nothing is saved; use COMMIT to keep it.
-- ---------------------------------------------------------------------
SET @me = 2;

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


