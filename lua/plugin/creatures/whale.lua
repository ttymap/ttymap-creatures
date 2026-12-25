-- plugin.creatures.whale — a big whale with long flippers that beats its flukes and blows now and then.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Whale" }

-- A new whale: `step(f)` each frame with `f` as `plugin.tps`'s
-- `on_step` gives a flight, `clear()` to take it away. Pinned, it holds
-- `f`'s spot and heading; otherwise it keeps a flight company.
function M.new(pinned)
    local tps = kit.hooks()
    local Wh = { t = 0, models = {}, handles = {} }
    local L = 46 -- metres nose to fluke notch

    local function ring(rx, rz, y, z0, n)
        local pts = {}
        for i = 1, n do
            local a = 2 * math.pi * (i - 1) / n
            pts[i] = { rx * math.cos(a), y, z0 + rz * math.sin(a) }
        end
        return pts
    end

    local function body()
        local s, f = {}, {}
        local prof = { -- y, half-width, half-height, centre z
            { -22, 0.8, 1.0, 0 },
            { -18, 2.0, 2.4, 0.2 },
            { -12, 4.0, 4.2, 0.3 },
            { -5, 5.6, 5.6, 0.2 },
            { 2, 6.2, 6.0, 0 },
            { 9, 6.0, 5.8, -0.2 },
            { 15, 5.2, 5.0, -0.4 },
            { 20, 3.8, 3.6, -0.6 },
            { 23, 2.0, 2.0, -0.8 },
        }
        local rings = {}
        for k, p in ipairs(prof) do
            rings[k] = ring(p[2], p[3], p[1], p[4], 14)
        end
        for k = 2, #rings do
            wire.band(f, rings[k - 1], rings[k])
        end
        wire.cone(f, rings[#rings], { 0, 24, -1 })
        wire.ring(s, rings[4])
        wire.ring(s, rings[6])
        -- mouth line
        for _, side in ipairs({ -1, 1 }) do
            wire.seg(s, { side * 3.6, 23, -1.5 }, { side * 5.8, 12, -2.5 })
            wire.seg(s, { side * 5.8, 12, -2.5 }, { side * 5.4, 8, -1.5 })
            -- pectoral fins, long and swept
            local root, tip = { side * 5.5, 9, -3 }, { side * 16, 1, -8 }
            wire.face(f, { root, { side * 5.5, 4, -3 }, tip })
            wire.seg(s, root, tip)
        end
        -- dorsal hump
        wire.face(f, { { 0, -6, 5.6 }, { 0, -10, 7.5 }, { 0, -12, 4.2 } })
        return { s = s, f = f }
    end

    local function belly()
        local s, f = {}, {}
        -- throat grooves on the pale underside
        for x = -3, 3, 1.5 do
            wire.seg(s, { x, 22, -2.6 }, { x * 1.4, 4, -6.1 })
        end
        wire.face(f, { { -3.4, 22, -2.4 }, { 3.4, 22, -2.4 }, { 4.5, 4, -6.0 }, { -4.5, 4, -6.0 } })
        return { s = s, f = f }
    end

    local function fluke()
        local s, f = {}, {}
        local pts = {
            { 0, 0, 0 },
            { 11, -4, 0 },
            { 12, -7, 0 },
            { 6, -6, 0 },
            { 0, -4, 0 },
            { -6, -6, 0 },
            { -12, -7, 0 },
            { -11, -4, 0 },
        }
        wire.face(f, { pts[1], pts[2], pts[3], pts[4], pts[5] })
        wire.face(f, { pts[1], pts[5], pts[6], pts[7], pts[8] })
        wire.ring(s, pts)
        return { s = s, f = f }
    end

    local function spout()
        local s, f = {}, {}
        for k = 0, 11 do
            local a = 2 * math.pi * k / 12
            local prev = { 0, 0, 0 }
            for j = 1, 5 do
                local p = { math.cos(a) * j * 0.9 * (j / 3), math.sin(a) * j * 0.5, j * 3.2 - (j / 5) ^ 2 * 2 }
                wire.seg(s, prev, p)
                prev = p
            end
        end
        return { s = s, f = f }
    end

    local BLUE = "#3d5a80"
    local SH = { body = kit.join({ { body(), BLUE }, { belly(), "#dbe7f0" } }), fluke = fluke(), spout = spout() }

    local function frame(h, p)
        h, p = math.rad(h), math.rad(p)
        local fwd = { math.sin(h) * math.cos(p), math.cos(h) * math.cos(p), math.sin(p) }
        local right = { math.cos(h), -math.sin(h), 0 }
        local up = { -math.sin(h) * math.sin(p), -math.cos(h) * math.sin(p), math.cos(p) }
        return fwd, right, up
    end

    local function offset(lon, lat, alt, v)
        return lon + v[1] / (111320 * math.cos(math.rad(lat))), lat + v[2] / 111320, alt + v[3]
    end

    local function put(key, shape, color, pose)
        local m = Wh.models[key]
        if m then
            m:set(pose)
            return
        end
        pose.segments, pose.faces, pose.face_colors, pose.color, pose.sea = shape.s, shape.f, shape.c, color, true
        Wh.models[key] = ttymap.map.add_model(pose)
    end
    local function drop(key)
        if Wh.models[key] then
            Wh.models[key]:remove()
            Wh.models[key] = nil
        end
    end

    local function place(f, right, ahead, up)
        local h = math.rad(f.heading)
        local e = right * math.cos(h) + ahead * math.sin(h)
        local n = -right * math.sin(h) + ahead * math.cos(h)
        return f.lon + e / (111320 * math.cos(math.rad(f.lat))), f.lat + n / 111320, f.alt + up
    end

    Wh.handles[1] = tps.on_step(function(f)
        Wh.t = Wh.t + math.min(f.dt, 0.1)
        local t = Wh.t
        local beat = t * 1.1
        local lon, lat, alt = place(
            f,
            pinned and 0 or 80 + 20 * math.sin(t * 0.13),
            pinned and 0 or 260 + 30 * math.sin(t * 0.09),
            (pinned and 0 or 70) + 6 * math.sin(beat)
        )
        local heading = (f.heading + (pinned and 0 or 8 * math.sin(t * 0.13 + 1))) % 360
        local pitch = 4 * math.cos(beat)
        local roll = 4 * math.sin(t * 0.3)
        local pose = { lon = lon, lat = lat, alt = alt, heading = heading, pitch = pitch, roll = roll }
        put("body", SH.body, BLUE, pose)
        -- flukes beat up and down from the tail stock
        local fwd, _, up = frame(heading, pitch)
        local flon, flat, falt = offset(lon, lat, alt, { -fwd[1] * 22, -fwd[2] * 22, -fwd[3] * 22 })
        put("fluke", SH.fluke, "#2c4766", {
            lon = flon,
            lat = flat,
            alt = falt,
            heading = heading,
            pitch = pitch + 22 * math.sin(beat - 0.8),
            roll = roll,
        })
        -- a blow every twelve seconds, for two
        if t % 12 < 2.2 then
            local b = { fwd[1] * 10 + up[1] * 5.8, fwd[2] * 10 + up[2] * 5.8, fwd[3] * 10 + up[3] * 5.8 }
            local slon, slat, salt = offset(lon, lat, alt, b)
            local grow = math.min(1, (t % 12) / 0.4)
            salt = salt - (1 - grow) * 12
            put(
                "spout",
                SH.spout,
                "#f1f8ff",
                { lon = slon, lat = slat, alt = salt, heading = heading, pitch = 0, roll = 0 }
            )
        else
            drop("spout")
        end
    end)
    Wh.handles[2] = tps.on_change(function(f)
        if not f then
            for k in pairs(Wh.models) do
                drop(k)
            end
        end
    end)

    return tps.creature()
end

return M
