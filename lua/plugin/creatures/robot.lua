-- plugin.creatures.robot — a giant white robot that strides across the land, arms swinging, visor glowing.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Giant robot" }

-- A solid box with its edges drawn, from corner a to corner b.
local function block(s, f, x0, y0, z0, x1, y1, z1)
    wire.box(s, x0, y0, z0, x1, y1, z1)
    local c = {
        { x0, y0, z0 },
        { x1, y0, z0 },
        { x1, y1, z0 },
        { x0, y1, z0 },
        { x0, y0, z1 },
        { x1, y0, z1 },
        { x1, y1, z1 },
        { x0, y1, z1 },
    }
    for _, q in ipairs({
        { 1, 2, 3, 4 },
        { 5, 8, 7, 6 },
        { 1, 5, 6, 2 },
        { 2, 6, 7, 3 },
        { 3, 7, 8, 4 },
        { 4, 8, 5, 1 },
    }) do
        wire.face(f, { c[q[1]], c[q[2]], c[q[3]], c[q[4]] })
    end
end

local function torso()
    local s, f = {}, {}
    block(s, f, -9, -4, 0, 9, 5, 6) -- waist
    block(s, f, -11, -5, 6, 11, 6, 22) -- chest
    block(s, f, -15, -4, 18, -10, 4, 24) -- shoulder armour
    block(s, f, 10, -4, 18, 15, 4, 24)
    block(s, f, -4, -4, 22, 4, 4, 30) -- head
    wire.seg(s, { 0, 0, 30 }, { 0, 0, 36 }) -- antenna
    wire.seg(s, { -4, 0, 30 }, { -7, -2, 35 })
    wire.seg(s, { 4, 0, 30 }, { 7, -2, 35 })
    return { s = s, f = f }
end

local function trim()
    local s, f = {}, {}
    block(s, f, -6, 6, 9, 6, 6.6, 19) -- chest plate
    block(s, f, -2, 6, 1, 2, 5.6, 5)
    return { s = s, f = f }
end

local function visor()
    local s, f = {}, {}
    wire.face(f, { { -3.2, 4.1, 25 }, { 3.2, 4.1, 25 }, { 3.2, 4.1, 27 }, { -3.2, 4.1, 27 } })
    wire.seg(s, { -3.2, 4.1, 26 }, { 3.2, 4.1, 26 })
    return { s = s, f = f }
end

-- A leg from the hip at the origin down to the foot 30 m below.
local function leg()
    local s, f = {}, {}
    block(s, f, -3.5, -3.5, -15, 3.5, 3.5, 0)
    block(s, f, -4, -4, -29, 4, 4, -15)
    block(s, f, -5, -6, -31, 5, 8, -28) -- foot
    return { s = s, f = f }
end

-- An arm from the shoulder at the origin, hanging 24 m.
local function arm()
    local s, f = {}, {}
    block(s, f, -2.5, -2.5, -12, 2.5, 2.5, 0)
    block(s, f, -3, -3, -22, 3, 3, -12)
    block(s, f, -2.5, -1, -26, 2.5, 3, -22) -- fist
    return { s = s, f = f }
end

local WHITE = "#e8e8ec"
local SH = {
    body = kit.join({ { torso(), WHITE }, { trim(), "#1d3557", false }, { visor(), "#4cc9f0", false } }),
    leg = leg(),
    arm = arm(),
}

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local G = { t = 0 }
    tps.on_step(function(f, frame)
        local dt = f.dt or 0.04
        G.t = G.t + dt
        local t = G.t
        local lon, lat, alt, heading = kit.follow(G, f, pinned, 350, 450, 0, 0.3)
        if not pinned then
            local g = frame and frame:elevation(lon, lat)
            alt = g or (alt - 300)
        end
        local ph = t * 1.6 -- one stride every ~4 s
        local swing = 24 * math.sin(ph)
        local bob = 1.2 * math.abs(math.cos(ph))
        local origin = { lon = lon, lat = lat, alt = alt + 31 + bob, heading = heading }
        local pose =
            { lon = lon, lat = lat, alt = alt + 31 + bob, heading = heading, pitch = 0, roll = 2 * math.sin(ph) }
        sp.put("body", SH.body, WHITE, pose)
        for _, side in ipairs({ -1, 1 }) do
            local hl, ha, hz = kit.place(origin, side * 5, 0, 0)
            sp.put(
                "leg" .. side,
                SH.leg,
                "#c9ccd4",
                { lon = hl, lat = ha, alt = hz, heading = heading, pitch = side * swing, roll = 0 }
            )
            local al, aa, az = kit.place(origin, side * 13, 0, 18)
            sp.put(
                "arm" .. side,
                SH.arm,
                WHITE,
                { lon = al, lat = aa, alt = az, heading = heading, pitch = -side * swing * 0.8, roll = side * -6 }
            )
        end
    end)
    tps.on_change(function(f)
        if not f then sp.clear() end
    end)
    return tps.creature()
end

return M
