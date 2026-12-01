-- =====================================================================
-- Migration: follow and like notification triggers
-- Adds the two triggers from commit ec610fb to a database that already
-- has the schema (the team's shared Railway database, or your own copy),
-- instead of rerunning schema.sql, so nobody's data is wiped.
--
-- Adds only triggers: no tables, columns or data change. Safe to rerun,
-- because each trigger is dropped (if it exists) before being created.
-- Run the whole file in MySQL Workbench (it needs DELIMITER).
--
-- What changes:
--   trg_follows_notify    -> 'follow' notification to the followed user
--   trg_post_likes_notify -> 'like' notification to the post's author
--                            (not when you like your own post)
-- Rows that already exist in follows and post_likes don't get
-- notifications; only new follows and likes from now on do.
-- =====================================================================

DROP TRIGGER IF EXISTS trg_follows_notify;
DROP TRIGGER IF EXISTS trg_post_likes_notify;

DELIMITER $$

-- Notify a user when someone follows them.
CREATE TRIGGER trg_follows_notify
AFTER INSERT ON follows
FOR EACH ROW
BEGIN
    DECLARE v_follower_name VARCHAR(50);

    SELECT username INTO v_follower_name
    FROM users
    WHERE user_id = NEW.follower_id;

    INSERT INTO notifications (user_id, notification_type, message)
    VALUES (
        NEW.following_id,
        'follow',
        CONCAT('@', v_follower_name, ' started following you')
    );
END$$

-- Notify the post's author when someone else likes their post.
CREATE TRIGGER trg_post_likes_notify
AFTER INSERT ON post_likes
FOR EACH ROW
BEGIN
    DECLARE v_liker_name VARCHAR(50);
    DECLARE v_post_owner_id INT;

    SELECT username INTO v_liker_name
    FROM users
    WHERE user_id = NEW.user_id;

    SELECT o.user_id INTO v_post_owner_id
    FROM posts p
    JOIN outfits o ON o.outfit_id = p.outfit_id
    WHERE p.post_id = NEW.post_id;

    IF v_post_owner_id IS NOT NULL AND v_post_owner_id <> NEW.user_id THEN
        INSERT INTO notifications (user_id, notification_type, message)
        VALUES (
            v_post_owner_id,
            'like',
            CONCAT('@', v_liker_name, ' liked your post')
        );
    END IF;
END$$

DELIMITER ;

-- Check: both triggers should be listed
SHOW TRIGGERS WHERE `Trigger` IN ('trg_follows_notify', 'trg_post_likes_notify');
