-- plugin.creatures.thundercloud — a dark cumulonimbus with an anvil top, lightning forking down to the ground.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Thundercloud" }

local BASE = 450 -- metres, ground to the cloud's base

-- The cloud's outline at height z, a lumpy radius and the anvil's lean downwind.
local LEVELS = {
    { 0, 200, 0 },
    { 40, 240, 0 },
    { 110, 260, 6 },
    { 190, 235, 12 },
    { 270, 190, 24 },
    { 340, 180, 42 },
    { 385, 250, 84 },
    { 420, 410, 156 },
    { 455, 455, 192 },
    { 480, 360, 180 },
}

local function cloud()
    local s, f = {}, {}
    local rings = {}
    for k, l in ipairs(LEVELS) do
        local ring = {}
        for i = 1, 20 do
            local a = -2 * math.pi * (i - 1) / 20 -- clockwise from above, so the faces look outward
            local r = l[2] * (1 + 0.12 * math.sin(i * 2.3 + k * 1.7) + 0.06 * math.sin(i * 5.1 + k))
            ring[i] = { l[3] + r * math.cos(a), r * 0.85 * math.sin(a), BASE + l[1] }
        end
        rings[k] = ring
    end
    for k = 2, #rings do
        wire.band(f, rings[k - 1], rings[k])
    end
    wire.cone(f, rings[#rings], { LEVELS[#LEVELS][3], 0, BASE + LEVELS[#LEVELS][1] + 15 })
    local under = {}
    for i = #rings[1], 1, -1 do
        under[#under + 1] = rings[1][i]
    end
    wire.cone(f, under, { 0, 0, BASE - 20 })
    -- an outline too: a model with no lines draws as a dot
    for _, k in ipairs({ 1, 3, 6, 9 }) do
        wire.ring(s, rings[k])
    end
    return { s = s, f = f }
end

local function rain()
    local s = {}
    for i = 1, 40 do
        local a, r = i * 2.4, 25 + (i * 53) % 175
        local x, y = r * math.cos(a), r * math.sin(a) * 0.85
        local top = BASE - 15 - (i * 31) % 50
        wire.seg(s, { x, y, top }, { x - 15, y, top - 110 - (i * 17) % 70 })
    end
    return { s = s, f = {} }
end

-- A bolt from under the cloud to the ground: a jagged channel and its forks.
local function bolt()
    local s = {}
    local x, y, z = (math.random() * 2 - 1) * 130, (math.random() * 2 - 1) * 110, BASE
    local steps = 12 + math.random(5)
    local channel = { { x, y, z } }
    for k = 1, steps do
        x = x + (math.random() * 2 - 1) * 30
        y = y + (math.random() * 2 - 1) * 30
        z = BASE * (1 - k / steps) - (k == steps and 10 or 0)
        channel[#channel + 1] = { x, y, z }
    end
    for k = 2, #channel do
        local a, b = channel[k - 1], channel[k]
        wire.seg(s, a, b)
        wire.seg(s, { a[1] + 5, a[2], a[3] }, { b[1] + 5, b[2], b[3] })
        wire.seg(s, { a[1], a[2] + 5, a[3] }, { b[1], b[2] + 5, b[3] })
    end
    for _ = 1, 2 + math.random(3) do
        local p = channel[1 + math.random(math.floor(steps * 0.6))]
        local dx, dy = (math.random() * 2 - 1) * 35, (math.random() * 2 - 1) * 35
        local q = { p[1], p[2], p[3] }
        for _ = 1, 3 + math.random(4) do
            local n = {
                q[1] + dx + (math.random() * 2 - 1) * 18,
                q[2] + dy + (math.random() * 2 - 1) * 18,
                q[3] - 18 - math.random() * 22,
            }
            if n[3] < 0 then break end
            wire.seg(s, q, n)
            q = n
        end
    end
    return { s = s, f = {} }
end

local SH = { cloud = cloud(), rain = rain() }

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local C = { t = 0, next = 1 }
    tps.on_step(function(f, frame)
        local dt = f.dt or 0.04
        C.t = C.t + dt
        local t = C.t
        local lon, lat, alt, heading = kit.follow(C, f, pinned, 700, 2200, 0, 0.2)
        if not pinned then
            local g = frame and frame:elevation(lon, lat)
            alt = g or (alt - 400)
        end
        if t >= C.next then
            -- one stroke, and now and then a second down the same channel
            local on = 0.2 + math.random() * 0.2
            C.flashes = { { t, t + on } }
            if math.random() < 0.4 then
                local gap = 0.06 + math.random() * 0.06
                C.flashes[2] = { t + on + gap, t + on + gap + 0.08 + math.random() * 0.12 }
            end
            C.next = C.flashes[#C.flashes][2] + 1 + math.random() * 3
            C.bolt = bolt()
        end
        local lit = false
        for _, fl in ipairs(C.flashes or {}) do
            if t >= fl[1] and t < fl[2] then lit = true end
        end
        if lit ~= C.lit then
            sp.drop("cloud")
            sp.drop("bolt")
            C.lit = lit
        end
        local function pose() return { lon = lon, lat = lat, alt = alt, heading = heading, pitch = 0, roll = 0 } end
        sp.put("cloud", SH.cloud, lit and "#8a8db3" or "#3d405b", pose())
        sp.put("rain", SH.rain, "#6c7086", pose())
        if lit then sp.put("bolt", C.bolt, "#fffbe0", pose()) end
    end)
    tps.on_change(function(f)
        if not f then
            sp.clear()
            C.lit = nil
        end
    end)
    return tps.creature()
end

return M
