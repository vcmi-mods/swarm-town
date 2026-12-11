local Base=require('battleEvent/battleEvent')
local Script=setmetatable({}, {__index=Base});Script.__index=Script
local STATUS='swarm-town.modern:swNeurotoxinStatus'
local COUNTER='swarm-town.modern:swNeurotoxinCounter'
local EXCLUDED={'NON_LIVING','UNDEAD','MECHANICAL','SIEGE_WEAPON','GARGOYLE'}
local function counterBonuses(u) return u:getBonuses({type='BATTLE_EVENT_TRIGGER',subtype=COUNTER}) end
local function clear(s,b,u)
 local bonuses=counterBonuses(u)
 if bonuses:size()>0 then s:removeUnitBonuses(b,u,bonuses) end
end
function Script:onAfterAttack(s,b,u,other,p)
 if self.status then clear(s,b,u);return end
 local key=u:getCreature():getJsonKey()
 if (key~='swarm-town.modern:hydralisk1' and key~='swarm-town.modern:hydralisk2') or not p.ranged then return end
 local targets={}
 local pending={}
 for _,e in ipairs(p.targets or {}) do
  local t=e.unit
  local valid=t and (e.damage or 0)>0 and t:isAlive() and not t:isGhost() and not t:isInvincible() and not t:isCommander() and not t:isTurret() and b:isHostile(u,t)
  if valid then for _,kind in ipairs(EXCLUDED) do if t:hasBonuses({type=kind}) then valid=false;break end end end
  if valid then
   local value=math.min(25,math.max(0,self.val))
   local old=t:getBonusesValue({type='BATTLE_EVENT_TRIGGER',subtype=STATUS})
   if value>0 and old<=value then
    pending[#pending+1]={unit=t,value=value,old=old}
    targets[#targets+1]={unit=t}
   end
  end
 end
 if #targets>0 and s:describeChanges() then s:showBattleAnimation(b,targets,'swarm/spells/neurotoxin','',0.82,false) end
 for _,entry in ipairs(pending) do
  local t,value=entry.unit,entry.value
  if entry.old>0 and entry.old<value then
   local previous=t:getBonuses({type='BATTLE_EVENT_TRIGGER',subtype=STATUS})
   s:removeUnitBonuses(b,t,previous)
  end
  s:addUnitBonus(b,t,{type='BATTLE_EVENT_TRIGGER',subtype=STATUS,val=value,
   duration='N_TURNS',turns=2,sourceType='SPELL_EFFECT',sourceSecondaryID='none',sourceID='swarm-town.modern:neurotoxin',stacking='swarmCreatures.neurotoxin',
   icon='swarm/abilities/neurotoxin-bonus.png',hidden=false,addInfo={status=true}},false)
 end
end
function Script:onBeforeAttack(s,b,u,other,p)
 if not self.status then return end
 clear(s,b,u)
 if p.isCounter then
  s:addUnitBonus(b,u,{type='BATTLE_EVENT_TRIGGER',subtype=COUNTER,val=math.min(25,math.max(0,self.val)),
   duration='ONE_BATTLE',sourceType='OTHER',stacking='swarmCreatures.neuroCounter',hidden=true},false)
 end
end
function Script:onActionFinished(s,b,u) if self.status then clear(s,b,u) end end
return Script
