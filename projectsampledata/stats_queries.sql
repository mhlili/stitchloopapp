-- =====================================================================
-- Stats page queries: the SQL behind GET /users/me/stats?month=YYYY-MM
-- Run in Workbench with the seed data loaded. Run step 0 first.
-- =====================================================================

-- 0. Test values: the logged-in user and the month being viewed
SELECT user_id INTO @user FROM users WHERE email = 'ava@seed.test';
SET @month_start = DATE_FORMAT(CURDATE(), '%Y-%m-01');   -- this month; or e.g. '2026-10-01'

-- 1. Whole-wardrobe cost per wear (all time, the same for every month):
--    total spent on items / total wears of those items
SELECT ROUND(SUM(purchase_price) / NULLIF(SUM(wear_count), 0), 2) AS cost_per_wear,
       COALESCE(SUM(purchase_price), 0) AS total_spent,
       COALESCE(SUM(wear_count), 0)     AS total_wears
FROM item_wear_stats
WHERE user_id = @user AND purchase_price IS NOT NULL;

-- 2. Items sold and bought in the month, counted in one pass.
--    (seller_id = @user) is 1 or 0 per row, so SUM counts the matches.
SELECT COALESCE(SUM(seller_id = @user), 0) AS items_sold,
       COALESCE(SUM(buyer_id = @user), 0)  AS items_bought
FROM transactions
WHERE (seller_id = @user OR buyer_id = @user)
  AND purchased_at >= @month_start
  AND purchased_at <  @month_start + INTERVAL 1 MONTH;

-- 3. The rows behind those counts, to check them by eye
SELECT t.transaction_id, t.purchased_at, i.item_name,
       CASE WHEN t.seller_id = @user THEN 'sold' ELSE 'bought' END AS side
FROM transactions t
JOIN listings l ON l.listing_id = t.listing_id
JOIN items i    ON i.item_id = l.item_id
WHERE (t.seller_id = @user OR t.buyer_id = @user)
  AND t.purchased_at >= @month_start
  AND t.purchased_at <  @month_start + INTERVAL 1 MONTH
ORDER BY t.purchased_at DESC;

-- 4. For comparison: the old figure, the average of each item's own cost per wear.
--    It ignores never-worn items, so it's usually lower than step 1.
SELECT ROUND(AVG(cost_per_wear), 2) AS avg_of_item_cost_per_wear
FROM item_wear_stats
WHERE user_id = @user AND cost_per_wear IS NOT NULL;