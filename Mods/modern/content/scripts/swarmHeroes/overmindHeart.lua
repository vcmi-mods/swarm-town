local Base = require('battleEvent/battleEvent')
local Script = setmetatable({}, {__index=Base}); Script.__index=Script
local TYPE='BATTLE_EVENT_TRIGGER'
local TRIGGER='swarm-town.modern:overmindHeartTrigger'
local WATCH='swarm-town.modern:overmindHeartWatch'
local COUNTED='swarm-town.modern:overmindHeartCounted'
local STATUS='swarm-town.modern:overmindHeartStatus'
local function has(u,k) return u:hasBonuses({type=TYPE,subtype=k}) end
local function ordinary(u)
 return u and not u:isGhost() and not u:isCommander() and not u:isTurret() and not u:isClone() and not u:isSummoned() and not u:isAddedInBattle() and not u:hasBonuses({type='SIEGE_WEAPON'})
end
local function carrier(u) return ordinary(u) and u:isAlive() and has(u,TRIGGER) end
local function marker(s,b,u,k)
 s:addUnitBonus(b,u,{type=TYPE,subtype=k,val=1,sourceType='OTHER',duration='ONE_BATTLE',stacking=k,hidden=true},false)
end
function Script:onBattleSetup(s,b,u)
 if not carrier(u) then return end
 for _,v in ipairs(b:getUnitsIf(ordinary)) do
  if v:getSide()~=u:getSide() and not has(v,WATCH) then marker(s,b,v,WATCH) end
 end
end
function Script:onDeath(s,b,u)
 if not ordinary(u) or u:isAlive() or not has(u,WATCH) or has(u,COUNTED) then return end
 local allies=b:getUnitsIf(function(v) return carrier(v) and v:getSide()~=u:getSide() end)
 if #allies==0 then return end
 marker(s,b,u,COUNTED)
 for _,v in ipairs(allies) do
  local old=v:getBonusesValue({type=TYPE,subtype=STATUS})
  local amount=old+2
  for _,stat in ipairs({'attack','defence'}) do
   local key='swarm.overmindHeart.'..stat
   local previous=v:getBonuses({type='PRIMARY_SKILL',subtype=stat}):filter(function(bonus) return bonus:getStacking()==key end)
   if previous:size()>0 then s:removeUnitBonuses(b,v,previous) end
   s:addUnitBonus(b,v,{type='PRIMARY_SKILL',subtype=stat,val=amount,valueType='ADDITIVE_VALUE',sourceType='OTHER',duration='ONE_BATTLE',stacking=key,hidden=true},false)
  end
  local ls=v:getBonuses({type=TYPE,subtype=STATUS})
  if ls:size()>0 then s:removeUnitBonuses(b,v,ls) end
  s:addUnitBonus(b,v,{type=TYPE,subtype=STATUS,val=amount,sourceType='OTHER',duration='ONE_BATTLE',stacking=STATUS,icon='swarm/artifacts/overmindHeart.png',hidden=false},false)
 end
end
return Script
