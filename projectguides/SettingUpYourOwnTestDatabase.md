# Setting Up Your Own Test Database

Nov 30, 2026 · @Margaret Lee

Our Railway project allows 4 members and our team has 5, so one person works against their own copy of the database instead of the team's shared one. Pick one of the two options below; both run the same `schema.sql` and `seed.sql`, so the app behaves the same either way.

## Which option to pick

Choose your own Railway project if you'd rather skip installing a database. Choose local MySQL if you want it free, fast, and working offline.

|  | Option A: your own Railway project | Option B: MySQL on your laptop |
| --- | --- | --- |
| What you install | Railway CLI, MySQL Workbench | MySQL 8.4, MySQL Workbench |
| Cost | Uses your Railway plan's usage credit | Free |
| Speed | Slower, every query goes through a tunnel | Fastest, nothing leaves your laptop |
| Works offline | No | Yes |
| Matches the team's MySQL version | Exactly (8.4) | Yes, if you install 8.4 |
| Data | Your own copy, separate from the team's | Your own copy, separate from the team's |

Either way, your test data stays separate from the team's. Users, outfits and purchases you create won't show up for anyone else, and theirs won't show up for you. When you want to see the shared data, see Keeping your copy in sync.

Before starting, finish the regular setup in the repo's `README.md` up to the database steps: clone the repo, run `npm install` in `api/` and `mobile/`, and install Expo Go on your phone. Ask a teammate privately for the team's `JWT_SECRET`.

## Option A: your own Railway project

You create the project on your own Railway account, so you're its owner and the team's member limit doesn't apply. Its usage counts against your account, not the team's.

1. Sign in at railway.com and create a **New Project**.
2. In the project, click **Create** (or **+**), choose **Database**, then **MySQL**. Wait until it shows as running.
3. Install the Railway CLI on your computer, not inside the repo: `npm install -g @railway/cli` (or `brew install railway` on a Mac).
4. From the repo's root folder, sign in and link the CLI to **your** project:

   ```bash
   railway login
   railway link
   ```

   When `railway link` asks, pick your new project, not the team's.
5. Open the tunnel and leave this terminal window running:

   ```bash
   railway connect MySQL --tunnel-only --port 33061
   ```

   It prints a host, port, user, password and database name. Keep the password and database name (usually `railway`) for the next steps.

Don't turn on Public Access for the database. The tunnel reaches it without a public address, and public access is billed.

Your connection details for the rest of this guide:

| Setting | Value |
| --- | --- |
| Host | `127.0.0.1` |
| Port | `33061` |
| User | `root` |
| Password | the one the tunnel printed |
| Database | the one the tunnel printed, usually `railway` |

The tunnel only works while that terminal is open. Close it or press Ctrl+C and your API loses its database.

## Option B: MySQL on your laptop

Install version 8.4 so your database matches the team's Railway database. A different version can behave differently with the schema's triggers and constraints.

### On a Mac

1. Install and start MySQL with Homebrew:

   ```bash
   brew install mysql@8.4
   brew services start mysql@8.4
   ```

   It now starts automatically whenever you log in. Stop it with `brew services stop mysql@8.4`.
2. Homebrew creates the `root` user with no password. Open MySQL Workbench and add a connection with Hostname `127.0.0.1`, Port `3306` and Username `root`, leaving the password empty.
3. Open the connection and set a password, replacing `yourpassword`:

   ```sql
   ALTER USER 'root'@'localhost' IDENTIFIED BY 'yourpassword';
   ```

   Then edit the Workbench connection and store the new password.

### On Windows

1. Download **MySQL Community Server 8.4 LTS** (the MSI installer) from dev.mysql.com.
2. Run it with the default options. Its configuration step asks you to choose a root password; write it down.
3. Keep the option to run MySQL as a Windows service, so it starts automatically.
4. In MySQL Workbench, add a connection with Hostname `127.0.0.1`, Port `3306`, Username `root` and your password.

### Create the database

Railway created a database for the team automatically, but locally you make your own. In Workbench, run:

```sql
CREATE DATABASE stitchloop;
```

Your connection details for the rest of this guide:

| Setting | Value |
| --- | --- |
| Host | `127.0.0.1` |
| Port | `3306` |
| User | `root` |
| Password | the one you set |
| Database | `stitchloop` |

## Load the schema and test data (both options)

From here on, both options work the same way, using the connection details from your option's table.

1. In Workbench, connect to your database. For Option A, use the tunnel's details with the tunnel open; Workbench may warn that MySQL 8.4 is newer than it was tested with, and **Continue Anyway** is fine.
2. Select your database: in the Schemas panel on the left, double-click `railway` (Option A) or `stitchloop` (Option B) so it shows in bold. If it's missing, right-click the panel and choose **Refresh All**.
3. Open `api/schema.sql` with **File → Open SQL Script** and run it with the plain lightning bolt, the one that runs the whole script.
4. Open `projectsampledata/seed.sql` and run it the same way. It creates 6 test users, 32 items, 29 outfits, posts, follows, listings and a few purchases, including items each user hasn't worn in a while, so every seed user has something at the bottom of their closet.
5. Open `projectsampledata/maggie_setup.sql` and run it the same way. It creates the test user `maggie@test.com` (password `pass123`) with a copy of Ava's closet, her own items and outfits, follows, and two purchases. Its last two statements stop with "Listing not found" if you run it a second time; that's expected.
6. Check that everything loaded:

   ```sql
   SHOW FULL TABLES;
   SHOW TRIGGERS;
   SHOW PROCEDURE STATUS WHERE Db = DATABASE();
   ```

   You should see 15 base tables and 2 views, 3 triggers, and the `purchase_listing` procedure.

### Point the API at your database

Create `api/.env` from the example with `cp api/.env.example api/.env`, then set it for your option.

Option A (your Railway project, through the tunnel):

```
DATABASE_URL=mysql://root:TUNNEL_PASSWORD@127.0.0.1:33061/railway
JWT_SECRET=the-team-secret
PORT=3000
```

Option B (MySQL on your laptop):

```
DATABASE_URL=mysql://root:YOUR_PASSWORD@127.0.0.1:3306/stitchloop
JWT_SECRET=the-team-secret
PORT=3000
```

Use the team's `JWT_SECRET`, so login tokens work the same on your setup as everyone else's. Never commit `api/.env`.

Start the API with `cd api && npm run dev`, then check it from a second terminal:

```bash
curl http://localhost:3000/health
curl -X POST http://localhost:3000/auth/login -H "Content-Type: application/json" \
  -d '{"email":"ava@seed.test","password":"pass123"}'
```

The first returns `{"ok":true}`. The second returns a token, which proves the API can read your database. Every seed user's password is `pass123`, and so is Maggie's.

## Connect the app and test the full chain

The app never talks to the database, only to the API, so it works the same with either option:

```
Phone (Expo Go)  →  your API on your laptop  →  your database
```

1. Find your laptop's IP address. On a Mac, run `ipconfig getifaddr en0`; on Windows, run `ipconfig` and look for **IPv4 Address**.
2. Set `mobile/.env` to your API, using that IP. Never use `localhost`, which on the phone means the phone itself:

   ```
   EXPO_PUBLIC_API_URL=http://192.168.1.23:3000
   ```

   Keep the team's Cloudinary values in the same file so photo uploads work.
3. On your phone, open `http://YOUR-IP:3000/health` in the browser. If it shows `{"ok":true}`, the phone can reach your API. If it never loads, see Troubleshooting.
4. Start the app with `cd mobile && npx expo start` and scan the QR code. Your phone and laptop must be on the same Wi-Fi.
5. Log in as `maggie@test.com` with password `pass123`. Test as Maggie rather than a seed user: re-running `seed.sql` deletes and recreates every `@seed.test` user, including anything you added to them.

Then check that each part reads and writes your database:

- [ ] **Market:** the Community tab's **Transactions** section shows listings from the seed users.
- [ ] **Purchase:** buying an item removes it from the market. In Workbench, `SELECT * FROM transactions ORDER BY transaction_id DESC LIMIT 1;` shows the new row.
- [ ] **Outfit:** on the home screen, browse images adds today's outfit photo.
- [ ] **Tagging:** the edit button opens the post editor, and tagging items and pressing the checkmark saves them.
- [ ] **History:** the history page lists Maggie's past outfits, and see tags shows each outfit's items.
- [ ] **Stats:** the bar chart icon in the header shows a cost per wear, and items sold and bought this month (one of each for Maggie, in the month you ran `maggie_setup.sql`). Changing the month changes only sold and bought.
- [ ] **Bottom of the Closet:** the alert icon lists items not worn in 30 days or more. Listing one with **list it** removes it from the page.

Your app has to use your own API, the one running on your laptop. A teammate's API is connected to the team's database, so it would never see your data.

## Keeping your copy in sync

`api/schema.sql` in the repo is the source of truth, and every schema change goes into it. When a teammate announces a schema change, apply it to your database too, or routes that rely on it will fail on your setup.

- **For a small change** (a new column, view or table), run just the statement they shared in Workbench, with your database selected.
- **For anything bigger, or if you're unsure**, pull the latest code with `git pull`, then rerun `schema.sql`, `seed.sql` and `maggie_setup.sql`, in that order.

Rerunning them is always safe for you. The database is yours alone, so it only wipes your own test data. On the team's shared database, rerunning `schema.sql` would wipe everyone's data, which is why only the owner of the team project does that, after telling the group.

`seed.sql` can also be rerun on its own whenever your test data gets messy. It deletes and recreates only the `@seed.test` users and everything that belongs to them. Maggie isn't deleted, but her follows and purchases go with the seed users, so rerun Parts 5 and 6 of `maggie_setup.sql` afterwards.

### If your copy was set up before the Bottom of the Closet reminders

Databases created before this change still have the old auto-listing columns (`auto_list_enabled`, `auto_list_after_days`), and the warnings page fails on them with `Unknown column 'reminder_after_days'`. Either rebuild your copy as above, or keep your data and run these once, in order:

1. `projectsampledata/migrate_closet_reminders.sql`: converts the schema. Only run it on an old database; on one built from the current `schema.sql` it fails, because the columns it renames don't exist.
2. `projectsampledata/add_closet_items.sql`: adds the long-unworn items to the existing seed users without deleting anything. Safe to rerun.
3. `projectsampledata/maggie_setup.sql`, if you don't have Maggie yet.

### Seeing the team's shared data

The team's API isn't deployed yet; everyone runs it on their own laptop. Without a seat on the team's Railway project you can't open the tunnel to the shared database yourself, so the way to see the shared data is through a teammate's API:

1. Ask a teammate who's on the Railway project to start their tunnel and API (Terminals 1 and 2 in the README), and to send you their laptop's IP (`ipconfig getifaddr en0` on a Mac).
2. Be on the same Wi-Fi as them, then point your app at their API in `mobile/.env`:

   ```
   EXPO_PUBLIC_API_URL=http://THEIR-LAPTOP-IP:3000
   ```

3. Restart Expo with `npx expo start -c`, and check `http://THEIR-LAPTOP-IP:3000/health` opens on your phone first.

It only works while their tunnel and API are running. Anything you do in the app this way, like posting or buying, changes the shared database, so log in as your own test user, not a seed user. Switch `EXPO_PUBLIC_API_URL` back to your laptop's IP to work on your own data again.

Once the API is deployed to Railway, you'll be able to use its public URL here instead, with no teammate or shared Wi-Fi needed.

## Troubleshooting

When the API says "Server error", the real error is printed in the terminal running `npm run dev`. Match it below.

| What you see | Option | Fix |
| --- | --- | --- |
| `ECONNREFUSED 127.0.0.1:33061` | A | The tunnel is closed. Run `railway connect MySQL --tunnel-only --port 33061` again and leave it open. |
| The tunnel opens the team's database | A | `railway link` picked the wrong project. Run it again from the repo root and choose yours. |
| `ECONNREFUSED 127.0.0.1:3306` or Workbench can't connect | B | MySQL isn't running. Mac: `brew services start mysql@8.4`. Windows: start the MySQL service in the Services app. |
| `Access denied for user 'root'` | Both | The password in `api/.env` or Workbench doesn't match. For Option A, copy it again from the tunnel output. |
| `Unknown database 'stitchloop'` | B | Run `CREATE DATABASE stitchloop;`, or fix the name at the end of `DATABASE_URL`. |
| `No database selected` in Workbench | Both | Double-click your database in the Schemas panel, then run the script again. |
| `Table '...' doesn't exist` | Both | `schema.sql` went into a different database than the one in `DATABASE_URL`. Select the right one and rerun it. |
| Logging in as `ava@seed.test` fails | Both | `seed.sql` hasn't been run on this database. Run it. |
| Logging in as `maggie@test.com` fails | Both | `maggie_setup.sql` hasn't been run on this database. Run it after `seed.sql`. |
| `Unknown column 'reminder_after_days'` or `'suggested_price'` | Both | Your copy predates the reminders change. See If your copy was set up before the Bottom of the Closet reminders. |
| A route works for teammates but fails for you | Both | Your schema is out of date. See Keeping your copy in sync. |
| The phone can't open `/health` | Both | Check the phone and laptop share a Wi-Fi network and your IP hasn't changed. Allow Node.js through the firewall (Mac: System Settings → Network → Firewall; Windows: allow it on private networks). |
| Homebrew says `mysql@8.4 is keg-only` | B | Not an error. It only means the `mysql` command isn't on your PATH, and this guide uses Workbench instead. |
