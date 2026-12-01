# Stitch Loop

A school project for a database design class: a wardrobe app where users log their clothes, photograph outfits and tag the items they wore, track cost-per-wear, follow other users' outfit posts, and buy secondhand items from each other in a marketplace. The database design is the graded centerpiece, so favor clear, explainable SQL over clever abstractions.

## Repo layout

- `README.md` team setup guide (tunnel, `.env` files, end-to-end test, troubleshooting). Keep it in sync when setup steps change.
- `api/` Express 5 REST API (Node, ES modules). Runs on each teammate's laptop during development.
- `api/schema.sql` the full MySQL 8 schema: tables, triggers, views, the purchase procedure
- `api/src/routes/` one file per feature (`auth`, `items`, `outfits`, `feed`, `listings`, `users`), mounted in `api/src/index.js`
- `mobile/` Expo app (Expo Router, JavaScript `.jsx` files), run in Expo Go. `mobile/AGENTS.md` has Expo-specific rules.
- `mobile/src/app/` screens only (Expo Router treats every file here as a route); `mobile/src/components/` shared UI (`AppHeader`, `TagSheet`, `PhotoRow`); `mobile/src/lib/` helpers (`api.js`, `upload.js`, `dates.js`)
- `projectsampledata/` `seed.sql` (six `@seed.test` users: 32 items, 29 outfits), `maggie_setup.sql` (test user `maggie@test.com`, run after the seed), and the class deliverable query files (`outfit_queries.sql`, `community_queries.sql`, `stats_queries.sql`, `marketplace_queries.sql`, `wardrobe_queries.sql`), which document expected results against the seed data. `migrate_closet_reminders.sql` and `add_closet_items.sql` are only for databases created before the reminders change; the shared database has already had both.
- `projectguides/` how-to guides for the team: `AddQueriesToAPI.md`, `SettingUpYourOwnTestDatabase.md` (for the teammate without a seat on the shared Railway project),
- `projectguides/model_eer.mwb` EER diagram for project submission 

## Commands

- DB tunnel (needed for the API and Workbench): `railway connect MySQL --tunnel-only --port 33061` from the repo root, left running. The database has no public address.
- API: `cd api && npm install && npm run dev` (port 3000, `node --watch`)
- App: `cd mobile && npx expo start` (scan the QR code with Expo Go; add `-c` to clear the cache after editing `mobile/.env`)
- Schema: run `api/schema.sql` in MySQL Workbench through the tunnel (`127.0.0.1:33061`). It uses `DELIMITER`, so it can't be run through `mysql2`. It drops and recreates every table, wiping the whole team's data, so never re-run it without telling the team.
- Sample data: a new database is built with `schema.sql` → `seed.sql` → `maggie_setup.sql`. The shared database already has all of it. All test users have password `pass123`; test as `maggie@test.com`. Re-running `seed.sql` deletes and recreates only the `@seed.test` users (it has no transaction), which also removes Maggie's follows and purchases; re-run Parts 5 and 6 of `maggie_setup.sql` after.
- Sample data is the source of truth in the repo: change `seed.sql` with targeted edits, never by replacing the whole file, and keep it matching the shared database. If the shared database needs a data change, write it as a small add-only script or statements, as with `add_closet_items.sql`. The `community_queries.sql` expected results depend on the seed's "Community: extra saves" block.

## Environment

- `api/.env`: `DATABASE_URL` (`mysql://root:PASSWORD@127.0.0.1:33061/railway` through the tunnel; the password comes from the tunnel output), `JWT_SECRET` (the same value for the whole team, from the team notes), `PORT`
- `mobile/.env`: `EXPO_PUBLIC_API_URL` (the laptop's LAN IP like `http://192.168.x.x:3000`, never `localhost`, which is the phone itself in Expo Go), `EXPO_PUBLIC_CLOUDINARY_CLOUD_NAME`, `EXPO_PUBLIC_CLOUDINARY_UPLOAD_PRESET` (unsigned preset). Everything here is bundled into the app, so no secrets.
- Never commit `.env` files; keep `.env.example` files up to date when adding variables. Restart Expo after editing `mobile/.env`.

## Architecture

- Phone (Expo Go) -> Express API on a teammate's laptop (same Wi-Fi) -> one shared MySQL database on Railway, reached through the Railway CLI tunnel
- Images are uploaded from the phone straight to Cloudinary (`mobile/src/lib/upload.js`); only the returned URL is stored in MySQL. Never store image data in the database.
- Auth: bcryptjs password hashes, JWT in an `Authorization: Bearer` header, token kept in `expo-secure-store` (`localStorage` when running on web). `requireAuth` middleware sets `req.userId` from the token without checking the user still exists, so after a schema reset old logins fail with a foreign key error until the user logs out.
- The app must keep working in Expo Go: don't add libraries that need custom native code or a development build.

## API conventions

- Raw SQL with `mysql2/promise` and `?` placeholders only, never string-built queries. No ORM: showing the SQL is the point of the class.
- Multi-statement writes go through `withTransaction(conn => ...)` in `api/src/db.js`.
- Express 5 forwards async errors to the handler in `api/src/index.js`, which maps `SQLSTATE 45000` (our triggers and procedure) to 400 with `err.sqlMessage`, `ER_DUP_ENTRY` to 409, and `ER_NO_REFERENCED_ROW_2` (foreign key points at a missing row) to 400 "Something this refers to does not exist". Anything else is logged and returned as 500, including `ER_CHECK_CONSTRAINT_VIOLATED` and errors thrown with an `err.status`.
- When adding a query, also add a runnable version with expected output to the matching file in `projectsampledata/` (see `projectguides/AddQueriesToAPI.md`).
- Enforce business rules in the database where reasonable (constraints, triggers), and keep route handlers thin.

## Data model decisions (keep these unless asked to change them)

- `items.user_id` is the CURRENT owner and changes when an item is bought. Because of that, `listings.user_id` (seller at listing time) and `transactions.seller_id` / `buyer_id` are intentionally stored, not redundant.
- An item is "for sale" when it has an active listing. There is no `items.status` column. A generated column `listings.active_item_id` with a unique index allows only one active listing per item.
- Purchases happen only through the stored procedure `CALL purchase_listing(listing_id, buyer_id)`: it locks the listing (`FOR UPDATE`), validates, logs the transaction, marks the listing sold, transfers ownership (sets `purchase_price` to the sale price and `acquired_at` to now), and notifies both users, all atomically. `transactions.listing_id` is UNIQUE.
- Cost-per-wear and "Bottom of the Closet" come from the views `item_wear_stats` and `bottom_of_closet`. Wear counts are derived from `outfit_items` joined to `outfits`, only counting the current owner's wears since `acquired_at`. Never store a wear count.
- The Stats page's cost per wear is whole-wardrobe and all-time: `SUM(purchase_price) / SUM(wear_count)` over items with a purchase price, so it doesn't change with the month. It is deliberately not the average of each item's cost per wear (that skips never-worn items). Items sold and bought are counted per month from `transactions` (`GET /users/me/stats?month=YYYY-MM`, default this month).
- Bottom of the Closet is a reminder, not auto-listing: nothing is listed automatically. `bottom_of_closet` shows every user's unlisted items not worn in `user_settings.reminder_after_days` (30 when the user has no settings row), with `suggested_price` = half the purchase price. The owner chooses to list from the warnings page, which creates a listing with `listings.source = 'closet'` (`'manual'` otherwise; a CHECK allows only those two).
- `posts` has no `user_id`; the author comes from `posts.outfit_id -> outfits.user_id`. An outfit is posted at most once.
- Triggers enforce: no self-follows, outfits can only be tagged with items the user owns, users can only list items they own. (Self-follow is a trigger, not a CHECK, because MySQL disallows CHECK on columns with `ON DELETE CASCADE`.)
- Money is `DECIMAL(10,2)`; the pool uses `decimalNumbers: true` so prices arrive as JS numbers.
- Commerce tables (`listings`, `transactions`) use RESTRICT on delete so sales history can't be erased.

## Scope

In scope: accounts, wardrobe (items with photos, tags, notes, purchase price), outfits (one photo + tagged items + date worn), a following feed (one-directional follows), likes and saves, listings and the marketplace, simulated purchases, notifications, the stats screen, Bottom of the Closet.

Still to build (as of 2026-12-01): the account page (`(tabs)/account.jsx`, only the logout button so far), including a selling-preferences setting for `reminder_after_days` (until then it's changed in Workbench). Deploying the API to Railway is also not done; everyone runs it locally. Working: login, home (today's outfit), the Wardrobe tab (`(tabs)/wardrobe.jsx`, grid from `GET /items`), item detail (`item/[id].jsx`, `GET /items/:id`), the item edit screen (`edit-item/[id].jsx`, `PATCH /items/:id`, `PUT /items/:id/tags` and `PUT /items/:id/images`), the add-item screen (`add-item.jsx`, opened from the Add item bar on the Wardrobe tab, `POST /items`); both use the shared photo picker `components/PhotoRow.jsx`, post editor, history, `outfit/[id]`, the Community tab (All/Friends posts, Transactions for listings and purchases), `stats.jsx` (cost per wear plus a 12-month picker for sold/bought) and `warnings.jsx` (Bottom of the Closet grid with "list it" at a suggested price). Stats and warnings open from the icons in `AppHeader`.

Out of scope, don't build unless asked: auto-listing (replaced by Bottom of the Closet reminders; nothing runs on a schedule), scrapbook/decorated outfits, offers, trades, donations, mutual follows or friend requests, real payments or storing card numbers, NFC (would need a development build).

## Team notes

- Railway allows 4 members and the team has 5, so one teammate uses their own database (their own Railway project or local MySQL 8.4); see `projectguides/SettingUpYourOwnTestDatabase.md`. Schema changes must reach their copy too.
- Avoid `git stash -a`: it stashes ignored files, including `.env` and `node_modules`. Use `git stash` or `git stash -u`.
