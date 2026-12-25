-- plugin.creatures.mantas — five manta rays gliding in a loose school, wings rippling slowly.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Manta rays" }

local function plate()
    local s, f = {}, {}
    local p = { { -2.2, 2.5, 0 }, { 2.2, 2.5, 0 }, { 2.6, -2.5, 0 }, { -2.6, -2.5, 0 } }
    wire.face(f, p)
    wire.ring(s, p)
    -- the cephalic fins curled ahead of the mouth, and the tail
    for _, x in ipairs({ -1.8, 1.8 }) do
        wire.seg(s, { x, 2.5, 0 }, { x * 0.9, 4.2, -0.4 })
    end
    wire.seg(s, { 0, -2.5, 0 }, { 0, -9, 0.4 })
    return { s = s, f = f }
end

local function belly()
    local s, f = {}, {}
    local p = { { -2, 2.3, -0.3 }, { 2, 2.3, -0.3 }, { 2.3, -2.3, -0.3 }, { -2.3, -2.3, -0.3 } }
    wire.face(f, p)
    wire.ring(s, p)
    return { s = s, f = f }
end

-- A wing out to `side` from the edge of the body at the origin.
local function wing(side)
    local s, f = {}, {}
    local p = { { 0, 2.5, 0 }, { side * 5, -0.2, 0 }, { side * 9, -2.5, 0 }, { side * 4, -2.8, 0 }, { 0, -2.5, 0 } }
    wire.face(f, p)
    wire.ring(s, p)
    return { s = s, f = f }
end

local DARK = "#24324a"
local SHAPES = { body = kit.join({ { plate(), DARK }, { belly(), "#dfe8ee", false } }), lw = wing(-1), rw = wing(1) }
local SCHOOL = { { 0, 0, 0 }, { -22, -15, 4 }, { 20, -12, -3 }, { -8, -32, -6 }, { 14, -34, 5 } }

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local R = { t = 0 }
    tps.on_step(function(f)
        local dt = f.dt or 0.04
        R.t = R.t + dt
        local t = R.t
        local lon, lat, alt, heading = kit.follow(R, f, pinned, -80, 70, -20, 0.9)
        local lead = { lon = lon, lat = lat, alt = alt, heading = heading }
        for i, p in ipairs(SCHOOL) do
            local ph = t * 0.9 + i * 1.3
            local up = math.sin(ph - 0.7) * 1.5
            local cl, ca, cz = kit.place(lead, p[1] + math.sin(t * 0.3 + i) * 3, p[2], p[3] + up)
            local pitch = 6 * math.cos(ph - 0.7)
            local base = function(roll, dx)
                local l, a, z = kit.place({ lon = cl, lat = ca, alt = cz, heading = heading }, dx, 0, 0)
                return { lon = l, lat = a, alt = z, heading = heading, pitch = pitch, roll = roll }
            end
            local flap = 22 * math.sin(ph)
            sp.put(i .. "body", SHAPES.body, DARK, base(0, 0))
            sp.put(i .. "lw", SHAPES.lw, DARK, base(flap, -2.4))
            sp.put(i .. "rw", SHAPES.rw, DARK, base(-flap, 2.4))
        end
    end)
    tps.on_change(function(f)
        if not f then sp.clear() end
    end)
    return tps.creature()
end

return M
