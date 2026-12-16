# SLD Jump v3.7

An after-work escape through Nürnberg Messe and the SLD Lager. Jump over cones, chairs, pallets and flight-case towers, dodge the TVs the monsters throw, get out of the way of runaway flight cases, collect SLD coins and eat as much döner as you can.

**▶ Play:** https://narti-live.github.io/sld-jump/

## How it works
- Make an account with just a **name and password** (no email). Your scores are saved online, and the best SLD players appear in the **Top 10**.
- Choose who runs: **Faruk**, **Berk**, **Justinas** or **David**. The others become the monsters.
- Choose where you run: Messe Nürnberg, SLD Lager, or random.
- You have 3 lives, and it keeps getting faster.
- The sky follows the **real Nürnberg clock and weather**: daylight, sunset and night, plus rain, drizzle, fog, snow and thunderstorms.
- A **döner** gives you **Döner-Power** for 6 seconds and gives back a lost life. While it's on, you smash through everything.
- A monster holding up a döner is friendly: run into him to grab it. **Jump on the head** of the other monsters (+25).
- Collect SLD coins and build a combo multiplier, up to x5.

## What's new in v3.30
- **Friendlier register invitation:** the guest pop-up is now a "backstage pass" instead of a warning: the player's own face on an ALL ACCESS pass with "YOUR NAME", what they unlock (leaderboard, duels, daily rewards, scores saved on every device), the current #1 to beat, warm stage lights, and "Free · no e-mail · no ads". Still in English and German; buttons "Get my pass", "I have one", "Maybe later".

## What's new in v3.29
- **Register pop-up for guests:** when someone opens the game without being logged in, a big pop-up with blinking lights and a siren tells them (in English and German at the same time) that their scores won't be saved unless they register. Buttons: Register / Log in / play without saving. Logged-in players never see it.

## What's new in v3.28
- **Full leaderboard:** every list (All maps, Messe, Lager, Duel, Hochstapler, 3D-Sprint) now shows all players, not just 10. The list scrolls; your own row is highlighted. Needs `supabase-update-7.sql` to be run once (until then lists stop at 50).
- **Podium:** places 1–3 are big gold, silver and bronze cards with 🥇🥈🥉 and a shine sweep.
- **Playful menu:** the logo slaps on like gaffer tape and its letters hop (tap it for confetti), buttons bounce in one after another with a shine and the odd wiggle, faces bob and boing when picked, coins, döners and sparkles float up in the background. All of it switches off with the phone's "reduce motion" setting.

## What's new in v3.27 (3D-Sprint only)
- **More to dodge, tense from the start:** denser obstacle patterns right away (fewer empty stretches, extra jump/slide obstacles after most groups). Always still passable: a bot ran 10 × 4 minutes without one unfair spot.
- **Monsters in the lanes:** green monsters with co-worker faces stand in your way; some waddle back and forth between two lanes. Change lane to avoid them, or smash them with Döner-Power (+25).
- **Joystick (phones/tablets):** bottom right, as an extra option. Push ← → to change lane, ↑ jump, ↓ slide, tap it to jump; let it come back to the middle before the next move. Swiping and tapping on the screen still work as before. Only in 3D-Sprint.

## What's new in v3.26
- **3D-Sprint has its own Top 10** (new tab "🏃 3D-Sprint" next to Hochstapler; the game-over card opens it directly). It is separate because 3D-Sprint scores are lower by design. Needs `supabase-update-6.sql` to be run once; until then the game says the Top 10 is being set up and keeps your best on the device.
- The server checks every 3D-Sprint score against the run time (distance, coins, bonus), like the other Top 10 lists.

## What's new in v3.25
- **New mode: 🏃 3D-Sprint.** Run straight ahead, seen from behind (like Subway Surfers / Temple Run), with 3 lanes. Swipe ← → to change lanes, ↑ to jump, ↓ to slide (tap also jumps). On a PC: arrow keys / WASD, Space to jump, P to pause.
- **Every location, new order every run:** Lager-Hof (warehouse, containers, trucks, railway bridge with a passing train), Lagerhalle (racks, crane loads), Keller (dark, flickering tubes, spiders, silhouettes that vanish when you get close), Messe outside (flags, glass halls), Messehalle 1–12 (booths, LED walls, moving heads; full / storage / build-up / TV halls) and the Pausenraum (counters, tables, real-time clock). You enter through gates, roll-up doors and exits; at lunch (12–13) the run starts in the Pausenraum.
- **Same rules everywhere:** low things (cases, pallets, barriers) → jump; banners / spider webs / crane loads → slide; walls (trucks, containers, case stacks, fridges) → change lane, or take a ramp and run on the roof. Forklifts, carts and runaway cases come towards you.
- **A bit harder than Endlos:** 2 lives, faster speed-up, and scraping something sideways lets the monster chase you for a few seconds (scrape again and it catches you). Score = 0.5 per metre + 5 per coin, so scores are usually lower than in the other modes.
- **Power-ups:** Döner-Power (smash through everything), Drohnen-Taxi (fly over it all and collect the coins in the air), Hähnchen-Zeitlupe (slow motion). Same shrinking timer bars as in the other modes.
- Real Nürnberg time and weather apply here too (night with lit windows and street lamps, snow, rain, sky moods). 

## What's new in v3.24
- **Objects stand out more:** a light depth haze over the background, and all obstacles/monsters/items are drawn a touch brighter and more saturated.
- **Livelier sky (on top of the real Nürnberg weather):** every run can roll a sky mood: rainbow, sun rays, searchlights sweeping the sky with an "SLD", döner or helmet signal projected on the clouds (Batman style), distant thunder and lightning on rainy/grey days, morning mist, and in winter (Dec–Feb) extra snow flurries.
- **Speed blur:** from 4000 points the background gets a slight motion blur (stronger up to 8000), the foreground stays sharp.

## What's new in v3.23
- **Hochstapler fix:** after the Döner rocket or drone taxi ran out, the player fell through every platform and died. Cause: the timer ended slightly below zero and the game still thought you were flying. Fixed, and a glowing landing platform now appears right under you when the power ends (like Doodle Jump).

## What's new in v3.22
- **Shrinking timer bars for every power:** Döner power, Dürüm power (now shows its full 13 s), chicken slow-mo, and in Hochstapler the Döner rocket and drone taxi all get the same bar with icon, name and seconds left. Several at once stack under each other, and they blink in the last 1.5 s.

## What's new in v3.21
- **Lager kitchen at lunch (12:00–13:00, Mon–Fri):** the Lager map turns into our Pausenraum: speckled ceiling tiles, wooden cabinets with glass doors, black fridge, half wall with the round table top, wooden-frame windows onto the car park, white tables with the wooden hole chairs, clock showing the real time, TV, whiteboards, coat stand, "PAUSENRAUM FREI" door, first aid box, grey/blue tiles. Obstacles keep their size (fire extinguisher, drink crates, chairs). Duels at lunch are also fought in the kitchen.
- **Dürüm power:** every player gets one Dürüm per week, plus one extra on a day after finishing all daily missions 2 days in a row. 13 s of power, short invincibility, +150.
- **Chicken (rare):** roast chicken slows everything down for about 5 s (more common in the kitchen).
- **Train:** now runs on a railway embankment right behind the Lager buildings instead of floating in the sky.
- **Genie lift** a little lower (still a double jump, just easier). **More room between obstacles** so every combination is clearable.
- **Duel lobby:** buttons now say "⚔ Kampf" (Mortal-Kombat-style fight) and "🤝 Laufen" (run together) so they can't be mixed up.

## What's new in v3.20
- **Messe map: sometimes inside one of the 12 halls.** Like the Lager, the run sometimes goes through a hall gate ("HALLE 5", banner e.g. "HALLE 7 · Aufbau läuft"). Every visit rolls a random hall (1–12) and what's happening in it:
  - **Messetag:** full of visitors, truss booths with banners, gallery with stands
  - **nur Lager:** empty hall used as storage (flight-case blocks, Samsung pallets, mesh cages, a forklift)
  - **Aufbau:** technicians in work gear building a stage (truss with moving heads, boom lift and scissor lift with people on them, flight cases, chains from the roof)
  - **TV-Halle:** TVs on white stands and LED walls with changing pictures
  - Hall architecture from the photos: hall 3 = new hall 3C (dark wave roof, big glass front), hall 7 = dark roof with the orange "7" pillars, others with the green space-frame roof or steel beams. Hall number on the pillars and the gate.
- **Same difficulty inside and outside the Messe:** the halls are huge, so no ceiling rule; double jumps and all obstacles work exactly as outside. Only looks change (cone → barrier post with belt, box → Eurobox). No rain inside.

## What's new in v3.19
- **Separate Top 10 for Hochstapler:** new "⬆ Hochstapler" tab in the Top 10 (best score + height). Climbs are checked on the server like runs (start id, time and height limits) and never mix into the runner Top 10. **Needs `supabase-update-5.sql` to be run once in Supabase** (SQL Editor). Until then the game shows "being set up" and keeps your best on the device.

## What's new in v3.18
- **Menu buttons:** LET'S GO, DUEL and HOCHSTAPLER are now the same size. LET'S GO is the main button (SLD yellow, gently pulsing), Duel stays orange, Hochstapler is purple.

## What's new in v3.17
- **Hochstapler takes longer per stage:** about 3–4× more height per stage (Keller 0–500 m, Lager to 1400 m, Hof to 2500 m, Messe to 3800 m, sky to 5400 m, then space). The difficulty ramps up more slowly to match.

## What's new in v3.16
- **New mode: ⬆ Hochstapler (High Stacker).** A separate climbing game (button in the menu), inspired by Doodle Jump. The lift in the Keller is broken, so you bounce your way up: Keller (dark, spiders, silhouettes) → Lager hall → yard with the office tower → Messe with truss and lights → above Nuremberg → space. You jump automatically when you land. Steer by tilting the phone or tapping left/right (keyboard: ← → / A D). The screen wraps around at the sides.
  - Platforms: flight cases, wooden planks in the Keller, truss in the Messe, clouds in the sky. Moving pallets on a Hubwagen. Samsung boxes break when you land on them. Subwoofers on top are springs.
  - Pick-ups: SLD coins, the Döner rocket, and a drone taxi that lifts you. Monsters and spiders: jump on them from above or avoid them.
  - Score = height + coins + monsters. A yellow "REKORD" line marks your best height. High Stacker records are saved on your device only, so the runner Top 10 stays fair.
- **Both maps are equally hard now:** the Lager uses the same obstacle size classes as the Messe (only the look differs) and the same spacing, also inside the hall.
- **Keller:** a Lager run now sometimes (about 30%) **starts in the basement** and you find the stairs out. The golden-key monster is gone.
- **Lager is the default map** if you haven't picked one.

## What's new in v3.15
- **Coin arcs need a jump now:** the arched coin rows used to hang low enough to collect by just running (head height). They now start above head height and arc up to roughly a normal jump's height, on both maps. Flat coin rows on the ground stay as they were.

## What's new in v3.14
- **Keller (Lager map):** sometimes a friendly monster holds a **golden key**. Grab it, and a bit later the old freight lift shows up. The player walks in, the doors close, a short ride down (EG ▸ K), and you come out in the **basement**: dark, rough concrete, wooden mezzanine with boxes, blue cases, Samsung towers, "MAC VIPER" cases, "Bitte immer das Licht im Keller ausmachen", flickering tube lights, cobwebs, dangling spiders and black silhouettes that stand in the back… and sometimes are gone. You see with your head lamp. Falling things are spiders down here. Like the hall: low ceiling, no double jump, everything clearable with one jump or a slide. After a while the stairs lead up to the light and you step out of the door under the outdoor staircase in the yard (+250 "Kellerkind"). Only the Keller is scary; the rest stays as it was.
- **Surprise flight case:** rolling cases on wheels need one jump, but the ones that rattle can open and a monster jumps out ("BUH!"), so you need a double jump. Never in the hall or Keller.
- **Rename:** Brille is now **Faruk**.
- **Play together:** in the duel lobby there is now a 🤝 button next to ⚔. It invites a colleague to a normal run together: same map, same mode, same level. You see your partner running as a see-through runner with their name. If one is out, the other keeps going. At the end both see the team score.
- Duel/co-op protocol version bumped (old tabs see "alte Version" and need a reload, which happens automatically in the menu).

## What's new in v3.13
- **Duel invite alarm:** when someone challenges you, a loud two-tone "Tatütata" siren rings (even if game sounds are off) until you accept, decline, or the 20 s run out. Phones vibrate (Android), the tab title flashes "⚔ Duell! Name", and the invite card pulses red.
- If the tab is in the background and notifications are allowed (asked once when opening the duel lobby), a system notification pops up too.

## What's new in v3.12
- **The hall is a surprise now:** only some stretches of the Lager map go inside (roughly 1 in 4, new dice every run).
- **Gate animation:** from outside the roller gate stands open and glows; once you run through, "AB INS LAGER!" pops up and the shutter rattles down behind you. On the way out the exit gate rolls up as you get close ("FRISCHE LUFT!"). A green/red lamp shows the gate state.
- **Ceiling rules:** no double jump inside ("Decke!"), and you bonk if you hit the ceiling. Everything spawned inside can be cleared with a single jump or slide: no trucks or genies, hopping monsters waddle instead, and double obstacles get more room. Single jumps are exactly as high as outside.

## What's new in v3.11
- **Inside the Lager:** on the Lager map the run now goes through the hall every now and then (about 30% of the distance). You run in through an open roller door and out again. Inside: concrete ceiling with tube lights and pipes, orange/blue racks full of flight cases, Euroboxes and speakers, the "VIDEO · LICHT · KABEL" signs, frosted windows with the rust-red columns, the desk corner with whiteboard and cable reels, and tape lines on the floor.
- Same difficulty: obstacles keep their exact size and hitbox, only the look changes inside (cone → fire extinguisher, box → Eurobox, pallet → platform cart). Indoor death lines to match. No rain or snow inside, and the lights stay on at night.

### Ideas for later
- Office building interior (lobby with the stairs, floor sign EG–4: Empfang/Werkstatt, Einkauf/Buchhaltung, Geschäftsführung, Projektmanagement, Programmierung) as a possible future map or section.

## What's new in v3.10
- **Lager map, rebuilt from the new yard photos.** Scenery now cycles through 5 zones: warehouse → office tower (black 5-floor building at Schnieglinger Str. 166 with white windows, entrance ramp, mailboxes, bins, black SUV) → back yard (stairs, beer bench, pallets) → container yard (containers 1/2/3 with cable drums, skip, parked SLD truck, GB garages, smokers' table) → blue hall with the vans.
- A red/white regional train passes on the railway behind the yard now and then.
- Winter trees, a church spire behind the fence, lit office windows at night.

## What's new in v3.9
- **Safe auto-update:** when a new version is out, players see a small "Update ready · installs after this round" note. The reload only happens on the menu, or right before the next run when tapping Start/Again, never during a run, duel, pause or the score screen. After reloading, a "✓ Updated to vX" note confirms it.

## What's new in v3.8
- **Portrait zoom-out:** holding the phone upright now shows about 20% more of the level, so obstacles are visible earlier. Landscape is unchanged.
- **Duel joystick (touch):** a floating stick appears wherever your left thumb lands. Left/right walks, up jumps, up again in the air double-jumps, and down blocks. The ◀▲▶ buttons stay on PC.
- **Better attack pad:** PUNCH is the biggest button under your thumb, with KICK next to it and 🛡 block beside that; TV and CASE sit above as specials. You can roll your thumb from PUNCH to KICK in one motion, as on arcade pads.
- **Haptics:** short vibrations on hits and blocks on Android (iPhone browsers don't allow vibration).
- Slightly wider duel camera in portrait.

## What's new in v3.7
- **Auto-update:** the game checks `version.json` on start, every 5 minutes and when you come back to the tab. A newer version reloads itself, but only in the menu, never during a run or a duel. The Android APK shows a "new version" note instead.
- **Duels only between the same version:** players on an old version show as "alte Version" in the duel list and can't be challenged. If an old version invites you, it's declined with a message to reload. No more half-working duels.
- **For releases:** bump `APP_V` in index.html and `version.json` together.

## What's new in v3.6
- **The real SLD truck:** drawn from the photo. A white cab-over truck with a roof spoiler, the "sld / mediatec" logo with the blue and red ellipses, "CREATING NEXT MEDIA SYSTEMS", www.sld-mediatec.de, all eight services with red icons, the job sticker with QR code, a silver side skirt and dual rear wheels.
- **The Lager map changes as you run** (about every 15 seconds), looping through:
  1. the warehouse as before,
  2. **the SLD yard:** the navy/white office buildings with the big grid windows, the outdoor stairs, a beer table and umbrella, Merkel skips, pallet stacks, roller doors and the "sld mediatec" sign, with the phone mast behind,
  3. **the blue hall:** a corrugated steel hall with open double doors, parked SLD vans (Sprinter, Crafter, Vito), containers, cable drums, bare trees and the church dome.
  At night the windows, doors and floodlights light up.

## What's new in v3.5
- **The duel is a show now:**
  - **Speech bubbles:** taunts before each round ("Feierabend für dich!"), "Aua! / Nicht ins Gesicht! / Meine Frisur!" when hit, bragging on 3-hit combos, "Nix da!" after blocks, "Ich brauch nen Döner…" at low health, "Mmh, Döner!" when eating, and winner/loser lines after each round ("Döner geht auf dich!" / "Revanche!").
  - **Crowd:** a crowd behind a barrier cheers, jumps and raises arms on hits, holds up phone lights at night, and goes wild on a K.O. ("ooh" on big hits, cheering on K.O.). In portrait a front crowd fills the bottom of the screen.
  - **Victory dances, one per runner:** Faruk flexes, Berk spins, Justinas does jumping jacks, David dabs. The loser sulks.
  - **Bored?** Stand still for 4 seconds and your fighter checks their watch or yawns: "Ist schon Feierabend?"
  - **Drama:** faces squash on hits, the screen darkens for the FLIGHTCASE super, and the edges pulse red when you're low on health.

## What's new in v3.4
- **Install as an app (no APK needed):** a menu button detects your device and browser. On Android (Chrome, Edge, Samsung) and Windows/Mac (Edge, Chrome) it opens the browser's own one-tap install, so you get an icon on the home screen or desktop and it starts fullscreen. On iPhone/iPad it shows the exact Safari steps ("Share → Add to Home Screen"). Other browsers get matching steps. Hidden when already installed or inside the Android app.
- **Works offline once installed:** a small service worker keeps a copy for offline solo play. It always loads the newest version when online, so updates arrive immediately.
- **Fullscreen everywhere:** a button in the menu, in the game and in the duel. On iPhone (where Safari can't do fullscreen) it explains the home-screen way.
- **Duel moves:** a real double jump; you can block while walking (slower guard walk); punches and kicks keep part of your momentum instead of stopping you dead.
- **Performance:** Christmas lights at night use one cached glow instead of ~50 gradients per frame.
- **Checked:** a bot played solo, the duel and all menus on PC and an emulated iPhone with no errors.

## What's new in v3.3
- **iPhone fixes:** the game always fills the real screen, including after turning the phone sideways and back. No more black strip at the bottom, missing fight buttons or stuck zoom.
- **Duel: you're always on the left**, your opponent always on the right, with your health bar on the left. ◀ ▶ are flipped to match, so ▶ always walks towards your opponent.

## What's new in v3.2
- **Forgot password? Only with the admin, in person.** On the login screen, "Forgot password?" lets a player enter their name and a new password. They get a 4-digit code, and the new password stays inactive. They show the code to Justinas in person, and only after he approves does the new password work (and the account is logged out on all devices). Nobody can reset someone else's account on their own.
- **Admin screen (hidden):** tap the version label in the menu 5 times, or open the site with `#admin` at the end of the address. Enter the admin passphrase to see open requests (name, code, how long ago) with ✓ approve and ✕ reject. 5 wrong passphrases lock it for 15 minutes. Requests expire after 24 hours.

## What's new in v3.1
- **Opening intro:** when you start from the menu (or the map changes), the screen is a closed flight case stenciled SLD | JUMP, with the map name on gaffer tape across the seam. The latches click, the doors swing open and tear the tape in half, the hall lights flicker on, then the 3-2-1 countdown starts. Quick retries on the same map skip it.

## What's new in v3.0
- **New look, made for the crew:** menus are dark flight-case panels with metal corners. The logo is a white gaffer-tape label. You pick your runner from backstage passes (the chosen one gets ALL ACCESS) and the location from road-case labels. Buttons are chunky hardware buttons, toggles look like mixing-desk buttons with LEDs, and mission bars have hazard stripes.
- **Fonts built in:** Bebas Neue (stage signage, scores), Barlow (text), Lilita One (cartoon shouts in the game). They are embedded, so the game looks the same everywhere, even offline in the app.
- **Physics engine:** the simulation runs in small steps of at most 1/120 s, so jumps are the same height on 60 Hz and 120 Hz phones. That's fairer for the Top 10, and at top speed you can no longer slip through thin obstacles on a slow phone.
- **Game feel:** a short hit-stop on stomps and hits, hold jump on a stomp to bounce higher, hard landings squash and kick up dust, footsteps with little dust puffs, a ring on double jumps, speed lines at high speed, ghost trails on the Hubwagen, coins fly into your score, TVs throw a shadow before they land, and the camera follows you up on high jumps.
- **Audio engine:** compressor and hall reverb (it sounds like a Messe hall), stereo panning by position, coin sounds that climb in pitch with your combo, footsteps, wood/metal/case landing sounds, monster grunts, laughs and "Hey!" shouts, clattering wreckage, a Hubwagen rattle, warning beeps when Döner-Power runs out, and rain/wind ambience to match the real weather.
- **Music:** composed songs with verses, choruses and a breakdown: synth-pop at the Messe, funk in the Lager, a chill lo-fi menu loop and a hard fight track. Instruments come in the longer you survive (drums → bass → pads → melody → arpeggios) and the tempo follows your speed. Döner-Power lifts the melody an octave.

## What's new in v2.10
- **Harder daily missions** (they add up over the whole day): e.g. eat 20–30 döner, 20–30 flips, 2,000–6,000 points in one run, 3–8 km, 15–40 stomps.
- **More variety:** 19 mission types, 3 picked each day: coins, döner, stomps, distance, flips, runs, score, score at the Lager or the Messe, slide under trusses, land on platforms, helmet blocks, Döner-Power smashes, tricks, Genie stomps, truck runs, seconds without a hit, minutes played and duel wins.

## What's new in v2.9
- **New event-tech obstacles:** subwoofer (you can land on it), monitor wedge, lighting stand with colored PARs, and a moving head with a sweeping beam. The light beams glow more at night.
- **Safety first:** at the Messe, monsters sometimes shout "Warnweste an!" / "Wo ist deine Weste?!". If you're wearing the (now neon green) hi-vis vest outfit, they compliment you instead.
- **Lighter smoke:** fog machine and slide smoke are much more transparent.
- **Daily outfit needs 5,000 points across the day's runs** (progress shown in the missions box).

## What's new in v2.8
- **Tricks are a small bonus, not a shortcut:** each trick pays less every time you repeat it in a run (100% → 50% → 25% → 10%), and all trick points together are capped at about 10% of your run score. Skill and distance decide the Top 10.
- **Daily outfit:** every day there is a different accessory: headset, backstage pass, Franconian hat, party hat, crown, bow tie, hi-vis vest, scarf, Schnauzer, SLD cap, walkie-talkie, plus beanie in winter, reindeer antlers in December and a flower chain in summer. Collect 5,000 points across the day's runs to wear it. It's only for that day; tomorrow there's a new one. Your duel opponent sees it too.
- **The workday in German time:** morning coffee from 8:00 (the runner holds a cup in the menu), "lunch in 21 min" from 11:30, lunch break 12:00–12:45, food coma after lunch, a Feierabend countdown from 15:30, "FEIERABEND!" with confetti from 16:30, and "ÜBERSTUNDEN?!" late in the evening.
- **Duel fight, more alive:** angry eyebrows when attacking, worried when hit or low on health, X eyes on K.O., cool sunglasses when your super is ready, comic "POW! / KLATSCH! / WUMMS!" on hits, dust and squash when landing, dust when walking, dizzy stars and a victory note above heads, and the camera zooms in on a K.O.
- **Smoother:** the number of particles is capped, so busy moments don't slow older phones down.

## What's new in v2.7
- **Platforms:** pallets, boxes, case towers, fog machines and pushed flight cases can be landed on and run across. Running into them from the side still hurts. Land on three in a row without touching the floor for a hidden trick.
- **Slide is a tap now:** one tap = one slide, long enough to get under one truss or banner. Holding makes it only a little longer, then you stand up. Sliding doesn't help against things on the floor.
- **Stamina:** jumping or sliding when nothing is coming makes you tired: you get lower jumps and shorter slides, and you pant and sweat. Run normally for a few seconds to recover. A döner restores you right away. The helmet is heavy too: jumps are a bit lower while you wear it.
- **Better physics:** coyote time (you can still jump just after running off an edge), a little hang time at the top of a jump, squash and stretch, a stumble when you get hit, and smashed things fly off and bounce instead of vanishing.
- **Emotions:** sweat, stars, hearts, "!", "?" and anger marks above heads. Expressions on the faces: worried brows when hit, cool sunglasses during Döner-Power, blush when eating, X eyes when you crash. Monsters look angry, laugh "HAHA!" when they get you, pant after throwing, and get dizzy when stomped.
- **Monsters move:** some **waddle** towards you, some **hop** (stomp them, or slide under them while they're in the air), and some **charge** after a short warning (jump or stomp; sliding won't save you).
- **Hubwagen-Express:** during Döner-Power you ride a pallet jack (looks only; Döner-Power itself is unchanged).
- **Gold chain:** finish all of today's missions and you wear a gold SLD chain until tomorrow (looks only).
- **Winter season tricks ❄:** 10 tricks rated ★ easy to ★★★★ legendary: 3 easy, 3 medium, 2 hard (Parkour, Under-slide) and 2 legendary ones you can only get on rare days: Snow angel (real snow in Nürnberg) and Nikolaus stomp (Nikolaus/Christmas).

## What's new in v2.6
- **Real Nürnberg weather and time:** live data from Open-Meteo (Nürnberg, refreshed every 20 min) and German time, so the sky matches the window: rain, drizzle, fog, snow, thunderstorms, sunrise and sunset. If there's no connection, a different weather picked for each day is used. It is only visual: every player gets the same game.
- **Easier to see hazards:** everything you need to avoid has a thin dark outline and a ground shadow, and the background has a light haze behind the action.
- **More depth:** a far-away Nürnberg skyline (Kaiserburg, Lorenzkirche, Sebalduskirche, the TV tower, plus a crane, because there's always a crane), and now and then something passes close to the camera (crowd barriers, bollards, flight cases, cable drums, pigeons that fly off, a rare cat).
- **Something different every day:** one daily sky guest (hot-air balloon, plane with a banner, drone carrying a moving head, geese, Döner-Express blimp).
- **Workday moments (German time):** lunch 12:00–12:45 → *MITTAGSPAUSE! Döner-Alarm!* with more döner and friendlier monsters, and a lunch countdown in the menu. Also *SO FRÜH?!* before 8:00, *ÜBERSTUNDEN?!* after 16:15, *MONTAG… KAFFEE!*, *FAST WOCHENENDE!* with confetti on Friday afternoon, and *WOCHENENDE?!*.
- **Seasons:** Christkindlesmarkt fairy lights all December, Santa hats on the monsters on Nikolaus and Christmas, fireworks on New Year's Eve.
- **Weather jokes:** a menu line ("🌦️ Nürnberg 3 °C · Drizzle — Nieselregen. Typisch Nürnberg."), weather and lunch quips when you crash, and cold breath when it's freezing.

## What's new in v2.5
- **11 hidden tricks** for skilled play, found while playing (Close call, Flip over, Perfect slide, Slide jump, Dive jump, Double stomp, Truck jump, Last-second helmet, All coins, Wrecking ball, Header). Each gives bonus points and keeps your combo alive. The menu shows how many you've found, with a cryptic hint for the rest.
- **Encouraging game-over messages:** your best ever, how close you got to your record, your best today, % better than your recent runs, or a tip that fits whatever stopped you.
- **Guests are reminded to register:** "941 points would be #2 in the SLD Top 10!" with a one-tap register button.

## What's new in v2.4
- **Shorter, fairer runs:** the game speeds up sooner and gets denser over time. After 1:40 comes **OVERTIME**, with tighter gaps and more combined obstacles. Döner only gives a life back in the first 90 seconds, and the combo multiplier is capped at ×3. A strong player now lasts about 1–4 minutes.
- **New solo season:** [`supabase-reset-solo.sql`](supabase-reset-solo.sql) clears the solo Top 10. It first copies all old scores into a private archive table. Accounts, duel points, medals and streaks stay.

## What's new in v2.3
- **Play streak:** counts workdays in a row. **Weekends never break it.** It's shown in the menu and on every profile.
- **Streak rewards (looks only, no advantage):** 3 days gold SLD letters · 5 days golden helmet · 10 days gold sneakers · 20 days spark trail.
- **Profiles (visible to everyone):** days in a row, most days in a row, total time played and number of days played.
- **News board:** entries since your last visit are highlighted, and 5/10/20… day streaks get announced.

## What's new in v2.2
- **Slide:** hold ⬇ (or ↓ / swipe down) to slide under trusses, line arrays and hanging banners.
- **Helmet:** hold ⛑ (or H) when something falls (moving heads, stage lights, speakers, cases, the monsters' TVs). The yellow ring shows how much helmet time is left; it refills when you let go.
- **Genie lift:** a technician rides up on a Genie lift with a truss. Double-jump over it, or stomp him (+40).
- **SLD truck:** jump onto the white SLD truck and run across the roof (+25 "Truck surfer"), with coins on top.
- **More event tech:** cable ramps, fog machines (fog!), rolling cable drums, pallet trucks, and combinations that mix them.
- **Anti-cheat:** every run is registered on the server when it starts, and the score is checked against the real playing time. One score per run. The old way of sending scores is switched off. Duel wins by "disconnect" only count if the rival really went offline. Sign-ups are rate-limited.

## What's new in v2.0
- **Top 10 for every map:** All maps, Messe and Lager tabs, plus the Duel ranking.
- **Profiles show the duel record against every player** (e.g. Berk 4 – 1), plus *Nemesis* (who beats you most) and *Favourite opponent*, and personal bests per map.
- **Daily missions:** 3 new ones each day (the same for everyone), with a day streak 🔥.
- **Record chase:** while running, the next player above you on the Top 10 is shown, with "Overtook X!" when you pass them, "NEUER REKORD!" when you beat your best, and "X points to beat Y" after each run.
- **Animations:** cards pop in, lists slide in, the score bounces, medals shine, numbers count up, and missions end in confetti.
- **Fixes:** the phone HUD no longer gets squeezed, profiles show the right face, the floating points no longer cover your face, and an old database is handled gracefully.

## Duels: live 1-vs-1 fights (v2.1)
- Tap **⚔ Duel** to see who is online and challenge them. Once they accept, you both fight **live**: each of you sees the other move and attack in real time.
- **Best of 3 rounds**, 60 seconds each. A round ends with a **K.O.!**, or when time runs out (**ZEIT!**) the one with more health wins it.
- **Moves:** walk, jump, **punch** (fast), **kick** (more reach), **block** (only a little damage gets through), kick in the air.
- **Power bar** fills while you fight: throw a **TV** (35 %) or send a rolling **flight case** (full bar). Jump over them to dodge.
- A **döner** drops into the arena each round and gives +15 health.
- **Fair:** every fighter has the same health, speed and moves; faces are only looks. Hits are decided on the device of the player being hit, using where they really are, so lag never makes you get hit from far away.
- The arena is Messe Nürnberg or the SLD Lager, by day or night.
- Winners earn points and medals: Bronze → Silver 1050 → Gold 1150 → Platinum 1250 → Diamond 1350 → Champion 1500.
- **Phone controls:** ◀ ▲ ▶ on the left; BLOCK, PUNCH, KICK, TV and CASE on the right. Sideways is best.
- **PC controls:** A/D move · W or Space jump · S block · J punch · K kick · U TV · I flight case.
- Profiles show wins, losses, K/D, win rate, hits, streaks and the record against every player.

## Controls
- **Tap / Space / ↑**: jump. Tap again in the air for a flip (double jump).
- **Swipe down / ↓**: drop quickly.
- **P**: pause · **M**: music · **F**: fullscreen.

## Install it like an app
- **iPhone:** Safari → Share → **Add to Home Screen**.
- **Android:** Chrome → ⋮ → **Add to Home screen**, or install [`SLD-Jump.apk`](SLD-Jump.apk).

## Admin: accounts, Top 10 and backups
- All players, scores and duels live in a free Supabase database, **separate from this website**. Updating the game never touches it.
- Database updates are only ever **additive** (new columns/tables/functions). They never delete players or scores and are safe to run again.
- Full setup: [`supabase-setup.sql`](supabase-setup.sql). Updates: [`supabase-update-2.sql`](supabase-update-2.sql) (duels), [`supabase-update-3.sql`](supabase-update-3.sql) (anti-cheat).
- **Keep-alive + backup:** the workflow in `.github/workflows/keepalive-backup.yml` runs every day. It wakes the database so Supabase never pauses it. If the `BACKUP_PASSWORD` secret is set, it also saves an encrypted copy of everything to the `backups` branch and keeps the last 90 days.
- **Reading a backup:** `openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -in sld-backup-DATE.json.enc -out backup.json`, using your backup password.
- **Password resets (run [`supabase-update-4.sql`](supabase-update-4.sql) once):**
  - Set your admin passphrase once in the SQL editor: `select sld_set_admin_pin('your own long secret passphrase');` (at least 10 characters; run it again to change it).
  - Approve in the game: tap the version label 5 times (or add `#admin` to the address) → passphrase → ✓.
  - Or approve in the SQL editor: `select sld_reset_approve('Berk', '4821');`
  - Emergency (no request): `update players set pass_hash = extensions.crypt('newpass', extensions.gen_salt('bf')) where lower(name) = lower('Berk');`
