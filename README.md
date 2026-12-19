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

The creatures are drawn with `ttymap.map.add_model` and follow the
aircraft of ttymap's flight plugin, `tps`, which ttymap fetches by default.

## Use

Open the palette with `:`.

| Command | What it does |
|---|---|
| **Creature: Dragon** (and the others) | While you [fly](https://github.com/Kohei-Wada/ttymap/blob/main/docs/flight.md), it keeps you company; run it again to send it away |
| **Creatures: show all ahead** | Holds the creatures in a row (all but the airship, the fireworks and the castle) 250 m ahead of the camera, 120 m above the ground; run it again to clear them |
| **Creatures: tour** | Sets every creature out ahead and flies the camera round each in turn, naming it as it goes; run it again to stop |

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
| ![Wyvern](assets/wyvern.png) | **Wyvern** — bat wings that beat from the shoulder, harder as it climbs, held out as it dives; it banks into its turns as it circles you. |
| ![Phoenix](assets/phoenix.png) | **Phoenix** — golden wings tipped with flame, a crest, and five long tail plumes that ripple behind it. |
| ![Cranes](assets/cranes.png) | **Cranes** — seven red-crowned cranes in a V, drawn larger than life, wings beating out of step. |
| ![Airship](assets/airship.png) | **Airship** — a 120 m silver rigid airship: red fins, a gondola with engine pods, turning propellers and blinking lights. |
| ![Fireworks](assets/fireworks.png) | **Fireworks** — shells climb on a spark and open into falling chrysanthemums, one after another, ahead of you. |
| ![Sky castle](assets/sky_castle.png) | **Sky castle** — a floating island of rock with a walled castle and a waterfall off its rim, turning slowly. |

## License

Dual-licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or <http://www.apache.org/licenses/LICENSE-2.0>)
- MIT license ([LICENSE-MIT](LICENSE-MIT) or <https://opensource.org/licenses/MIT>)

at your option.
