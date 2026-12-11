local Base = require("spells/spellEffect")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

-- Keep the exact clicked hex, not the individual units within the splash radius.
-- The stock damage effect independently selects and damages the affected units.
function Script:transformTarget(mechanics, aimPoint, spellTarget)
    local aim = aimPoint[1]
    if aim and aim.hex and aim.hex:isValid() then
        return {{hex = aim.hex}}
    end
    return {}
end

function Script:applicableTarget(mechanics, problem, target)
    return #target > 0
end

function Script:apply(mechanics, server, target)
    if #target == 0 or not server:describeChanges() then return end
    local battle = mechanics:getBattle()
    -- Non-deferred packet waits for the falling frames to finish on the client.
    server:showBattleAnimation(battle, target, "swarm/spells/bilefall", "", 1, false)
    -- The next native damage packet begins the splash and the target hit/death together.
    server:showBattleAnimation(battle, target, "swarm/spells/bileimpact", "swarm/CorrosiveBileHit.wav", 1, true)
end

return Script
