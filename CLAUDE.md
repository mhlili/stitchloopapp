# Stitch Loop

A school project for a database design class: a wardrobe app where users log their clothes, photograph outfits and tag the items they wore, track cost-per-wear, follow other users' outfit posts, and buy secondhand items from each other in a marketplace. The database design is the graded centerpiece, so favor clear, explainable SQL over clever abstractions.

## Repo layout

- `README.md` team setup guide (tunnel, `.env` files, end-to-end test, troubleshooting). Keep it in sync when setup steps change.
- `api/` Express 5 REST API (Node, ES modules). Runs on each teammate's laptop during development.
- `api/schema.sql` the full MySQL 8 schema: tables, triggers, views, the purchase procedure
- `api/src/routes/` one file per feature (`auth`, `items`, `outfits`, `feed`, `listings`, `users`), mounted in `api/src/index.js`
- `mobile/` Expo app (Expo Router, JavaScript `.jsx` files), run in Expo Go. `mobile/AGENTS.md` has Expo-specific rules.
- `mobile/src/app/` screens only (Expo Router treats every file here as a route); `mobile/src/components/` shared UI (`AppHeader`, `TagSheet`); `mobile/src/lib/` helpers (`api.js`, `upload.js`, `dates.js`)
- `projectsampledata/` `seed.sql` (fake data) and the class deliverable query files (`outfit_queries.sql`, `community_queries.sql`), which document expected results against the seed data
- `projectguides/` how-to guides for the team, such as `AddQueriesToAPI.md`

## Commands

- DB tunnel (needed for the API and Workbench): `railway connect MySQL --tunnel-only --port 33061` from the repo root, left running. The database has no public address.
- API: `cd api && npm install && npm run dev` (port 3000, `node --watch`)
- App: `cd mobile && npx expo start` (scan the QR code with Expo Go; add `-c` to clear the cache after editing `mobile/.env`)
- Schema: run `api/schema.sql` in MySQL Workbench through the tunnel (`127.0.0.1:33061`). It uses `DELIMITER`, so it can't be run through `mysql2`. It drops and recreates every table, wiping the whole team's data, so never re-run it without telling the team.
- Seed data: run `projectsampledata/seed.sql` after the schema. Safe to re-run; it only replaces the `@seed.test` users (password `pass123`).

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
- Express 5 forwards async errors to the handler in `api/src/index.js`, which maps `SQLSTATE 45000` (our triggers and procedure) to 400 with `err.sqlMessage`, `ER_DUP_ENTRY` to 409, and `ER_NO_REFERENCED_ROW_2` (foreign key points at a missing row) to 400 "Something this refers to does not exist". Anything else is logged and returned as 500.
- When adding a query, also add a runnable version with expected output to the matching file in `projectsampledata/` (see `projectguides/AddQueriesToAPI.md`).
- Enforce business rules in the database where reasonable (constraints, triggers), and keep route handlers thin.

## Data model decisions (keep these unless asked to change them)

- `items.user_id` is the CURRENT owner and changes when an item is bought. Because of that, `listings.user_id` (seller at listing time) and `transactions.seller_id` / `buyer_id` are intentionally stored, not redundant.
- An item is "for sale" when it has an active listing. There is no `items.status` column. A generated column `listings.active_item_id` with a unique index allows only one active listing per item.
- Purchases happen only through the stored procedure `CALL purchase_listing(listing_id, buyer_id)`: it locks the listing (`FOR UPDATE`), validates, logs the transaction, marks the listing sold, transfers ownership (sets `purchase_price` to the sale price and `acquired_at` to now), and notifies both users, all atomically. `transactions.listing_id` is UNIQUE.
- Cost-per-wear and "Bottom of the Closet" come from the views `item_wear_stats` and `bottom_of_closet`. Wear counts are derived from `outfit_items` joined to `outfits`, only counting the current owner's wears since `acquired_at`. Never store a wear count.
- `posts` has no `user_id`; the author comes from `posts.outfit_id -> outfits.user_id`. An outfit is posted at most once.
- Triggers enforce: no self-follows, outfits can only be tagged with items the user owns, users can only list items they own. (Self-follow is a trigger, not a CHECK, because MySQL disallows CHECK on columns with `ON DELETE CASCADE`.)
- Money is `DECIMAL(10,2)`; the pool uses `decimalNumbers: true` so prices arrive as JS numbers.
- Commerce tables (`listings`, `transactions`) use RESTRICT on delete so sales history can't be erased.

## Scope

In scope: accounts, wardrobe (items with photos, tags, notes, purchase price), outfits (one photo + tagged items + date worn), a following feed (one-directional follows), likes and saves, listings and the marketplace, simulated purchases, notifications, the stats screen, Bottom of the Closet.

Still placeholder screens (as of 2026-11-30): `(tabs)/account.jsx` (only the logout button), `(tabs)/wardrobe.jsx`, `stats.jsx`, `warnings.jsx`. Working: login, home (today's outfit), post editor, history, `outfit/[id]`, and the Community tab (All/Friends posts, Transactions for listings and purchases).

Out of scope, don't build unless asked: scrapbook/decorated outfits, offers, trades, donations, mutual follows or friend requests, real payments or storing card numbers, NFC (would need a development build).

## Open questions

- What price an item gets when auto-listed from Bottom of the Closet (`listings.price` is NOT NULL). Auto-listing itself would run as a scheduled job in Express, not a MySQL event.
