local Base = require('battleEvent/battleEvent')
local H = require('swarmHeroes/common')
local Script = setmetatable({}, {__index=Base})
Script.__index = Script
local KEY = 'swarmHeroes.livingCreepRegeneration'
function Script:refresh(server, battle, unit)
 if not H.isSwarm(unit) or not unit:isAlive() or unit:isGhost() then return end
 local own = unit:getBonuses({type='HP_REGENERATION'}):filter(function(b) return b:getStacking()==KEY end)
 local amount = math.max(1, math.floor(unit:getMaxHealth()/5))
 local native = unit:getBonuses({type='HP_REGENERATION'}):filter(function(b) return b:getStacking()~=KEY and b:getStacking()~='swarmCreatures.broodRegeneration' end):totalValue()
 -- Redundant hidden regeneration can hide the innate ability in the creature window.
 if native>=amount then
  if own:size()>0 then server:removeUnitBonuses(battle,unit,own) end
  return
 end
 if own:size()==1 and own:getBonus(1):getVal()==amount then return end
 if own:size()>0 then server:removeUnitBonuses(battle,unit,own) end
 server:addUnitBonus(battle,unit,{
  type='HP_REGENERATION',val=amount,valueType='AT_LEAST',
  sourceType='TERRAIN_OVERLAY',stacking=KEY,duration='ONE_BATTLE',hidden=true
 },false)
end
function Script:onBattleSetup(s,b,u) self:refresh(s,b,u) end
function Script:onBattleStart(s,b,u) self:refresh(s,b,u) end
function Script:onRoundStart(s,b,u) self:refresh(s,b,u) end
function Script:onSpellHit(s,b,u) self:refresh(s,b,u) end
return Script
