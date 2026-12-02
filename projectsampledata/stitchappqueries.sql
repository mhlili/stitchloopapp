-- =====================================================================
-- Stitch Loop: queries and output (group2_queries_and_output)
-- CS3200 Introduction to Databases
--
-- Stitch Loop is a wardrobe and secondhand marketplace app. Users log
-- their clothes, post outfits tagged with the items they wore, follow
-- each other, and buy and sell items. The goal is to get clothes that
-- sit unworn back into circulation.
--
-- Data: the five demo accounts (maggie@test.com and danna, jun, samara,
-- scarlett @demo.test), loaded by projectsampledata/demo_users.sql.
-- Dates in the demo data are relative to when it was loaded, so day
-- counts depend on the run date.
--
-- Every query is read-only. Q6b calls the purchase procedure on a
-- listing that is already sold, so it is rejected and nothing changes.
--
-- Run in MySQL Workbench one query at a time (highlight, Ctrl+Enter).
-- =====================================================================


-- ---------------------------------------------------------------------
-- Q1. Resale candidates: "loved by others, ignored by the owner"
--
-- Which garments do other users keep saving from outfit posts, while the
-- person who owns them has worn them fewer than 3 times? These are the
-- strongest candidates to resell, connecting the social feed to the
-- app's goal of getting unworn clothes back into circulation.
--
-- - A save counts toward every item tagged in the saved outfit.
-- - Saves by the item's current owner don't count.
-- - Wear counts come from the item_wear_stats view, which only counts
--   the current owner's outfits since they acquired the item.
-- - Items that already have an active listing are skipped.
--
-- Tables: post_saves, posts, outfit_items, items, users, listings,
--         item_wear_stats (view)
-- ---------------------------------------------------------------------
SELECT i.item_id,
       i.item_name,
       owner.username             AS owner,
       COUNT(DISTINCT ps.user_id) AS saved_by_users,
       ws.wear_count,
       ws.days_since_worn
FROM post_saves ps
JOIN posts p            ON p.post_id     = ps.post_id
JOIN outfit_items oi    ON oi.outfit_id  = p.outfit_id
JOIN items i            ON i.item_id     = oi.item_id
JOIN users owner        ON owner.user_id = i.user_id
JOIN item_wear_stats ws ON ws.item_id    = i.item_id
WHERE ps.user_id <> i.user_id
  AND ws.wear_count < 3
  AND NOT EXISTS (
        SELECT 1 FROM listings l
        WHERE l.item_id = i.item_id
          AND l.status = 'active'
  )
GROUP BY i.item_id, i.item_name, owner.username,
         ws.wear_count, ws.days_since_worn
ORDER BY saved_by_users DESC, ws.wear_count ASC, i.item_name
LIMIT 10;

-- ---------------------------------------------------------------------
-- Q2. Creator engagement leaderboard
--
-- For each user who has posted, how many posts have they shared, how many
-- likes and saves did those posts receive, how many saves do they average
-- per post, and how many followers do they have?
--
-- Likes and saves are counted in separate subqueries before joining.
-- Joining post_likes and post_saves to posts directly would pair every
-- like with every save on the same post and inflate both counts
-- (a fan trap).
--
-- Tables: users, outfits, posts, post_likes, post_saves, follows
-- ---------------------------------------------------------------------
SELECT u.username,
       COUNT(p.post_id)                                        AS posts,
       COALESCE(SUM(lk.likes), 0)                              AS likes_received,
       COALESCE(SUM(sv.saves), 0)                              AS saves_received,
       ROUND(COALESCE(SUM(sv.saves), 0) / COUNT(p.post_id), 1) AS saves_per_post,
       (SELECT COUNT(*) FROM follows f
         WHERE f.following_id = u.user_id)                     AS followers
FROM users u
JOIN outfits o ON o.user_id   = u.user_id
JOIN posts p   ON p.outfit_id = o.outfit_id
LEFT JOIN (SELECT post_id, COUNT(*) AS likes
           FROM post_likes GROUP BY post_id) lk ON lk.post_id = p.post_id
LEFT JOIN (SELECT post_id, COUNT(*) AS saves
           FROM post_saves GROUP BY post_id) sv ON sv.post_id = p.post_id
GROUP BY u.user_id, u.username
ORDER BY saves_received DESC, likes_received DESC, u.username;

-- ---------------------------------------------------------------------
-- Q3. "Discover" feed: posts liked by people you follow
--
-- Which posts from users I DON'T follow yet have been liked by people I
-- DO follow? Ranked by how many of the people I follow liked each one.
-- This is how the app could suggest new accounts to follow.
--
-- Viewer: jun. In the demo data everyone follows everyone except that
-- Jun hasn't followed Scarlett back, so Scarlett's posts should appear.
--
-- Tables: users, follows, post_likes, posts, outfits
-- ---------------------------------------------------------------------
SET @me = (SELECT user_id FROM users WHERE email = 'jun@demo.test');

SELECT p.post_id,
       author.username            AS author,
       p.caption,
       COUNT(DISTINCT pl.user_id) AS liked_by_people_you_follow
FROM follows f
JOIN post_likes pl ON pl.user_id     = f.following_id
JOIN posts p       ON p.post_id      = pl.post_id
JOIN outfits o     ON o.outfit_id    = p.outfit_id
JOIN users author  ON author.user_id = o.user_id
WHERE f.follower_id = @me
  AND o.user_id <> @me
  AND NOT EXISTS (
        SELECT 1 FROM follows f2
        WHERE f2.follower_id  = @me
          AND f2.following_id = o.user_id
  )
GROUP BY p.post_id, author.username, p.caption, p.created_at
ORDER BY liked_by_people_you_follow DESC, p.created_at DESC
LIMIT 10;

-- ---------------------------------------------------------------------
-- Q4. Wardrobe value report: who gets the most out of their clothes?
--
-- For each user: how many items they own, how much they spent, how many
-- total wears those items got, their whole-wardrobe cost per wear
-- (total spent / total wears), how many items they've never worn, and
-- how many items they've sold and bought on the marketplace.
-- Lower cost per wear means the wardrobe is being used well.
--
-- Cost per wear only counts items with a known purchase price, so items
-- without a price don't dilute the figure.
--
-- Tables: users, transactions, item_wear_stats (view over items,
--         outfit_items, outfits)
-- ---------------------------------------------------------------------
SELECT u.username,
       COUNT(s.item_id)                                AS items_owned,
       COALESCE(SUM(s.purchase_price), 0)              AS total_spent,
       COALESCE(SUM(CASE WHEN s.purchase_price IS NOT NULL
                         THEN s.wear_count END), 0)    AS total_wears,
       ROUND(SUM(s.purchase_price) /
             NULLIF(SUM(CASE WHEN s.purchase_price IS NOT NULL
                             THEN s.wear_count END), 0), 2) AS cost_per_wear,
       COALESCE(SUM(s.wear_count = 0), 0)              AS never_worn,
       (SELECT COUNT(*) FROM transactions t
         WHERE t.seller_id = u.user_id)                AS items_sold,
       (SELECT COUNT(*) FROM transactions t
         WHERE t.buyer_id = u.user_id)                 AS items_bought
FROM users u
LEFT JOIN item_wear_stats s ON s.user_id = u.user_id
GROUP BY u.user_id, u.username
ORDER BY cost_per_wear DESC;

-- ---------------------------------------------------------------------
-- Q5. Bottom of the Closet: money sitting unworn
--
-- For each user: how many items have gone unworn past their own reminder
-- setting (user_settings.reminder_after_days, 30 by default), what those
-- items cost, how much they could recover by listing them at the
-- suggested half price, and how many items they have already listed
-- from Bottom of the Closet.
--
-- The bottom_of_closet view applies each user's own reminder window and
-- leaves out items that are already listed.
--
-- Tables: users, listings, bottom_of_closet (view over item_wear_stats,
--         user_settings, item_images, listings)
-- ---------------------------------------------------------------------
SELECT u.username,
       COUNT(b.item_id)                    AS unworn_items,
       COALESCE(SUM(b.purchase_price), 0)  AS money_spent_on_them,
       COALESCE(SUM(b.suggested_price), 0) AS could_recover,
       MAX(b.days_since_worn)              AS longest_unworn_days,
       (SELECT COUNT(*) FROM listings l
         WHERE l.user_id = u.user_id
           AND l.source  = 'closet')       AS listed_from_closet
FROM users u
LEFT JOIN bottom_of_closet b ON b.user_id = u.user_id
GROUP BY u.user_id, u.username
ORDER BY money_spent_on_them DESC;

-- ---------------------------------------------------------------------
-- Q6. Marketplace: completed sales, and the database protecting them
--
-- 6a. Every completed sale: what sold, who sold it, who bought it, the
--     price, whether it was listed by hand or from Bottom of the Closet,
--     and how many times the buyer has worn it since. Purchases are
--     recorded by the purchase_listing stored procedure, which logs the
--     transaction, marks the listing sold, moves the item to the buyer
--     and notifies both users in one transaction.
--
-- Tables: transactions, listings, items, users (twice: seller and buyer),
--         item_wear_stats (view)
-- ---------------------------------------------------------------------
SELECT t.transaction_id,
       t.purchased_at,
       i.item_name,
       seller.username AS seller,
       buyer.username  AS buyer,
       l.price,
       l.source,
       ws.wear_count   AS buyer_wears_since
FROM transactions t
JOIN listings l         ON l.listing_id   = t.listing_id
JOIN items i            ON i.item_id      = l.item_id
JOIN users seller       ON seller.user_id = t.seller_id
JOIN users buyer        ON buyer.user_id  = t.buyer_id
JOIN item_wear_stats ws ON ws.item_id     = i.item_id
ORDER BY t.purchased_at DESC;

-- 6b. Can someone buy an item that has already sold?
--     Try to buy the first sold listing again. The procedure locks the
--     listing row (SELECT ... FOR UPDATE), sees it isn't active, and
--     raises an error, so no transaction is written and nothing changes.
--     Expected: Error Code 1644. Listing is no longer available
SET @sold_listing = (SELECT listing_id FROM listings
                     WHERE status = 'sold'
                     ORDER BY listing_id LIMIT 1);
SET @buyer = (SELECT user_id FROM users WHERE email = 'jun@demo.test');

CALL purchase_listing(@sold_listing, @buyer);