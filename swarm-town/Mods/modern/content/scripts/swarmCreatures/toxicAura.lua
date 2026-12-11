local ToxinHealth = require('swarmCreatures/toxinHealth')
local Base = require('battleEvent/battleEvent')
local Script = setmetatable({}, {__index=Base})
Script.__index = Script
local SOURCE = 'swarm-town.modern:swToxicAura'
local MONITOR = 'swarm-town.modern:swToxicAuraMonitor'
local STACK = 'swarm-town.modern:toxinHealth'
local ICON = 'swarm/abilities/toxicAura-bonus.png'
local EXCLUDED = {'NON_LIVING','MECHANICAL','SIEGE_WEAPON','UNDEAD','GARGOYLE'}

local LAYERS={
 {'swarm/spells/toxicAuraVeil',0.12},
 {'swarm/spells/toxicAuraMist',0.27},
 {'swarm/spells/toxicAuraRoll',0.49},
 {'swarm/spells/toxicAura',0.78}
}

local function active(u)
 return u and u:isAlive() and not u:isGhost() and not u:isCommander() and not u:isTurret()
end
local function bearer(u)
 return active(u) and u:getCreature():getJsonKey()=='swarm-town.modern:ultralisk2'
  and u:hasBonuses({type='BATTLE_EVENT_TRIGGER',subtype=SOURCE})
end
local function eligible(b,source,target)
 if not active(target) or target:isInvincible() or not b:isHostile(source,target)
  or not b:isMeleeAttackPossible(source,target) then return false end
 for _,kind in ipairs(EXCLUDED) do
  if target:hasBonuses({type=kind}) then return false end
 end
 return true
end
function Script:watch(s,b,units)
 for _,u in ipairs(units or b:getUnitsIf(active)) do
  if not u:hasBonuses({type='BATTLE_EVENT_TRIGGER',subtype=MONITOR}) then
   s:addUnitBonus(b,u,{type='BATTLE_EVENT_TRIGGER',subtype=MONITOR,val=1,
    sourceType='OTHER',stacking='swarmCreatures.toxicAuraMonitor',
    duration='ONE_BATTLE',hidden=true,addInfo={monitor=true}},false)
  end
 end
end
local function toxinStrength(source,target)
 local percent=math.min(5,source:getBonusesValue({type='BATTLE_EVENT_TRIGGER',subtype=SOURCE}))
 if percent<=0 then return false end
 local toxins=target:getBonuses({type='STACK_HEALTH'}):filter(function(v) return v:getStacking()==STACK end)
 for i=1,toxins:size() do
  local v=toxins:getBonus(i)
  if v:getVal() < -percent then return false end
  if v:getVal()==-percent and v:getSourceID()=='swarm-town.modern:noxious' and v:getTurnsRemain()>=3 then return false end
 end
 return percent
end
local function addToxin(s,b,target,percent)
 -- Same source is updated in place. The shared stacking group selects the
 -- strongest absolute percentage, including the Infestor's 10% infection.
 s:addUnitBonus(b,target,{type='STACK_HEALTH',val=-percent,valueType='PERCENT_TO_ALL',
  duration='N_TURNS',turns=3,sourceType='SPELL_EFFECT',sourceSecondaryID='none',sourceID='swarm-town.modern:noxious',
  stacking=STACK,icon=ICON,hidden=false},false)
 ToxinHealth.clampHealth(s,b,target)
end
function Script:pulse(s,b)
 -- Reuse the same local roster for observers, sources and targets.
 local units=b:getUnitsIf(active)
 local sources={}
 for _,u in ipairs(units) do if bearer(u) then sources[#sources+1]=u end end
 self:watch(s,b,units)
 local targets={}
 local amounts={}
 local marked={}
 for _,source in ipairs(sources) do
  for _,target in ipairs(units) do
   if not marked[target:unitID()] and eligible(b,source,target) then
    local percent=toxinStrength(source,target)
    if percent then
     marked[target:unitID()]=true
     targets[#targets+1]={unit=target}
     amounts[#targets]=percent
    end
   end
  end
 end
 for i,destination in ipairs(targets) do
  if i==#targets and s:describeChanges() then
   -- Bind all opacity masks to the same real update, once for the entire pulse.
   for _,layer in ipairs(LAYERS) do
    s:showBattleAnimation(b,targets,layer[1],'',layer[2],true)
   end
  end
  addToxin(s,b,destination.unit,amounts[i])
 end
end
function Script:onBattleSetup(s,b,u) if not self.monitor then self:watch(s,b) end end
function Script:onBattleStart(s,b,u) if not self.monitor and bearer(u) then self:pulse(s,b) end end
function Script:onRoundStart(s,b,u) if not self.monitor and bearer(u) then self:pulse(s,b) end end
function Script:onAfterMove(s,b,u) if self.monitor then self:pulse(s,b) end end
function Script:onActionFinished(s,b,u) if self.monitor then self:pulse(s,b) end end
return Script
