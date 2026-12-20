# ttymap-creatures

Creatures for the 3D view of [ttymap](https://github.com/Kohei-Wada/ttymap):
fly with one beside your aircraft, show them all in a row, or ride the
dragon.

![The five creatures over Lake Kawaguchi, with Mt. Fuji behind](assets/all.png)

## Install

Declare this repository in your `init.lua`:

```lua
require("ttymap.pack").setup({
    { "ttymap/ttymap-creatures", plugins = { "creatures" } },
})
```

It needs ttymap 0.13.0 or later: the creatures are drawn with
`ttymap.map.add_model` and painted with its `face_colors`. They follow the
aircraft of ttymap's flight plugin, `tps`, which ttymap fetches by default.

## Use

Open the palette with `:`.

| Command | What it does |
|---|---|
| **Creature: Dragon** (and the others) | While you [fly](https://github.com/Kohei-Wada/ttymap/blob/main/docs/flight.md), it keeps you company; run it again to send it away |
| **Creatures: show all ahead** | Holds the six animals in a row 250 m ahead of the camera, 120 m above the ground; run it again to clear them |
| **Creatures: tour** | Sets them out in a row 700 m ahead and flies the camera round each in turn, naming it as it goes, about five minutes in all (the aurora and the meteors fill the sky, so they are left out); run it again to stop |

### Ride the dragon

Add the dragon to the aircraft of the flight, then pick **Dragon** in *Fly*:

```lua
require("ttymap.pack").setup({
    { "ttymap/ttymap-creatures", plugins = { "creatures" } },
    {
        "Kohei-Wada/ttymap",
        opts = {
            tps = {
                aircraft = {
                    "plugin.tps.aircraft.airliner",
                    "plugin.tps.aircraft.fighter",
                    "plugin.tps.aircraft.drone",
                    "plugin.creatures.aircraft.dragon",
                },
            },
        },
    },
})
```

You sit on its head; its body, legs, pearl and tail follow the path you
fly. The nearest camera step puts you between its antlers.

## The creatures

| | |
|---|---|
| ![Dragon](assets/dragon.png) | **Dragon** — an eastern dragon, about 150 m: a jade body that coils as it swims, golden antlers, whiskers and mane, claws held forward around a pearl. |
| ![Blue whale](assets/blue_whale.png) | **Blue whale** — 30 m: a flat head, throat pleats, a small dorsal fin far back, a tail that bends at the stock and the flukes, and a tall blow every 15 seconds. |
| ![Whale](assets/whale.png) | **Whale** — 46 m, long flippers, a pale throat; it beats its flukes and blows every 12 seconds. |
| ![Wyvern](assets/wyvern_fire.png) | **Wyvern** — bat wings that beat from the shoulder, harder as it climbs, held out as it dives; it banks into its turns as it circles you, and breathes fire now and then. |
| ![Phoenix](assets/phoenix.png) | **Phoenix** — golden wings tipped with flame, a crest, and five long tail plumes that ripple behind it. |
| ![Cranes](assets/cranes.png) | **Cranes** — seven red-crowned cranes in a V, drawn larger than life, wings beating out of step. |
| ![Airship](assets/airship.png) | **Airship** — a 120 m silver rigid airship: red fins, a gondola with engine pods, turning propellers and blinking lights. |
| ![Fireworks](assets/fireworks.png) | **Fireworks** — shells climb on a spark and open into falling chrysanthemums, one after another, ahead of you. |
| ![Sky castle](assets/sky_castle.png) | **Sky castle** — a floating island of rock with a walled castle and a waterfall off its rim, turning slowly. |
| ![Kraken](assets/kraken.png) | **Kraken** — a giant squid that swims mantle first, its eight arms and two long tentacles flaring and snapping shut as it jets. |
| ![Pegasus](assets/pegasus.png) | **Pegasus** — a white winged horse galloping on the air, its lavender mane and tail streaming. |
| ![Griffin](assets/griffin.png) | **Griffin** — an eagle's white head, beak and wings on a lion's body, with a tufted tail. |
| ![Manta rays](assets/mantas.png) | **Manta rays** — five, gliding in a loose school, wings rippling slowly. |
| ![Sky ship](assets/sky_ship.png) | **Sky ship** — a three-masted sailing ship that sails the sky on fanned wings, its sails filling and slackening. |
| ![Mothership](assets/mothership.png) | **Mothership** — a 220 m saucer with a ring of turning lights and a pulsing beam beneath. |
| ![Balloons](assets/balloons.png) | **Balloons** — eight hot-air balloons drifting at different heights, burners flaring. |
| ![Aurora](assets/aurora.png) | **Aurora** — green curtains of light with a pink fringe, folding and rippling high ahead. |
| ![Meteors](assets/meteors.png) | **Meteors** — shooting stars that streak down the sky ahead and burn out. |
| ![Tornado](assets/tornado.png) | **Tornado** — a twisting funnel down from a dark cloud to the ground, debris whirling round its foot. |
| ![Thundercloud](assets/thundercloud.png) | **Thundercloud** — a dark cumulonimbus with an anvil top and a veil of rain; jagged, forking lightning strikes the ground every few seconds, sometimes twice, and lights up the cloud. |
| ![Rainbow](assets/rainbow.png) | **Rainbow** — an arc of seven bands 1.4 km across, red to violet, its feet on the land. |
| ![Sakura](assets/sakura.png) | **Sakura** — a storm of cherry petals in pale pinks, tumbling and swirling round on the wind as they fall. |
| ![Floating torii](assets/torii.png) | **Floating torii** — a great vermilion gate on a slab of stone, swaying gently in the sky. |
| ![Giant robot](assets/robot.png) | **Giant robot** — 67 m of white armour striding across the land, arms swinging, visor glowing. |
| ![Great Buddha](assets/buddha.png) | **Great Buddha** — seated on a lotus throne in weathered bronze, with a golden halo. |

## License

Dual-licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or <http://www.apache.org/licenses/LICENSE-2.0>)
- MIT license ([LICENSE-MIT](LICENSE-MIT) or <https://opensource.org/licenses/MIT>)

at your option.
