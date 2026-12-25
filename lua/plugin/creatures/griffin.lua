-- plugin.creatures.griffin — an eagle's head and wings on a lion's body, with a tufted tail.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local B = require("plugin.creatures.beast").make({
    scale = 3.2,
    beat = 1.1,
    right = -45,
    colors = { body = "#c8964b", wing = "#6e4526", accent = "#f2efe4", legs = "#b88540" },
    head = function(s, f)
        kit.tube(f, { { 0, 0.75, 0.2 }, { 0, 0.92, 0.5 } }, { 0.24, 0.18 }, 6)
        -- beak
        wire.face(f, { { -0.06, 1.25, 0.6 }, { 0.06, 1.25, 0.6 }, { 0, 1.45, 0.48 } })
        wire.face(f, { { -0.06, 1.25, 0.6 }, { 0, 1.45, 0.48 }, { 0, 1.28, 0.5 } })
        wire.face(f, { { 0.06, 1.25, 0.6 }, { 0, 1.28, 0.5 }, { 0, 1.45, 0.48 } })
        wire.seg(s, { 0, 1.45, 0.48 }, { 0, 1.42, 0.4 })
    end,
    accent = function(s, f)
        -- the white feathered head and ruff, and the tail's tuft
        kit.tube(f, { { 0, 0.9, 0.48 }, { 0, 1.05, 0.62 }, { 0, 1.25, 0.6 } }, { 0.19, 0.16, 0.1 }, 6)
        for k = -2, 2 do
            wire.seg(s, { k * 0.08, 0.95, 0.62 }, { k * 0.12, 0.78, 0.72 })
        end
        wire.seg(s, { 0, -0.95, 0.1 }, { 0, -1.5, 0.3 })
        wire.seg(s, { 0, -1.5, 0.3 }, { 0, -1.9, 0.15 })
        for k = -2, 2 do
            wire.seg(s, { 0, -1.9, 0.15 }, { k * 0.06, -2.1, 0.1 + k * 0.05 })
        end
    end,
    feet = function(s, _, tips)
        for i = 1, 2 do
            local p = tips[i]
            for k = -1, 1 do
                wire.seg(s, p, { p[1] + k * 0.06, p[2] + 0.12, p[3] - 0.04 })
            end
        end
    end,
})

return { name = "Griffin", new = B.new }
