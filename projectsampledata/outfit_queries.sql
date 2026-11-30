-- =====================================================================
-- Outfit queries: the SQL behind api/src/routes/outfits.js,
-- written so you can run and test each one in MySQL Workbench.
--
-- The API fills each ? from the request. Here, session variables
-- (@user, @outfit, ...) stand in for those values.
-- Uses the seed data (run seed.sql first), logged in as Ava.
--
-- Run one block at a time: highlight it and press Cmd/Ctrl + Enter.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 0. Pick test values
--    @user   = the logged-in user (req.userId in the API)
--    @outfit = the outfit being viewed or edited (req.params.id)
-- ---------------------------------------------------------------------
SELECT user_id INTO @user FROM users WHERE email = 'ava@seed.test';

SELECT outfit_id INTO @outfit
FROM outfits
WHERE user_id = @user
ORDER BY worn_on DESC, outfit_id DESC
LIMIT 1;

SELECT @user AS user_id, @outfit AS outfit_id;


-- ---------------------------------------------------------------------
-- 1. GET /outfits  (history page)
--    My outfits, newest first, with each one's caption if it was posted
-- ---------------------------------------------------------------------
SELECT o.outfit_id, o.photo_url, o.worn_on, p.post_id, p.caption
FROM outfits o
LEFT JOIN posts p ON p.outfit_id = o.outfit_id
WHERE o.user_id = @user
ORDER BY o.worn_on DESC, o.outfit_id DESC;


-- ---------------------------------------------------------------------
-- 2. GET /outfits/:id  (post editor and outfit detail)
--    The API runs these two queries and combines the results.
-- ---------------------------------------------------------------------

-- 2a. The outfit and its caption.
--     Scoped to @user, so another user's outfit returns no rows (the API's 404).
SELECT o.outfit_id, o.photo_url, o.worn_on, p.post_id, p.caption
FROM outfits o
LEFT JOIN posts p ON p.outfit_id = o.outfit_id
WHERE o.outfit_id = @outfit AND o.user_id = @user;

-- 2b. Its tagged items, with each item's main photo (the "see tags" sheet)
SELECT i.item_id, i.item_name,
       (SELECT img.image_url FROM item_images img
         WHERE img.item_id = i.item_id
         ORDER BY img.sort_order LIMIT 1) AS image_url
FROM outfit_items oi
JOIN items i ON i.item_id = oi.item_id
WHERE oi.outfit_id = @outfit
ORDER BY i.item_name;


-- ---------------------------------------------------------------------
-- 3. The wardrobe sheet: GET /items, the items Ava can tag
--    Note the item_id values here; you'll use some of them in step 4.
-- ---------------------------------------------------------------------
SELECT s.item_id, s.item_name, s.purchase_price, s.wear_count, s.cost_per_wear
FROM item_wear_stats s
WHERE s.user_id = @user
ORDER BY s.item_id DESC;


-- ---------------------------------------------------------------------
-- 4. PUT /outfits/:id  (the post editor's checkmark)
--    Saves the photo, caption and tags as one transaction.
--
--    Set @wanted to the item_ids that should be tagged after saving,
--    as a JSON array, using ids from step 3.
--    Ends with ROLLBACK so you can test it without changing anything.
--    Change ROLLBACK to COMMIT to keep the changes.
-- ---------------------------------------------------------------------
SET @photo   = 'https://placehold.co/600x800/EEEEEE/555555/png?text=edited+outfit';
SET @caption = 'testing the editor';
SET @wanted  = '[]';   -- e.g. '[3, 5]'

START TRANSACTION;

-- Lock the outfit row and confirm it's mine (no row = the API's 404)
SELECT outfit_id FROM outfits
WHERE outfit_id = @outfit AND user_id = @user
FOR UPDATE;

UPDATE outfits SET photo_url = @photo
WHERE outfit_id = @outfit AND user_id = @user;

-- Remove tags that aren't in @wanted.
-- JSON_TABLE turns the JSON array into rows, like a one-column table.
DELETE FROM outfit_items
WHERE outfit_id = @outfit
  AND item_id NOT IN (
        SELECT jt.item_id
        FROM JSON_TABLE(@wanted, '$[*]' COLUMNS (item_id INT PATH '$')) AS jt
  );

-- Add tags in @wanted that aren't there yet.
-- trg_outfit_items_owner checks each new row, so an item Ava
-- doesn't own makes this statement fail.
INSERT INTO outfit_items (outfit_id, item_id)
SELECT @outfit, jt.item_id
FROM JSON_TABLE(@wanted, '$[*]' COLUMNS (item_id INT PATH '$')) AS jt
WHERE jt.item_id NOT IN (
        SELECT item_id FROM outfit_items WHERE outfit_id = @outfit
);

-- Create the post, or update its caption if the outfit is already posted
INSERT INTO posts (outfit_id, caption) VALUES (@outfit, NULLIF(TRIM(@caption), '')) AS new
ON DUPLICATE KEY UPDATE caption = new.caption;

-- Check the result before deciding
SELECT o.photo_url, p.caption,
       (SELECT GROUP_CONCAT(oi.item_id ORDER BY oi.item_id)
          FROM outfit_items oi WHERE oi.outfit_id = o.outfit_id) AS tagged_item_ids
FROM outfits o
LEFT JOIN posts p ON p.outfit_id = o.outfit_id
WHERE o.outfit_id = @outfit;

ROLLBACK;   -- undo everything above; use COMMIT instead to keep it


-- ---------------------------------------------------------------------
-- 5. POST /outfits  (home screen's "browse images...")
--    Creates today's outfit with no tags and no post yet.
-- ---------------------------------------------------------------------
START TRANSACTION;

INSERT INTO outfits (user_id, photo_url, worn_on)
VALUES (@user, 'https://placehold.co/600x800/EEEEEE/555555/png?text=new+outfit', CURDATE());

SELECT LAST_INSERT_ID() AS new_outfit_id;

ROLLBACK;   -- use COMMIT to keep it


-- ---------------------------------------------------------------------
-- 6. Checks that the database protects the data
--    Each of these should FAIL or return nothing. That's the point.
-- ---------------------------------------------------------------------

-- 6a. Tagging someone else's item: should fail with
--     "You can only tag items you own" (from trg_outfit_items_owner)
SELECT i.item_id INTO @not_mine
FROM items i JOIN users u ON u.user_id = i.user_id
WHERE u.email = 'ben@seed.test'
LIMIT 1;

INSERT INTO outfit_items (outfit_id, item_id) VALUES (@outfit, @not_mine);

-- 6b. Viewing someone else's outfit: should return no rows (the API's 404)
SELECT o.outfit_id INTO @bens_outfit
FROM outfits o JOIN users u ON u.user_id = o.user_id
WHERE u.email = 'ben@seed.test'
LIMIT 1;

SELECT o.outfit_id, o.photo_url
FROM outfits o
WHERE o.outfit_id = @bens_outfit AND o.user_id = @user;

-- 6c. Posting the same outfit twice: the UNIQUE key on posts.outfit_id
--     turns the second insert into an update instead of a duplicate row
SELECT COUNT(*) AS posts_for_this_outfit FROM posts WHERE outfit_id = @outfit;
