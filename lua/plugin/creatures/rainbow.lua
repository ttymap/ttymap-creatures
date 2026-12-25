-- plugin.creatures.rainbow — a great arc of seven bands, its feet on the land.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Rainbow" }

local R, BAND, SINK = 700, 18, 40 -- metres: outer radius, each band's width, centre below the ground
local COLORS = { "#ff3b30", "#ff9500", "#ffd60a", "#34c759", "#0a84ff", "#3f37c9", "#9d4edd" }

local function arc(r)
    local pts = {}
    local spread = math.asin(SINK / r)
    for i = 0, 60 do
        local a = -spread + (math.pi + 2 * spread) * i / 60
        pts[#pts + 1] = { r * math.cos(a), 0, r * math.sin(a) - SINK }
    end
    return pts
end

-- One band, faces both ways so it shows from either side.
local function band(k)
    local s, f = {}, {}
    local outer, mid, inner = arc(R - (k - 1) * BAND), arc(R - (k - 0.5) * BAND), arc(R - k * BAND)
    for i = 2, #outer do
        wire.face(f, { outer[i - 1], outer[i], inner[i], inner[i - 1] })
        wire.face(f, { outer[i - 1], inner[i - 1], inner[i], outer[i] })
        wire.seg(s, outer[i - 1], outer[i])
        wire.seg(s, mid[i - 1], mid[i])
        wire.seg(s, inner[i - 1], inner[i])
    end
    return { s = s, f = f }
end

local SH = {}
for k = 1, #COLORS do
    SH[k] = band(k)
end

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local B = {}
    tps.on_step(function(f, frame)
        local lon, lat, alt, heading = kit.follow(B, f, pinned, 0, 2500, 0, 0.2)
        if not pinned then
            local g = frame and frame:elevation(lon, lat)
            alt = g or (alt - 400)
        end
        for k, c in ipairs(COLORS) do
            sp.put(k, SH[k], c, { lon = lon, lat = lat, alt = alt, heading = heading, pitch = 0, roll = 0 })
        end
    end)
    tps.on_change(function(f)
        if not f then sp.clear() end
    end)
    return tps.creature()
end

return M
