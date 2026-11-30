-- =====================================================================
-- Stitch Loop: Community queries (for groupXX_queries_and_output.pdf)
-- Tables: posts, post_likes, post_saves, follows
--   plus outfits, outfit_items, items, listings and the item_wear_stats view
-- Expected results below assume projectsampledata/seed.sql has been run (including the
-- Community extra-saves block). Other test accounts in the shared
-- database can add extra rows.
-- =====================================================================


-- ---------------------------------------------------------------------
-- Q1. Resale candidates: "loved by others, ignored by the owner"
--
-- Which garments do other users keep saving from outfit posts, while the
-- person who owns them has worn them fewer than 3 times? These are the
-- strongest candidates to resell, which connects the social feed to the
-- app's goal of getting unworn clothes back into circulation.
--
-- - A save counts toward every item tagged in the saved outfit.
-- - Saves by the item's current owner don't count.
-- - Wear counts come from the item_wear_stats view, which only counts
--   the current owner's outfits since they acquired the item.
-- - Items that already have an active listing are skipped.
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

-- Expected:
--   Flower Print Dress | ava_wears   | saved by 4 | worn 2 | 10 days ago
--   Grey Hoodie        | ben.thrifts | saved by 2 | worn 2 |  4 days ago
--   White Graphic Tee  | ben.thrifts | saved by 2 | worn 2 |  1 day ago
-- Skipped on purpose: finn's Olive Chinos and White Sneakers (saved by 3,
-- but worn 3 times), ava's Beige Windbreaker (already listed).


-- ---------------------------------------------------------------------
-- Q2. Creator engagement leaderboard
--
-- For each user who has posted, how many posts have they shared, how many
-- likes and saves did those posts receive in total, how many saves do they
-- average per post, and how many followers do they have?
--
-- Likes and saves are counted in separate subqueries before joining.
-- Joining post_likes and post_saves to posts directly would pair every
-- like with every save on the same post and inflate both counts
-- (a fan trap).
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

-- Expected:
--   ava_wears    | 4 posts | 14 likes | 8 saves | 2.0 | 4 followers
--   ben.thrifts  | 3       |  5       | 4       | 1.3 | 2
--   finn_fits    | 2       |  4       | 3       | 1.5 | 3
--   chloe_closet | 3       |  8       | 1       | 0.3 | 3
--   ella.vintage | 3       |  8       | 1       | 0.3 | 3
--   dev_denim    | 2       |  2       | 0       | 0.0 | 1


-- ---------------------------------------------------------------------
-- Q3. "Discover" feed: posts liked by people you follow
--
-- Which posts from users I DON'T follow yet have been liked by people I
-- DO follow? Ranked by how many of the people I follow liked each one.
-- This is how the app could suggest new accounts to follow.
-- ---------------------------------------------------------------------
SET @me = (SELECT user_id FROM users WHERE username = 'ella.vintage');

SELECT p.post_id,
       author.username            AS author,
       p.caption,
       COUNT(DISTINCT pl.user_id) AS liked_by_people_you_follow
FROM users viewer
JOIN follows f     ON f.follower_id  = viewer.user_id
JOIN post_likes pl ON pl.user_id     = f.following_id
JOIN posts p       ON p.post_id      = pl.post_id
JOIN outfits o     ON o.outfit_id    = p.outfit_id
JOIN users author  ON author.user_id = o.user_id
WHERE viewer.username = 'ella.vintage'
  AND o.user_id <> viewer.user_id
  AND NOT EXISTS (
        SELECT 1 FROM follows f2
        WHERE f2.follower_id  = viewer.user_id
          AND f2.following_id = o.user_id
  )
GROUP BY p.post_id, author.username, p.caption, p.created_at
ORDER BY liked_by_people_you_follow DESC, p.created_at DESC
LIMIT 10;

-- Expected for ella.vintage (who follows ava, chloe and finn, but not ben):
--   ben.thrifts | thrift haul tee     | liked by 2
--   ben.thrifts | hiking-ish          | liked by 2
--   ben.thrifts | lazy sunday uniform | liked by 1
