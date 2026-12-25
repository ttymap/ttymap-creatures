-- plugin.creatures.meteors — shooting stars that streak down the sky ahead and burn out.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Meteors" }

local LIFE, SPEED = 1.4, 900

local HEAD, TAIL = { s = {}, f = {} }, { s = {}, f = {} }
wire.seg(HEAD.s, { 0, 0, 0 }, { 0, -40, 0 })
wire.seg(HEAD.s, { 0, 0, 1.5 }, { 0, -25, 1.5 })
wire.seg(HEAD.s, { 0, 0, -1.5 }, { 0, -25, -1.5 })
for _, o in ipairs({ { 0, 0 }, { 1.5, 0 }, { -1.5, 0 }, { 0, 1.5 }, { 0, -1.5 } }) do
    wire.seg(TAIL.s, { o[1], -40, o[2] }, { 0, -420, 0 })
end

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local R = { t = 0, next = 0, n = 0, live = {} }
    tps.on_step(function(f)
        local dt = f.dt or 0.04
        R.t = R.t + dt
        if R.t >= R.next then
            R.n = R.n + 1
            local lon, lat, alt = kit.place(
                f,
                (math.random() * 2 - 1) * 1200,
                pinned and 0 or 3000 + math.random() * 1500,
                pinned and 300 or 1200 + math.random() * 800
            )
            R.live[R.n] = {
                lon = lon,
                lat = lat,
                alt = alt,
                born = R.t,
                heading = (
                    f.heading
                    + 60
                    + math.random() * 60 * (math.random() < 0.5 and -1 or 1)
                    + (math.random() < 0.5 and 180 or 0)
                ) % 360,
                pitch = -(15 + math.random() * 25),
            }
            R.next = R.t + 0.2 + math.random() * 0.7
        end
        for id, m in pairs(R.live) do
            local age = R.t - m.born
            if age > LIFE then
                sp.drop(id .. "h")
                sp.drop(id .. "t")
                R.live[id] = nil
            else
                local a, p = math.rad(m.heading), math.rad(m.pitch)
                local d = age * SPEED
                local pose = kit.shift(
                    { lon = m.lon, lat = m.lat, alt = m.alt, heading = m.heading, pitch = m.pitch, roll = 0 },
                    { math.sin(a) * math.cos(p) * d, math.cos(a) * math.cos(p) * d, math.sin(p) * d }
                )
                local k = age / LIFE
                sp.put(id .. "h", HEAD, k < 0.7 and "#ffffff" or "#ffd6a5", pose)
                sp.put(id .. "t", TAIL, k < 0.5 and "#9ad1ff" or "#5a7fa8", pose)
            end
        end
    end)
    tps.on_change(function(f)
        if not f then
            sp.clear()
            R.live = {}
        end
    end)
    return tps.creature()
end

return M
