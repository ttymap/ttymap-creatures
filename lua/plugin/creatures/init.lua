-- plugin.creatures — creatures for ttymap's 3D view. "Creatures" in the `:`
-- palette lists them: a creature flies beside your aircraft, "Show all
-- ahead" holds them in a row in front of the camera, "Tour" sets them out
-- in a row ahead and flies the camera round each in turn.

local M = {}

local KINDS = {
    "dragon",
    "blue_whale",
    "whale",
    "wyvern",
    "phoenix",
    "cranes",
    "kraken",
    "pegasus",
    "griffin",
    "mantas",
    "airship",
    "sky_ship",
    "mothership",
    "balloons",
    "fireworks",
    "aurora",
    "meteors",
    "tornado",
    "thundercloud",
    "rainbow",
    "sakura",
    "sky_castle",
    "torii",
    "robot",
    "buddha",
}
-- Here, so that the list loads no model: they draw with the flight plugin.
local NAMES = {
    dragon = "Dragon",
    blue_whale = "Blue whale",
    whale = "Whale",
    wyvern = "Wyvern",
    phoenix = "Phoenix",
    cranes = "Cranes",
    kraken = "Kraken",
    pegasus = "Pegasus",
    griffin = "Griffin",
    mantas = "Manta rays",
    airship = "Airship",
    sky_ship = "Sky ship",
    mothership = "Mothership",
    balloons = "Balloons",
    fireworks = "Fireworks",
    aurora = "Aurora",
    meteors = "Meteors",
    tornado = "Tornado",
    thundercloud = "Thundercloud",
    rainbow = "Rainbow",
    sakura = "Sakura",
    sky_castle = "Sky castle",
    torii = "Floating torii",
    robot = "Giant robot",
    buddha = "Great Buddha",
}
-- The ones the row holds: the rest are too big for it, or not a thing to line up.
local LINED = { "dragon", "blue_whale", "whale", "wyvern", "phoenix", "cranes" }
-- Metres right of the row's centre; each faces right, along the row.
local ROW = { dragon = -220, blue_whale = -140, whale = -50, wyvern = 40, phoenix = 130, cranes = 200 }
local AHEAD, ABOVE = 250, 120

-- The creatures beside the aircraft, by kind.
local company = {}

local function companion(kind)
    local with = company[kind]
    if with then
        for _, h in ipairs(with.hooks) do
            h:remove()
        end
        with.creature.clear()
        company[kind] = nil
        return
    end
    local tps = require("plugin.tps")
    local creature = require("plugin.creatures." .. kind).new(false)
    company[kind] = {
        creature = creature,
        hooks = {
            tps.on_step(function(f, frame) creature.step(f, frame) end),
            tps.on_change(function(f)
                if not f then creature.clear() end
            end),
        },
    }
end

local function offset(lon, lat, heading, right, ahead)
    local h = math.rad(heading)
    local east = right * math.cos(h) + ahead * math.sin(h)
    local north = -right * math.sin(h) + ahead * math.cos(h)
    return lon + east / (111320 * math.cos(math.rad(lat))), lat + north / 111320
end

local show

local function gallery()
    if show then
        show.tick:remove()
        for _, e in ipairs(show.row) do
            e.creature.clear()
        end
        show = nil
        return
    end
    local cam = ttymap.map.camera()
    local clon, clat = offset(cam.lon, cam.lat, cam.heading, 0, AHEAD)
    show = { row = {} }
    for _, kind in ipairs(LINED) do
        local lon, lat = offset(cam.lon, cam.lat, cam.heading, ROW[kind], AHEAD)
        show.row[#show.row + 1] = {
            creature = require("plugin.creatures." .. kind).new(true),
            lon = lon,
            lat = lat,
            heading = (cam.heading + 90) % 360,
        }
    end
    show.tick = ttymap.on_tick(function(frame, dt)
        -- the row floats above the ground under its centre, once that loads
        if not show.alt then
            local ground = frame:elevation(clon, clat)
            if not ground then return end
            show.alt = ground + ABOVE
        end
        dt = math.min(dt or 0.04, 0.1)
        for _, e in ipairs(show.row) do
            e.creature.step({
                id = "creatures",
                lon = e.lon,
                lat = e.lat,
                alt = show.alt,
                heading = e.heading,
                pitch = 0,
                roll = 0,
                speed = 0,
                span = 10,
                dt = dt,
            }, frame)
        end
    end)
end

-- The tour's stops, in a row across the camera's view: how far round each
-- the camera flies, metres above the row's height (or `ground` to stand on
-- the land, the camera then `look` metres up), and a line about each.
local STOPS = {
    { "dragon", 230, 60, nil, "Dragon: a jade dragon, claws held forward around its pearl" },
    { "blue_whale", 80, 10, nil, "Blue whale: 30 m, throat pleats, and a tall blow every 15 s" },
    { "whale", 110, 10, nil, "Whale: long flippers, beating its flukes" },
    { "kraken", 160, 10, nil, "Kraken: a giant squid, arms flaring and closing as it jets" },
    { "mantas", 80, 0, nil, "Manta rays: five, gliding in a loose school" },
    { "wyvern", 80, 20, nil, "Wyvern: bat wings, and fire now and then" },
    { "phoenix", 70, 20, nil, "Phoenix: wings tipped with flame, five long plumes" },
    { "pegasus", 45, 10, nil, "Pegasus: a winged horse galloping on the air" },
    { "griffin", 45, 10, nil, "Griffin: an eagle's head and wings on a lion's body" },
    { "cranes", 80, 10, nil, "Cranes: seven red-crowned cranes in a V" },
    { "sakura", 260, 0, nil, "Sakura: a swirl of cherry petals on the wind" },
    { "balloons", 330, 0, nil, "Balloons: a festival drifting at different heights" },
    { "sky_ship", 130, 30, nil, "Sky ship: three masts, and wings to sail the sky" },
    { "airship", 240, 130, nil, "Airship: 120 m, turning propellers and blinking lights" },
    { "torii", 130, 40, nil, "Floating torii: a vermilion gate on a slab of stone" },
    { "sky_castle", 340, 90, nil, "Sky castle: an island of rock with a waterfall off its rim" },
    { "mothership", 520, 300, nil, "Mothership: a vast saucer and its beam" },
    { "robot", 200, 0, 35, "Giant robot: striding, arms swinging" },
    { "buddha", 170, 0, 25, "Great Buddha: seated on a lotus throne" },
    { "tornado", 1000, 0, 320, "Tornado: a twisting funnel from a dark cloud" },
    { "fireworks", 450, 120, nil, "Fireworks: shells that burst into chrysanthemums" },
    { "rainbow", 1500, 0, 330, "Rainbow: seven bands, its feet on the land" },
    { "thundercloud", 1500, 0, 450, "Thundercloud: an anvil-topped storm, lightning forking to the ground" },
}
local ROW_AHEAD = 700
local ORBIT, MOVE, SWEEP = 10, 3, 120 -- seconds round each, seconds between, degrees round

local tour

local function stop_tour()
    tour.tick:remove()
    for _, e in ipairs(tour.stops) do
        e.creature.clear()
    end
    tour = nil
end

-- Where the camera stands for stop `e`, `b` degrees round it from north.
local function eye(e, b)
    local d = math.rad(b)
    return {
        lon = e.lon + e.radius * math.sin(d) / (111320 * math.cos(math.rad(e.lat))),
        lat = e.lat + e.radius * math.cos(d) / 111320,
        alt = e.eye,
        heading = (b + 180) % 360,
    }
end

local function start_tour()
    if tour then return stop_tour() end
    if show then gallery() end
    local cam = ttymap.map.camera()
    local clon, clat = offset(cam.lon, cam.lat, cam.heading, 0, ROW_AHEAD)
    tour = { stops = {}, t = 0, heading = cam.heading, at = 0 }
    -- side by side, each as far from the last as both their sizes
    local x, prev = 0, nil
    for _, s in ipairs(STOPS) do
        if prev then x = x + (prev + s[2]) * 0.75 end
        prev = s[2]
        tour.stops[#tour.stops + 1] = { kind = s[1], x = x, radius = s[2], up = s[3], look = s[4], line = s[5] }
    end
    for _, e in ipairs(tour.stops) do
        e.lon, e.lat = offset(cam.lon, cam.lat, cam.heading, e.x - x / 2, ROW_AHEAD)
        e.creature = require("plugin.creatures." .. e.kind).new(true)
    end
    tour.tick = ttymap.on_tick(function(frame, dt)
        if not tour.ground then
            tour.ground = frame:elevation(clon, clat)
            if not tour.ground then return end
        end
        for _, e in ipairs(tour.stops) do
            if not e.alt then
                if e.look then
                    local g = frame:elevation(e.lon, e.lat)
                    if g then
                        e.alt, e.eye = g, g + e.look
                    end
                else
                    e.alt = tour.ground + ABOVE + e.up
                    e.eye = e.alt
                end
            end
        end
        dt = math.min(dt or 0.04, 0.1)
        for _, e in ipairs(tour.stops) do
            if e.alt then
                e.creature.step({
                    id = "creatures",
                    lon = e.lon,
                    lat = e.lat,
                    alt = e.alt,
                    heading = (tour.heading + 90) % 360,
                    pitch = 0,
                    roll = 0,
                    speed = 0,
                    span = 10,
                    dt = dt,
                }, frame)
            end
        end
        local i = math.floor(tour.t / (ORBIT + MOVE)) + 1
        if i > #tour.stops then return stop_tour() end
        local e = tour.stops[i]
        if not e.eye or (i > 1 and not tour.stops[i - 1].eye) then return end
        tour.t = tour.t + dt
        local leg = ORBIT + MOVE
        local u = tour.t - (i - 1) * leg
        if tour.at ~= i then
            tour.at = i
            ttymap.notify(e.line)
        end
        local from = tour.heading + 150
        local p
        if u < MOVE and i > 1 then
            local a, b = eye(tour.stops[i - 1], from + SWEEP), eye(e, from)
            local k = u / MOVE
            k = k * k * (3 - 2 * k)
            p = {
                lon = a.lon + (b.lon - a.lon) * k,
                lat = a.lat + (b.lat - a.lat) * k,
                alt = a.alt + (b.alt - a.alt) * k,
                heading = (a.heading + ((b.heading - a.heading + 540) % 360 - 180) * k) % 360,
            }
        else
            local s = i > 1 and MOVE or 0
            p = eye(e, from + SWEEP * (u - s) / (leg - s))
        end
        ttymap.map.set_camera({
            mode = "3d",
            lon = p.lon,
            lat = p.lat,
            alt = p.alt,
            eye = true,
            sea = true,
            heading = p.heading,
            pitch = 90,
        })
    end)
end

-- The list's rows for `query`, those that begin with it first.
local function rows(query)
    query = query:lower()
    local all = {
        { label = "Tour", hint = tour and "on", run = start_tour },
        { label = "Show all ahead", hint = show and "on", run = gallery },
    }
    for _, kind in ipairs(KINDS) do
        all[#all + 1] = {
            label = NAMES[kind],
            hint = company[kind] and "with you",
            run = function() companion(kind) end,
        }
    end
    local first, rest = {}, {}
    for _, row in ipairs(all) do
        local at = row.label:lower():find(query, 1, true)
        if at then table.insert(at == 1 and first or rest, row) end
    end
    return table.move(rest, 1, #rest, #first + 1, first)
end

local function open()
    local found = rows("")
    ttymap.palette.open({
        prompt = "creatures> ",
        filter = function(query) found = rows(query) end,
        items = function()
            local out = {}
            for i, row in ipairs(found) do
                out[i] = { label = row.label, hint = row.hint or "" }
            end
            return out
        end,
        execute = function(idx)
            if found[idx] then found[idx].run() end
        end,
    })
end

-- Is the flight on but not loaded yet? On a first start ttymap.pack
-- fetches it in the background, maybe after this plugin.
local function coming()
    for _, p in ipairs(require("ttymap.pack").list().packages) do
        for _, plugin in ipairs(p.plugins) do
            if plugin.name == "tps" and plugin.state == "waiting" and p.state ~= "failed" then return true end
        end
    end
    return false
end

function M.setup()
    local wait
    wait = ttymap.on_tick(function()
        local tps = package.loaded["plugin.tps"]
        if not tps and coming() then return end
        wait:remove()
        if tps then tps.bring("plugin.creatures.aircraft.dragon") end
    end)
    ttymap.register_palette_command({ label = "Creatures", invoke = open })
end

return M
