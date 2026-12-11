local Base=require('battleEvent/battleEvent')
local Script=setmetatable({}, {__index=Base});Script.__index=Script
local SOURCE='swarm-town.modern:swBroodRegeneration'
local MONITOR='swarm-town.modern:swBroodRegenerationMonitor'
local STATUS='swarm-town.modern:swBroodRegenerationStatus'
local KEY='swarmCreatures.broodRegeneration'
local EXCLUDED={'NON_LIVING','MECHANICAL','SIEGE_WEAPON','UNDEAD','GARGOYLE'}
local function active(u)
 return u and u:isAlive() and not u:isGhost() and not u:isCommander() and not u:isTurret()
end
local function source(u)
 return active(u) and u:getCreature():getJsonKey()=='swarm-town.modern:queen2' and u:hasBonuses({type='BATTLE_EVENT_TRIGGER',subtype=SOURCE})
end
local function eligible(u)
 if not active(u) then return false end
 for _,kind in ipairs(EXCLUDED) do if u:hasBonuses({type=kind}) then return false end end
 return true
end
local function auraBonuses(u)
 return u:getBonuses({type='HP_REGENERATION'}):filter(function(v) return v:getStacking()==KEY end)
end
local function statusBonuses(u) return u:getBonuses({type='BATTLE_EVENT_TRIGGER',subtype=STATUS}) end
local function clear(s,b,u)
 for _,ls in ipairs({auraBonuses(u),statusBonuses(u)}) do if ls:size()>0 then s:removeUnitBonuses(b,u,ls) end end
end
local function nearestSource(b,u,sources)
 if not eligible(u) then return nil end
 local best=nil
 for _,q in ipairs(sources or b:getUnitsIf(source)) do
  if q:unitID()~=u:unitID() and not b:isHostile(q,u) and b:isMeleeAttackPossible(q,u) and (not best or q:unitID()<best:unitID()) then best=q end
 end
 return best
end
function Script:watch(s,b,units)
 for _,u in ipairs(units or b:getUnitsIf(function(v) return not v:isGhost() end)) do
  if not u:hasBonuses({type='BATTLE_EVENT_TRIGGER',subtype=MONITOR}) then
   s:addUnitBonus(b,u,{type='BATTLE_EVENT_TRIGGER',subtype=MONITOR,val=1,sourceType='OTHER',stacking='swarmCreatures.broodObserver',duration='ONE_BATTLE',hidden=true,addInfo={monitor=true}},false)
  end
 end
end
function Script:refreshUnit(s,b,u,sources)
 local q=nearestSource(b,u,sources)
 if not q then clear(s,b,u);return end
 local percent=math.min(25,q:getBonusesValue({type='BATTLE_EVENT_TRIGGER',subtype=SOURCE}))
 local amount=math.max(1,math.floor(u:getMaxHealth()*percent/100))
 local other=u:getBonuses({type='HP_REGENERATION'}):filter(function(v) return v:getStacking()~=KEY end):totalValue()
 if percent<=0 or other>=amount then clear(s,b,u);return end
 local own=auraBonuses(u)
 if own:size()~=1 or own:getBonus(1):getVal()~=amount then
  if own:size()>0 then s:removeUnitBonuses(b,u,own) end
  s:addUnitBonus(b,u,{type='HP_REGENERATION',val=amount,valueType='AT_LEAST',sourceType='CREATURE_ABILITY',sourceID='swarm-town.modern:queen2',stacking=KEY,duration='ONE_BATTLE',hidden=true},false)
 end
 local visible=statusBonuses(u)
 if visible:size()~=1 or visible:getBonus(1):getVal()~=percent then
  if visible:size()>0 then s:removeUnitBonuses(b,u,visible) end
  s:addUnitBonus(b,u,{type='BATTLE_EVENT_TRIGGER',subtype=STATUS,val=percent,sourceType='OTHER',stacking='swarmCreatures.broodRegenStatus',duration='ONE_BATTLE',icon='swarm/abilities/broodRegeneration-bonus.png',hidden=false},false)
 end
end
function Script:refreshAll(s,b)
 -- A handler runs serially. Its own regeneration/observer bonuses cannot move or spawn units.
 -- Keep one local snapshot instead of querying the engine again for every target.
 local units=b:getUnitsIf(function(v) return not v:isGhost() end)
 local sources={}
 for _,u in ipairs(units) do if source(u) then sources[#sources+1]=u end end
 self:watch(s,b,units)
 for _,u in ipairs(units) do self:refreshUnit(s,b,u,sources) end
 return units,sources
end
function Script:pulse(s,b,u)
 local units,sources=self:refreshAll(s,b)
 if not source(u) or not s:describeChanges() then return end
 local targets={}
 for _,t in ipairs(units) do
  local q=nearestSource(b,t,sources)
  if q and q:unitID()==u:unitID() and auraBonuses(t):size()>0 and t:getFirstHPleft()<t:getMaxHealth() then targets[#targets+1]={unit=t} end
 end
 if #targets>0 then s:showBattleAnimation(b,targets,'swarm/spells/broodRegeneration','',1,false) end
end
function Script:onBattleSetup(s,b,u) if not self.monitor then self:refreshAll(s,b) end end
function Script:onBattleStart(s,b,u) if not self.monitor then self:pulse(s,b,u) end end
function Script:onRoundStart(s,b,u) if self.monitor then self:refreshUnit(s,b,u) else self:pulse(s,b,u) end end
function Script:onAfterMove(s,b,u) if self.monitor then self:refreshAll(s,b) end end
function Script:onActionFinished(s,b,u) if self.monitor then self:refreshAll(s,b) end end
function Script:onDeath(s,b,u) if self.monitor then self:refreshAll(s,b) end end
function Script:onSpellHit(s,b,u) if self.monitor then self:refreshAll(s,b) end end
return Script
