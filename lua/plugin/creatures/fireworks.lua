-- plugin.creatures.fireworks — shells that climb on a spark and burst into chrysanthemums of colour.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Fireworks" }

local PALETTE = {
    { 255, 80, 80 },
    { 255, 200, 60 },
    { 120, 220, 255 },
    { 190, 120, 255 },
    { 120, 255, 140 },
    { 255, 140, 220 },
}
local SKY = { 40, 80, 130 }
local STARS = 42
local RISE, BURST = 1.6, 2.8 -- seconds climbing, seconds the burst lasts

local DIRS = {} -- evenly over a sphere
for i = 1, STARS do
    local z = 1 - 2 * (i - 0.5) / STARS
    local r = math.sqrt(1 - z * z)
    local a = i * math.pi * (3 - math.sqrt(5))
    DIRS[i] = { r * math.cos(a), r * math.sin(a), z }
end

local function hex(c, k)
    local function ch(i) return math.floor(SKY[i] + (c[i] - SKY[i]) * k + 0.5) end
    return string.format("#%02x%02x%02x", ch(1), ch(2), ch(3))
end

-- The burst `age` seconds after it opened: each star a streak, falling.
local function burst(age, size)
    local s = {}
    local r = size * (1 - math.exp(-age * 2.2))
    local drop = 4 * age * age
    for _, d in ipairs(DIRS) do
        local a = { d[1] * r * 0.72, d[2] * r * 0.72, d[3] * r * 0.72 - drop * 0.8 }
        local b = { d[1] * r, d[2] * r, d[3] * r - drop }
        wire.seg(s, a, b)
    end
    return { s = s, f = {} }
end

local TRAIL = { s = {}, f = {} }
wire.seg(TRAIL.s, { 0, 0, 0 }, { 0, 0, -12 })

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local F = { t = 0, next = 0, shells = {}, n = 0 }

    tps.on_step(function(f)
        local dt = f.dt or 0.04
        F.t = F.t + dt
        if F.t >= F.next then
            F.n = F.n + 1
            local spread = pinned and 90 or 220
            local right, ahead =
                (math.random() * 2 - 1) * spread, pinned and (math.random() * 2 - 1) * 60 or 350 + math.random() * 200
            local lon, lat, alt = kit.place(f, right, ahead, pinned and -120 or -60)
            F.shells[F.n] = {
                lon = lon,
                lat = lat,
                alt = alt,
                born = F.t,
                heading = f.heading,
                climb = 110 + math.random() * 70,
                size = 35 + math.random() * 30,
                color = PALETTE[math.random(#PALETTE)],
            }
            F.next = F.t + 0.6 + math.random() * 1.2
        end
        for id, sh in pairs(F.shells) do
            local age = F.t - sh.born
            local pose = { lon = sh.lon, lat = sh.lat, heading = sh.heading, pitch = 0, roll = 0 }
            if age < RISE then
                local k = age / RISE
                pose.alt = sh.alt + sh.climb * (1 - (1 - k) * (1 - k))
                sp.put(id .. "t", TRAIL, "#ffe8b0", pose)
            else
                sp.drop(id .. "t")
                local open = age - RISE
                if open > BURST then
                    sp.drop(id .. "b")
                    F.shells[id] = nil
                else
                    pose.alt = sh.alt + sh.climb
                    -- the burst grows, so it is drawn anew each frame
                    sp.drop(id .. "b")
                    local fade = open < 0.3 and 1 or math.max(0, 1 - (open - 0.3) / (BURST - 0.3))
                    sp.put(id .. "b", burst(open, sh.size), hex(sh.color, fade ^ 0.7), pose)
                end
            end
        end
    end)
    tps.on_change(function(f)
        if not f then
            sp.clear()
            F.shells = {}
        end
    end)
    return tps.creature()
end

return M
