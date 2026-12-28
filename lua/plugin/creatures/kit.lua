-- plugin.creatures.kit — what the creatures share: the wireframe helpers
-- of `plugin.tps.wire`, and stand-ins for `plugin.tps`'s hooks so that a
-- creature can be stepped by a flight or by a fixed spot alike.

local M = { wire = require("plugin.tps.wire") }
local GAP = require("plugin.tps.plane").WATER_GAP or 1

-- Hooks with `plugin.tps`'s `on_step` / `on_change` shape. `creature()`
-- turns what was hooked into `{ step = fn(f, frame), clear = fn() }`.
function M.hooks()
    local steps, changes = {}, {}
    local none = { remove = function() end }
    local h = {}
    function h.on_step(fn)
        steps[#steps + 1] = fn
        return none
    end
    function h.on_change(fn)
        changes[#changes + 1] = fn
        return none
    end
    function h.current() return nil end
    function h.creature()
        return {
            step = function(f, frame)
                for _, fn in ipairs(steps) do
                    fn(f, frame)
                end
            end,
            clear = function()
                for _, fn in ipairs(changes) do
                    fn(nil)
                end
            end,
        }
    end
    return h
end

-- A creature's own models, each kept under a key and moved by `put`.
function M.space()
    local S = { models = {} }
    function S.put(key, shape, color, pose)
        local m = S.models[key]
        if m then
            m:set(pose)
            return
        end
        pose.segments, pose.faces, pose.face_colors, pose.color, pose.sea = shape.s, shape.f, shape.c, color, true
        S.models[key] = ttymap.map.add_model(pose)
    end
    function S.drop(key)
        if S.models[key] then
            S.models[key]:remove()
            S.models[key] = nil
        end
    end
    function S.clear()
        for key in pairs(S.models) do
            S.drop(key)
        end
    end
    return S
end

-- Shapes that share a pose as one, for one model: each of `parts` is
-- `{ shape, color }`, its faces painted that color. A model's lines all
-- take the one color `put` is given, so `{ shape, color, false }` leaves
-- that part's lines out.
function M.join(parts)
    local s, f, c = {}, {}, {}
    for _, p in ipairs(parts) do
        if p[3] ~= false then
            for _, seg in ipairs(p[1].s) do
                s[#s + 1] = seg
            end
        end
        for _, face in ipairs(p[1].f) do
            f[#f + 1] = face
            c[#c + 1] = p[2]
        end
    end
    return { s = s, f = f, c = c }
end

-- `right`, `ahead` and `up` metres from `f`, in its heading.
function M.place(f, right, ahead, up)
    local h = math.rad(f.heading)
    local east = right * math.cos(h) + ahead * math.sin(h)
    local north = -right * math.sin(h) + ahead * math.cos(h)
    return f.lon + east / (111320 * math.cos(math.rad(f.lat))), f.lat + north / 111320, f.alt + up
end

-- Ahead and up for a heading and pitch, as east, north, up vectors.
function M.basis(heading, pitch)
    local h, p = math.rad(heading), math.rad(pitch)
    return { math.sin(h) * math.cos(p), math.cos(h) * math.cos(p), math.sin(p) }, {
        -math.sin(h) * math.sin(p),
        -math.cos(h) * math.sin(p),
        math.cos(p),
    }
end

-- A pose moved by `v` metres east, north and up.
function M.shift(pose, v)
    return {
        lon = pose.lon + v[1] / (111320 * math.cos(math.rad(pose.lat))),
        lat = pose.lat + v[2] / 111320,
        alt = pose.alt + v[3],
        heading = pose.heading,
        pitch = pose.pitch,
        roll = pose.roll,
    }
end

-- A ring of `n` points round the y axis at `y`: half-width `w`, half-height `h`.
function M.ring(n, y, w, h, z)
    local pts = {}
    for i = 1, n do
        local a = 2 * math.pi * (i - 1) / n
        pts[i] = { w * math.cos(a), y, (z or 0) + h * math.sin(a) }
    end
    return pts
end

-- Where a thing that keeps `f` company stands this frame: `right`, `ahead`
-- and `up` of it, eased there at `rate`; pinned, `f` itself. State in `S`.
function M.follow(S, f, pinned, right, ahead, up, rate)
    if pinned then return f.lon, f.lat, f.alt, f.heading end
    local tl, ta, tz = M.place(f, right, ahead, up)
    if not S.lon then
        S.lon, S.lat, S.alt, S.heading = tl, ta, tz, f.heading
    end
    local k = math.min(1, (f.dt or 0.04) * (rate or 1))
    S.lon, S.lat, S.alt = S.lon + (tl - S.lon) * k, S.lat + (ta - S.lat) * k, S.alt + (tz - S.alt) * k
    S.heading = (S.heading + ((f.heading - S.heading + 540) % 360 - 180) * k) % 360
    return S.lon, S.lat, S.alt, S.heading
end

-- The corners of `...`'s lines and faces, as `{ x, y, z }`.
function M.corners(...)
    local pts = {}
    for _, shape in ipairs({ ... }) do
        for _, list in ipairs({ shape.s, shape.f }) do
            for _, c in ipairs(list) do
                for i = 1, #c - 2, 3 do
                    pts[#pts + 1] = { c[i], c[i + 1], c[i + 2] }
                end
            end
        end
    end
    return pts
end

-- Metres the lowest of `pts` reaches under the origin, pitched `pitch` and rolled `roll` degrees.
function M.depth(pts, pitch, roll)
    local sp, cp = math.sin(math.rad(pitch)), math.cos(math.rad(pitch))
    local sr, cr = math.sin(math.rad(roll or 0)), math.cos(math.rad(roll or 0))
    local least = 0
    for _, c in ipairs(pts) do
        least = math.min(least, c[2] * sp + (c[3] * cr - c[1] * sr) * cp)
    end
    return -least
end

-- The water's surface under `lon, lat` with the gap kept over it, or nil off the water.
function M.surface(lon, lat)
    if not (ttymap.world.water and ttymap.world.water(lon, lat)) then return nil end
    return math.max(ttymap.world.elevation(lon, lat) or 0, 0) + GAP
end

-- `alt` raised so a shape reaching `depth` under it keeps the gap over the
-- water or the ground at `lon, lat`, the same on both sides of a shore.
function M.keep_up(alt, lon, lat, depth)
    return math.max(alt, math.max(ttymap.world.elevation(lon, lat) or 0, 0) + GAP + depth)
end

-- A tube along `pts` with `r` the radius at each point, as faces.
function M.tube(f, pts, r, n)
    n = n or 6
    local prev
    for i, p in ipairs(pts) do
        local q = pts[math.min(i + 1, #pts)]
        local o = pts[math.max(i - 1, 1)]
        local d = { q[1] - o[1], q[2] - o[2], q[3] - o[3] }
        local len = math.sqrt(d[1] ^ 2 + d[2] ^ 2 + d[3] ^ 2)
        if len == 0 then
            d, len = { 0, 1, 0 }, 1
        end
        d = { d[1] / len, d[2] / len, d[3] / len }
        local a = math.abs(d[3]) < 0.9 and { 0, 0, 1 } or { 1, 0, 0 }
        local u = { d[2] * a[3] - d[3] * a[2], d[3] * a[1] - d[1] * a[3], d[1] * a[2] - d[2] * a[1] }
        local ul = math.sqrt(u[1] ^ 2 + u[2] ^ 2 + u[3] ^ 2)
        u = { u[1] / ul, u[2] / ul, u[3] / ul }
        local w = { d[2] * u[3] - d[3] * u[2], d[3] * u[1] - d[1] * u[3], d[1] * u[2] - d[2] * u[1] }
        local ring = {}
        local rr = type(r) == "table" and r[i] or r
        for j = 1, n do
            local t = 2 * math.pi * (j - 1) / n
            local c, s = math.cos(t) * rr, math.sin(t) * rr
            ring[j] = { p[1] + u[1] * c + w[1] * s, p[2] + u[2] * c + w[2] * s, p[3] + u[3] * c + w[3] * s }
        end
        if prev then M.wire.band(f, prev, ring) end
        prev = ring
    end
end

return M
