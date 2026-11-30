-- =====================================================================
-- Migration: auto-listing -> Bottom of the Closet reminders
-- Run ONCE on a database that already has the old schema (the team's
-- shared Railway database, or your own copy) instead of rerunning
-- schema.sql, so nobody's data is wiped. Then rerun seed.sql if you
-- use the seed data, since it now writes the new columns.
--
-- What changes:
--   user_settings: auto_list_after_days -> reminder_after_days,
--                  auto_list_enabled removed (reminders are for everyone)
--   listings.source: 'auto' -> 'closet'
--   bottom_of_closet view: rebuilt for reminders
-- =====================================================================

SET SQL_SAFE_UPDATES = 0;

-- 1. user_settings: rename the days column, drop the on/off switch
ALTER TABLE user_settings DROP CHECK chk_auto_list_days;
ALTER TABLE user_settings RENAME COLUMN auto_list_after_days TO reminder_after_days;
ALTER TABLE user_settings DROP COLUMN auto_list_enabled;
ALTER TABLE user_settings ADD CONSTRAINT chk_reminder_days CHECK (reminder_after_days > 0);

-- 2. listings.source: allow 'closet' instead of 'auto'
ALTER TABLE listings DROP CHECK chk_listing_source;
UPDATE listings SET source = 'closet' WHERE source = 'auto';
ALTER TABLE listings ADD CONSTRAINT chk_listing_source CHECK (source IN ('manual', 'closet'));

-- 3. Rebuild the view
DROP VIEW IF EXISTS bottom_of_closet;

-- "Bottom of the Closet": items their owner hasn't worn in at least
-- reminder_after_days (30 unless they change it) and that aren't listed.
-- Shown to every user; nothing is listed automatically. The app suggests
-- half the purchase price, and the owner chooses whether to list it.
CREATE VIEW bottom_of_closet AS
SELECT
    s.item_id,
    s.user_id,
    s.item_name,
    s.purchase_price,
    s.wear_count,
    s.cost_per_wear,
    s.last_worn_on,
    s.days_since_worn,
    COALESCE(us.reminder_after_days, 30)  AS reminder_after_days,
    ROUND(s.purchase_price * 0.5, 2)      AS suggested_price,
    (SELECT img.image_url FROM item_images img
      WHERE img.item_id = s.item_id
      ORDER BY img.sort_order LIMIT 1)    AS image_url
FROM item_wear_stats s
LEFT JOIN user_settings us ON us.user_id = s.user_id
WHERE s.days_since_worn >= COALESCE(us.reminder_after_days, 30)
  AND NOT EXISTS (
        SELECT 1 FROM listings l
        WHERE l.item_id = s.item_id AND l.status = 'active'
  );

SET SQL_SAFE_UPDATES = 1;

-- Check: should list reminder_after_days and no auto_list columns
SHOW COLUMNS FROM user_settings;
