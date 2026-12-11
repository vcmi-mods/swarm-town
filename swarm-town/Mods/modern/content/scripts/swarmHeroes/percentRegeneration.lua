local Base = require('battleEvent/battleEvent')
local H = require('swarmHeroes/common')
local Script = setmetatable({}, {__index=Base})
Script.__index = Script
local KEY = 'swarmHeroes.chitinRegeneration'
local TRIGGER = 'swarm-town.modern:swChitinRegeneration'

function Script:refresh(server, battle, unit)
 if not H.isSwarm(unit) or not unit:isAlive() or unit:isGhost() then return end
 local percent = unit:getBonuses({type='BATTLE_EVENT_TRIGGER',subtype=TRIGGER}):totalValue()
 local own = unit:getBonuses({type='HP_REGENERATION'}):filter(function(b) return b:getStacking()==KEY end)
 if percent<=0 then
  if own:size()>0 then server:removeUnitBonuses(battle,unit,own) end
  return
 end
 local amount = math.max(1,math.floor(unit:getMaxHealth()*math.min(percent,100)/100))
 if own:size()==1 and own:getBonus(1):getVal()==amount then return end
 if own:size()>0 then server:removeUnitBonuses(battle,unit,own) end
 -- Native regeneration heals the wounded top creature before its first turn,
 -- caps healing at missing HP, and cannot resurrect or heal again after Wait.
 -- AT_LEAST prevents addition to Living Creep's percentage healing.
 server:addUnitBonus(battle,unit,{
  type='HP_REGENERATION',val=amount,valueType='AT_LEAST',
  sourceType='OTHER',stacking=KEY,duration='ONE_BATTLE',hidden=true
 },false)
end
function Script:onBattleSetup(s,b,u) self:refresh(s,b,u) end
function Script:onBattleStart(s,b,u) self:refresh(s,b,u) end
function Script:onRoundStart(s,b,u) self:refresh(s,b,u) end
function Script:onSpellHit(s,b,u) self:refresh(s,b,u) end
return Script
