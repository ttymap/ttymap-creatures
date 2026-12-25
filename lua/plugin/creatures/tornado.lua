-- plugin.creatures.tornado — a twisting funnel down from a dark cloud, debris whirling round its foot.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Tornado" }

local H = 650 -- metres, ground to cloud

-- The funnel's axis at height z: it leans and snakes.
local function axis(z)
    local k = z / H
    return 40 * math.sin(k * 3.2) + 70 * k * k, 25 * math.sin(k * 4.5 + 1)
end

local function radius(z)
    local k = z / H
    return 12 + 150 * k ^ 2.6
end

local function funnel()
    local s, f = {}, {}
    local prev
    for z = 0, H, 25 do
        local cx, cy = axis(z)
        local r = radius(z)
        local ring = {}
        for i = 1, 14 do
            local a = -2 * math.pi * (i - 1) / 14 -- clockwise from above, so the faces look outward
            ring[i] = { cx + r * math.cos(a), cy + r * math.sin(a), z }
        end
        if prev then wire.band(f, prev, ring) end
        -- an outline too: a model with no lines draws as a dot
        if z % 100 == 0 then wire.ring(s, ring) end
        prev = ring
    end
    return { s = s, f = f }
end

local function streaks(spin)
    local s = {}
    for j = 0, 5 do
        local prev
        for z = 0, H, 12 do
            local cx, cy = axis(z)
            local r = radius(z) * 1.02
            local a = j * math.pi / 3 + z / 35 - spin
            local q = { cx + r * math.cos(a), cy + r * math.sin(a), z }
            if prev then wire.seg(s, prev, q) end
            prev = q
        end
    end
    return { s = s, f = {} }
end

local function cloud()
    local s, f = {}, {}
    local rings = {}
    for k, p in ipairs({ { 0, 0 }, { 200, -15 }, { 450, 10 }, { 650, 0 } }) do
        rings[k] = {}
        for i = 1, 18 do
            local a = 2 * math.pi * (i - 1) / 18
            local w = p[1] * (1 + 0.15 * math.sin(i * 2.7))
            rings[k][i] = { 70 + w * math.cos(a), w * math.sin(a), H + p[2] - 10 }
        end
    end
    for k = 2, #rings do
        wire.band(f, rings[k - 1], rings[k])
    end
    wire.ring(s, rings[3])
    return { s = s, f = f }
end

local function debris()
    local s = {}
    for i = 1, 40 do
        local a = i * 2.4
        local r = 25 + (i * 37) % 60
        local z = (i * 23) % 90
        local x, y = r * math.cos(a), r * math.sin(a)
        wire.seg(s, { x, y, z }, { x + 3 * math.sin(a), y - 3 * math.cos(a), z + 1.5 })
    end
    return { s = s, f = {} }
end

local SH = { funnel = funnel(), cloud = cloud(), debris = debris() }
-- the streaks wind round the leaning axis, so they turn by swapping frames
local STREAKS = {}
for i = 1, 8 do
    STREAKS[i] = streaks((i - 1) / 8 * math.pi / 3)
end

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local T = { t = 0 }
    tps.on_step(function(f, frame)
        local dt = f.dt or 0.04
        T.t = T.t + dt
        local t = T.t
        local lon, lat, alt, heading = kit.follow(T, f, pinned, 600, 1400, 0, 0.2)
        if not pinned then
            local g = frame and frame:elevation(lon, lat)
            alt = g or (alt - 400)
        end
        local base = { lon = lon, lat = lat, alt = alt, heading = heading, pitch = 0, roll = 0 }
        sp.put("cloud", SH.cloud, "#3d405b", base)
        sp.put(
            "funnel",
            SH.funnel,
            "#a3a6ad",
            { lon = lon, lat = lat, alt = alt, heading = heading, pitch = 0, roll = 1.5 * math.sin(t * 0.4) }
        )
        local k = math.floor(t * 10) % #STREAKS + 1
        if k ~= T.k then
            sp.drop("streaks")
            T.k = k
        end
        sp.put("streaks", STREAKS[k], "#d9dbe1", base)
        sp.put(
            "debris",
            SH.debris,
            "#5b4636",
            { lon = lon, lat = lat, alt = alt, heading = (heading - t * 160) % 360, pitch = 0, roll = 0 }
        )
    end)
    tps.on_change(function(f)
        if not f then
            sp.clear()
            T.k = nil
        end
    end)
    return tps.creature()
end

return M
