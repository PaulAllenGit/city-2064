# City 2064: design

Written on 13 December 2026 from Paul's conversations with Claude. This is the agreed idea before any prototype. Open questions are listed at the end.

## In one line

A relaxed, never-ending game for any age: build a huge futuristic city, then more cities, all linked together. No losing, no timers.

## Where it comes from

City 2064 grows out of Sky Lanes (`C:\devwork\sky-lanes`), a flying-car puzzle game. Paul's son liked scrolling round the Sky Lanes city more than the puzzles, so this game keeps the city and drops the puzzle.

Sky Lanes stays exactly as it is: Paul may go back to it as a pure puzzle game. City 2064 copies what it needs and changes nothing there.

## Decided

- **For any age.** Paul's son (8) is the first player, but the game is not aimed only at children.
- **Mobile first,** Android to start. Built in Godot 4, as the Sky Lanes Godot version was.
- **City building is the heart of it.** Flying cars may come in later as background life. They are not a main feature.
- **Controls:** one finger spins the view, a pinch zooms in and out, and on-screen arrows move round the city. No two-finger slide.
- **Day and night, rain and sun.**
- **A tile grid.** Small pieces take one tile; bigger ones (parks, malls, stadiums) take several.
- **Each city starts** as a mostly flat grid with a couple of existing buildings, and a limited set of pieces to build with.
- **Growth:** more people bring more money, which builds bigger.
- **Big:** not Minecraft-sized, but big enough to feel you have built something large.
- **Several cities,** linked together, with a zoomed-out world map.
- **No losing, no timers.**

## The pieces

A short list. Each piece grows rather than the list getting longer.

| Piece | Size | What it does |
|---|---|---|
| Homes | 1×1, merging into bigger blocks | Bring people |
| Work (offices, labs, factories) | 1×1 to 2×2 | Makes money |
| Shops, food, malls | 1×1, up to a 3×3 mall | Keep people happy |
| Parks, plazas, sky gardens | 2×2 to 4×4 | Make everything near them worth more |
| Power (solar, fusion) | 1×1 to 2×2 | Lets buildings grow taller |
| Roads and walkways | Snap along tiles | Connect everything |
| Landmarks | 4×4 and up | One per milestone: the showpieces |

Buildings upgrade through about three to five levels: a happy home grows into a tower, with more floors and more lit windows. "Bigger" means taller as well as wider.

## The loop

1. **Build** homes, and people move in.
2. **Give them** work, shops and a park nearby. Happy neighbourhoods pay more and grow taller.
3. **Spend** the money on more and bigger pieces.
4. **Reach population milestones:** Outpost, Village, Town, City, Megacity. Each opens new pieces, one landmark and more land.

Money only goes up or gets spent. Nothing goes bankrupt. The worst case is a building waiting for something (power, a road, a park nearby), shown with an icon.

## Big, but phone-friendly

- **Districts.** A city opens with a buildable patch of about 16×16 tiles in the middle. Neighbouring districts open as the city grows, up to about 64×64 tiles.
- **A skyline beyond the edge** makes the city feel endless.
- **Only the area near the camera is drawn in full detail,** so phones stay fast. Zooming all the way out shows the whole city at once: the "look how far I've come" moment.

## Several cities and the world map

- **Zoom out past the city** and the camera rises through the clouds onto a map of the region, with your cities glowing on it.
- **Each new city has its own setting:** coast, desert dome, snowy mountain, floating sea platform. Each has its own look and a speciality, for example trade on the coast and solar in the desert.
- **Cities are linked** by maglev, hyperloop or sky lanes (a nod to Sky Lanes). Linked cities share people and money, and one can make what another needs.
- **A new city opens** once an existing one reaches a milestone, so there is always somewhere new to go.

## Weather and time of day

Small nudges, never punishments.

- **Night:** the neon comes on, and nightlife earns more.
- **Rain:** parks quieten and indoor places get busier.
- **Sun:** solar earns more.

## Exploring

- **Street level:** zoom right in to see people, lit windows and puddles.
- **Residents' wishes** ("a park near us, please!") as light, optional goals.
- **Hidden collectibles** round each city.
- **Photo mode.**

## Any age

Icons first, numbers on request: money, people and happiness as big simple symbols, with a tap for the detail. A child can play by feel; an adult can plan and fine-tune.

## Taken from Sky Lanes

Copied from the Sky Lanes Godot version (`godot/`) when building starts:

- **The look:** the city and building shaders (window shader, neon rims, the four building styles), sky with stars, haze, wet shiny streets and the distant skyline.
- **The camera,** changed to the controls above.
- **Sound and music, glowing text (Chakra Petch), menus and saving.**
- **The Android build** through GitHub.

Left behind: the puzzle rules, levels, tutorial and lane-building code.

## Open questions

1. **Building style:** one neon-night look everywhere, or a style of its own for each city?
2. **Placing:** does the player choose each building's exact design, or place "home" and let it grow its own look?
3. **Saving:** one world of linked cities, or several separate saved worlds?
