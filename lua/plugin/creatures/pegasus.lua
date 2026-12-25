-- plugin.creatures.pegasus — a white winged horse galloping on the air, lavender mane streaming.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local B = require("plugin.creatures.beast").make({
    scale = 3,
    beat = 0.9,
    right = 40,
    colors = { body = "#f3f3f8", wing = "#e6e9ff", accent = "#b9a2ff", legs = "#e9e9f0" },
    head = function(s, f)
        kit.tube(f, { { 0, 0.75, 0.2 }, { 0, 0.95, 0.55 }, { 0, 1.1, 0.8 } }, { 0.2, 0.15, 0.13 }, 6)
        kit.tube(f, { { 0, 1.08, 0.85 }, { 0, 1.35, 0.7 }, { 0, 1.55, 0.55 } }, { 0.14, 0.11, 0.08 }, 6)
        for _, x in ipairs({ -0.06, 0.06 }) do
            wire.seg(s, { x, 1.08, 0.95 }, { x, 1.02, 1.12 })
        end -- ears
    end,
    accent = function(s, f)
        -- mane along the neck, and a long tail
        for k = 0, 6 do
            local y, z = 0.78 + k * 0.05, 0.38 + k * 0.08
            wire.seg(s, { 0, y, z }, { 0, y - 0.32, z - 0.05 })
            wire.seg(s, { 0.03, y, z }, { 0.03, y - 0.28, z - 0.1 })
        end
        kit.tube(
            f,
            { { 0, -0.95, 0.1 }, { 0, -1.3, 0.0 }, { 0, -1.7, -0.2 }, { 0, -2.0, -0.45 } },
            { 0.08, 0.12, 0.1, 0.03 },
            5
        )
    end,
    feet = function(s, f, tips)
        for _, p in ipairs(tips) do
            wire.seg(s, p, { p[1], p[2] + 0.06, p[3] - 0.06 })
        end
    end,
})

return { name = "Pegasus", new = B.new }
