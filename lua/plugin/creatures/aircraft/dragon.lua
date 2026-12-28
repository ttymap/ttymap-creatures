-- plugin.creatures.aircraft.dragon — an aircraft for the flight: you ride the head of an eastern
-- dragon, and its body, legs, pearl and tail follow the path you fly.
local plane = require("plugin.tps.plane")

local P = require("plugin.creatures.dragon").parts
local SHAPES, BODY, GOLD, N, STEP, radius = P.SHAPES, P.BODY, P.GOLD, P.N, P.STEP, P.radius

-- The body follows the head's path, drawn from the flight's own step.
local R = { models = {}, t = 0 }
local O
local function toxyz(lon, lat, alt) return { (lon - O.lon) * 111320 * O.c, (lat - O.lat) * 111320, alt } end
local function tolla(p) return O.lon + p[1] / (111320 * O.c), O.lat + p[2] / 111320, p[3] end

local function put(key, shape, color, pose)
    local m = R.models[key]
    if m then
        m:set(pose)
        return
    end
    pose.segments, pose.faces, pose.face_colors, pose.color, pose.sea = shape.s, shape.f, shape.c, color, true
    R.models[key] = ttymap.map.add_model(pose)
end

local function clear()
    for k, m in pairs(R.models) do
        m:remove()
        R.models[k] = nil
    end
    O, R.trail = nil, nil
end

local function along(dist)
    local tr = R.trail
    local acc = 0
    for k = #tr, 2, -1 do
        local a, b = tr[k], tr[k - 1]
        local seg = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
        if acc + seg >= dist and seg > 1e-6 then
            local u = (dist - acc) / seg
            return { a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u }
        end
        acc = acc + seg
    end
    local last, dir = tr[1], R.back
    return { last[1] + dir[1] * (dist - acc), last[2] + dir[2] * (dist - acc), last[3] + dir[3] * (dist - acc) }
end

local function orient(a, b)
    local dx, dy, dz = a[1] - b[1], a[2] - b[2], a[3] - b[3]
    return math.deg(math.atan(dx, dy)) % 360, math.deg(math.atan(dz, math.sqrt(dx * dx + dy * dy)))
end

local function corners(...)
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
local LOW = {}
for i = 1, N do
    LOW[i] = i == N and corners(SHAPES.body[i], SHAPES.fin) or corners(SHAPES.body[i])
end
local PEARL = corners(SHAPES.pearl)
local GAP = plane.WATER_GAP or 1

-- Metres the lowest of `pts` reaches under the origin, pitched `pitch` degrees.
local function depth(pts, pitch)
    local sp, cp = math.sin(math.rad(pitch)), math.cos(math.rad(pitch))
    local least = 0
    for _, c in ipairs(pts) do
        least = math.min(least, c[2] * sp + c[3] * cp)
    end
    return -least
end

-- The water's surface under `lon, lat` with the gap kept over it, or nil off the water.
local function surface(lon, lat)
    if not (ttymap.world.water and ttymap.world.water(lon, lat)) then return nil end
    return math.max(ttymap.world.elevation(lon, lat) or 0, 0) + GAP
end

-- `alt` raised so `pts`, pitched `pitch` at `lon, lat`, stay over the water.
local function lift(alt, lon, lat, pts, pitch)
    local top = surface(lon, lat)
    return top and math.max(alt, top + depth(pts, pitch)) or alt
end

local function cp(p)
    return { lon = p.lon, lat = p.lat, alt = p.alt, heading = p.heading, pitch = p.pitch, roll = p.roll }
end

local function step(f)
    if f.id ~= "dragon" then
        clear()
        return
    end
    R.t = R.t + math.min(f.dt, 0.1)
    local t = R.t
    if not O then O = { lon = f.lon, lat = f.lat, c = math.cos(math.rad(f.lat)) } end
    local head = toxyz(f.lon, f.lat, f.alt)
    local h = math.rad(f.heading)
    -- the neck starts a little behind the head model's origin
    local neck = { head[1] - math.sin(h) * 3, head[2] - math.cos(h) * 3, head[3] }
    if not R.trail then
        R.trail = { neck }
        R.back = { -math.sin(h), -math.cos(h), 0 }
    end
    local tr = R.trail
    local lp = tr[#tr]
    if (neck[1] - lp[1]) ^ 2 + (neck[2] - lp[2]) ^ 2 + (neck[3] - lp[3]) ^ 2 > 0.25 then
        tr[#tr + 1] = neck
        if #tr > 600 then table.remove(tr, 1) end
    end
    local pts = { [0] = neck }
    for i = 1, N + 1 do
        pts[i] = along(i * STEP)
    end
    for i = 1, N + 1 do
        local a, b = pts[i - 1], pts[math.min(N + 1, i + 1)]
        local dx, dy = a[1] - b[1], a[2] - b[2]
        local l = math.sqrt(dx * dx + dy * dy) + 1e-6
        local amp = math.min(1, i / 4) * (5 + i * 0.4)
        local ph = t * 1.3 - i * 0.22
        pts[i] = {
            pts[i][1] + (-dy / l) * amp * math.sin(ph),
            pts[i][2] + (dx / l) * amp * math.sin(ph),
            pts[i][3] + amp * 0.6 * math.cos(ph * 0.8),
        }
    end
    -- bend the body over the water first, so each segment's pitch follows the bend
    for i = 1, N do
        local lon, lat = tolla(pts[i])
        pts[i][3] = lift(pts[i][3], lon, lat, LOW[i], 0)
    end
    for i = 1, N do
        local hd, pt = orient(pts[i - 1], pts[i + 1])
        local lon, lat, alt = tolla(pts[i])
        alt = lift(alt, lon, lat, LOW[i], pt)
        local p = { lon = lon, lat = lat, alt = alt, heading = hd, pitch = pt, roll = 0 }
        put("b" .. i, SHAPES.body[i], BODY[i], cp(p))
        if i == N then put("fin", SHAPES.fin, GOLD, cp(p)) end
        if i == 4 then
            local r = radius(4)
            local hh, pp = math.rad(p.heading), math.rad(p.pitch)
            local x, y, z = -(r + 1.8), 14.5, -r - 0.5
            local e = x * math.cos(hh) + y * math.cos(pp) * math.sin(hh)
            local n = -x * math.sin(hh) + y * math.cos(pp) * math.cos(hh)
            local q = cp(p)
            q.lon = q.lon + e / (111320 * math.cos(math.rad(q.lat)))
            q.lat = q.lat + n / 111320
            q.alt = q.alt + z + y * math.sin(pp)
            q.heading = (t * 60) % 360
            q.alt = lift(q.alt, q.lon, q.lat, PEARL, q.pitch)
            put("pearl", SHAPES.pearl, "#e8fbff", q)
        end
    end
end

local hooked = false
local function hook()
    if hooked then return end
    hooked = true
    local tps = require("plugin.tps")
    tps.on_step(step)
    tps.on_change(function(f)
        if not f or f.id ~= "dragon" then clear() end
    end)
end

local spec = plane.aircraft({
    name = "Dragon",
    -- the whole head, so the flight keeps its beard and whiskers over the water too
    color = GOLD,
    shape = SHAPES.whole.s,
    faces = SHAPES.whole.f,
    face_colors = SHAPES.whole.c,
    span = 30,
    body = 10,
    chase = { 45, 90, 180 },
    chase_start = 2,
    -- ride between the antlers
    eye = { 1, 7 },
    eye_name = "rider",
    handling = {
        max_bank = 50,
        bank_step = 10,
        max_pitch = 30,
        pitch_step = 6,
        turn_rate = 45,
        attitude_tau = 0.6,
        speed_tau = 2.5,
        start_speed = 60,
        min_speed = 25,
        max_speed = 160,
        speed_step = 10,
        cruise = 120,
        fast_step = 20,
        ceiling = 6000,
    },
})
local start = spec.start
spec.start = function(at, old)
    hook()
    return start(at, old)
end
return spec
