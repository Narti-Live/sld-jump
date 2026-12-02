# SLD Jump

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

## Controls
- **Tap / Space / ↑**: jump. Tap again in the air for a flip (double jump).
- **Swipe down / ↓**: drop quickly.
- **P**: pause · **M**: music · **F**: fullscreen.

## Install it like an app
- **iPhone:** Safari → Share → **Add to Home Screen**.
- **Android:** Chrome → ⋮ → **Add to Home screen**, or install [`SLD-Jump.apk`](SLD-Jump.apk).

## Admin: accounts and Top 10
Accounts and scores live in a free Supabase database. To set it up, run [`supabase-setup.sql`](supabase-setup.sql) once in the Supabase SQL editor. The file also shows how to reset a password or delete a player.
