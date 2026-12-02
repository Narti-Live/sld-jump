# SLD Jump v2.0

An after-work escape through Nürnberg Messe and the SLD Lager. Jump over cones, chairs, pallets and flight-case towers, dodge the TVs the monsters throw, get out of the way of runaway flight cases, collect SLD coins and eat as much döner as you can.

**▶ Play:** https://narti-live.github.io/sld-jump/

## How it works
- Make an account with just a **name and password** (no email). Your scores are saved online, and the best SLD players appear in the **Top 10**.
- Choose who runs: **Brille**, **Berk**, **Justinas** or **David**. The others become the monsters.
- Choose where you run: Messe Nürnberg, SLD Lager, or random.
- You have 3 lives, and it keeps getting faster.
- Day turns to night while you run, and sometimes it snows.
- A **döner** gives you **Döner-Power** for 6 seconds and gives back a lost life. While it's on, you smash through everything.
- A monster holding up a döner is friendly: run into him to grab it. **Jump on the head** of the other monsters (+25).
- Collect SLD coins and build a combo multiplier, up to x5.

## What's new in v2.0
- **Top 10 for every map:** All maps, Messe and Lager tabs, plus the Duel ranking.
- **Profiles show the duel record against every player** (e.g. Berk 4 – 1), plus *Nemesis* (who beats you most) and *Favourite opponent*, and personal bests per map.
- **Daily missions:** 3 new ones each day (the same for everyone), with a day streak 🔥.
- **Record chase:** while running, the next player above you on the Top 10 is shown, with "Overtook X!" when you pass them, "NEUER REKORD!" when you beat your best, and "X points to beat Y" after each run.
- **Animations:** cards pop in, lists slide in, the score bounces, medals shine, numbers count up, and missions end in confetti.
- **Fixes:** the phone HUD no longer gets squeezed, profiles show the right face, the floating points no longer cover your face, and an old database is handled gracefully.

## Duels (online 1-vs-1)
- Tap **⚔ Duel** to see which colleagues are online right now, and challenge one.
- You both run **the same course** at the same time. Your rival runs next to you as a see-through ghost with their name above.
- Every 5 coins (or a monster stomp) charge an **ATTACK**: send your rival a flight case, flying TVs or a monster.
- Quick taunts: *Haha!*, *GG*, *Döner?!*, *Scheiße!*
- Everyone starts with 1000 points. Winning earns points and losing costs points (more for beating a stronger player).
- Medals by points: Bronze (start) → Silver 1050 → Gold 1150 → Platinum 1250 → Diamond 1350 → Champion 1500.
- Each player has a **profile** with wins, losses, K/D, win rate, hits, streaks, solo best, head-to-head and recent duels.
- The **SLD News** board opens with the game and shows recent duels, records, new medals, streaks and new players.

## Controls
- **Tap / Space / ↑**: jump. Tap again in the air for a flip (double jump).
- **Swipe down / ↓**: drop quickly.
- **P**: pause · **M**: music · **F**: fullscreen.
- In a duel: **A** = attack, **1–4** = taunts.

## Install it like an app
- **iPhone:** Safari → Share → **Add to Home Screen**.
- **Android:** Chrome → ⋮ → **Add to Home screen**, or install [`SLD-Jump.apk`](SLD-Jump.apk).

## Admin: accounts, Top 10 and backups
- All players, scores and duels live in a free Supabase database, **separate from this website**. Updating the game never touches it.
- Database updates are only ever **additive** (new columns/tables/functions). They never delete players or scores and are safe to run again.
- Full setup: [`supabase-setup.sql`](supabase-setup.sql). Update for duels: [`supabase-update-2.sql`](supabase-update-2.sql).
- **Keep-alive + backup:** the workflow in `.github/workflows/keepalive-backup.yml` runs every day. It wakes the database so Supabase never pauses it. If the `BACKUP_PASSWORD` secret is set, it also saves an encrypted copy of everything to the `backups` branch and keeps the last 90 days.
- **Reading a backup:** `openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -in sld-backup-DATE.json.enc -out backup.json`, using your backup password.
- **Resetting a password:** `update players set pass_hash = extensions.crypt('newpass', extensions.gen_salt('bf')) where lower(name) = lower('Berk');`
