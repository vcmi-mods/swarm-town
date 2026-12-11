local Base=require('battleEvent/battleEvent')
local Script=setmetatable({}, {__index=Base});Script.__index=Script
local function clear(s,b,u)
 local bonuses=u:getBonuses({type='BATTLE_EVENT_TRIGGER',subtype='swarm-town.modern:swNeurotoxinCounter'})
 if bonuses:size()>0 then s:removeUnitBonuses(b,u,bonuses) end
end
function Script:onAfterAttack(s,b,u) clear(s,b,u) end
function Script:onActionFinished(s,b,u) clear(s,b,u) end
return Script
