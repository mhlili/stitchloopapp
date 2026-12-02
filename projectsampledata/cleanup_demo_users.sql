-- =====================================================================
-- Demo cleanup: delete every user except maggie@test.com
--
-- Runs inside a transaction and does NOT commit by itself.
-- After it runs, look at the "after" counts at the bottom, then run
-- COMMIT; to keep the changes, or ROLLBACK; to undo everything.
-- Don't close Workbench in between: closing it rolls everything back.
-- =====================================================================

-- Workbench blocks multi-row DELETEs by default (safe updates); allow them
-- for this script only. It's switched back on at the end.
SET SQL_SAFE_UPDATES = 0;

START TRANSACTION;

-- The one user we keep. If this email isn't found, @keep is NULL and every
-- DELETE below matches nothing, so the script can't delete Maggie by accident.
SET @keep = (SELECT user_id FROM users WHERE email = 'maggie@test.com');
SELECT @keep AS keeping_user_id;

-- BEFORE: what exists right now
SELECT
    (SELECT COUNT(*) FROM users)                               AS users,
    (SELECT COUNT(*) FROM users WHERE user_id <> @keep)        AS users_to_delete,
    (SELECT COUNT(*) FROM items WHERE user_id = @keep)         AS maggie_items,
    (SELECT COUNT(*) FROM outfits WHERE user_id = @keep)       AS maggie_outfits,
    (SELECT COUNT(*) FROM transactions)                        AS transactions,
    (SELECT COUNT(*) FROM listings)                            AS listings;

-- 1. Sales that involve anyone being deleted.
--    transactions -> listings and users use RESTRICT, so these have to go
--    first or deleting the users fails (error 1451).
DELETE t
FROM transactions t
JOIN listings l ON l.listing_id = t.listing_id
WHERE t.buyer_id  <> @keep
   OR t.seller_id <> @keep
   OR l.user_id   <> @keep;

-- 2. Listings made by someone being deleted, or for an item someone being
--    deleted owns now (for example an item Maggie sold to Ava).
--    listings -> items and users also use RESTRICT.
DELETE l
FROM listings l
JOIN items i ON i.item_id = l.item_id
WHERE l.user_id <> @keep
   OR i.user_id <> @keep;

-- 3. The users. ON DELETE CASCADE removes everything else of theirs:
--    settings, follows, notifications, items (with photos, tag links and
--    outfit tags), outfits (with posts), likes and saves.
DELETE FROM users WHERE user_id <> @keep;

-- 4. Maggie's old notifications ("@ava_wears started following you" etc.)
--    point at users who no longer exist. New ones are created by the
--    triggers when the demo users follow and like her.
DELETE FROM notifications WHERE user_id = @keep;

-- AFTER: expected 1 user (maggie) and 0 of everything that belonged to others
SELECT
    (SELECT COUNT(*) FROM users)                               AS users_left,
    (SELECT GROUP_CONCAT(email) FROM users)                    AS remaining_emails,
    (SELECT COUNT(*) FROM items WHERE user_id = @keep)         AS maggie_items,
    (SELECT COUNT(*) FROM outfits WHERE user_id = @keep)       AS maggie_outfits,
    (SELECT COUNT(*) FROM items WHERE user_id <> @keep)        AS other_items,
    (SELECT COUNT(*) FROM follows)                             AS follows,
    (SELECT COUNT(*) FROM transactions)                        AS transactions,
    (SELECT COUNT(*) FROM listings)                            AS listings;

SET SQL_SAFE_UPDATES = 1;

-- Now run ONE of these by itself:
--   COMMIT;     keep the cleanup
--   ROLLBACK;   undo everything above
