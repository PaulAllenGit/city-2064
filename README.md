# City 2064

A relaxed futuristic city builder for any age, for Android first. The design is in [DESIGN.md](DESIGN.md).

The game is a Godot 4.7 project in `godot/`. Its look (building windows, sky, ground), sounds and font come from Sky Lanes (`C:\devwork\sky-lanes`), which is left as it is.

## What's in the first slice

- One district of 16 x 16 tiles, with a road in from the south edge, an old workshop and a block of old flats.
- **Build bar:** Look, Road (10 credits), Home (60), Work (100), Park (150, 2 x 2 tiles), Remove (half the cost back).
- **Roads** must link to the edge of the district. A home or workplace with no linked road beside it shows a red "!".
- **People** move into linked homes, take jobs at linked workplaces and pay credits every second.
- **Growth:** a full home with a park near it and work nearby grows a level, up to 4. A workplace with every job filled grows too.
- **Milestones:** Outpost, Village (50 people), Town (200), City (1,000), Megacity (5,000).
- **Day and night** over 4 minutes. Tap the clock to jump 6 hours ahead.
- **Controls:** drag one finger to spin (up and down to tilt), pinch to zoom, hold the arrows to move. On a laptop: mouse drag, wheel, arrow keys or WASD.
- The city saves itself every 10 seconds and when the app goes to the background.

## Code

| File | What it does |
|---|---|
| `scripts/town.gd` | The city as data and the rules: placing, roads linking to the edge, people, jobs, money, growth, milestones, saving |
| `scripts/world.gd` | Sky, fog, sun and moon, the day and night cycle, the ground, the skyline beyond the district |
| `scripts/builder.gd` | Draws each piece and animates it: popping in, growing, the "!" and "+2" over buildings |
| `scripts/camera_rig.gd` | The camera and touch controls |
| `scripts/hud.gd` | Everything on screen over the city |
| `scripts/main.gd` | Ties it together: taps, tools, the one-second tick, saving |
| `scripts/sound.gd` | Sound and music, as in Sky Lanes |

## Testing on the phone

The phone (a Pixel 8a) is plugged into the laptop by USB with USB debugging on. The tools are in `C:\devwork\tools`: Godot 4.7.2, Java 17, and the Android SDK (adb, build-tools 37).

```bash
tools/phone.sh              # build (about 20s), install and open on the phone (about 10s)
tools/phone.sh shot NAME    # screenshot into shots/phone-NAME.png, only while the game is in front
tools/phone.sh log          # the game's log
```

The app installs as "City 2064 Dev" (`com.chickenbanana.city2064.dev`).

## Checks

```bash
Godot_v4.7.2-stable_win64_console.exe --headless --path godot -- --check
```

This builds a test town by the rules, runs three minutes of city life with no screen, and fails if nobody moved in, if a home with no road filled up, or if saving and loading lost anything.
