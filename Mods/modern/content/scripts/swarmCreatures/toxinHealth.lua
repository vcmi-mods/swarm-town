local Timed = require("spells/timed")
local Script = setmetatable({}, {__index = Timed})
Script.__index = Script

-- A health modifier changes the maximum immediately. The engine keeps the
-- leading creature's previous HP, which can put it above the new maximum.
function Script.clampHealth(server, battle, unit)
    local excess = unit:getFirstHPleft() - unit:getMaxHealth()
    if excess <= 0 then return end
    local state = unit:copy()
    state:damage(excess)
    server:changeUnit(battle, state, -excess)
end

function Script:apply(mechanics, server, target)
    local battle = mechanics:getBattle()
    local strength = self.bonus.stackHealth.val
    for _, destination in ipairs(target) do
        local unit = destination.unit
        if unit and unit:isAlive() then
            local toxins = unit:getBonuses({type = "STACK_HEALTH"}):filter(function(bonus)
                return bonus:getStacking() == "swarm-town.modern:toxinHealth"
            end)
            local stronger = toxins:filter(function(bonus) return bonus:getVal() < strength end)
            if stronger:size() == 0 then
                local weaker = toxins:filter(function(bonus) return bonus:getVal() > strength end)
                if weaker:size() > 0 then server:removeUnitBonuses(battle, unit, weaker) end
                Timed.apply(self, mechanics, server, {destination})
                Script.clampHealth(server, battle, unit)
            end
        end
    end
end

return Script
