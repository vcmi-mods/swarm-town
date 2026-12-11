local Base=require('battleEvent/battleEvent')
local H=require('swarmHeroes/common')
local Script=setmetatable({}, {__index=Base});Script.__index=Script
function Script:onAfterAttacked(s,b,u,other,p)
 if self.mode=='adapt' and u:isAlive() and not u:isClone() and not H.value(u,'adapted') then
  local e=self:ownEntry(u,p)
  if e and e.damage>0 then
   H.state(s,b,u,'adapted',p.ranged and 2 or 1,nil,nil,nil,'adapt')
   s:addUnitBonus(b,u,{type='GENERAL_DAMAGE_REDUCTION',subtype=p.ranged and 'damageTypeRanged' or 'damageTypeMelee',val=12,
    sourceType='OTHER',duration='ONE_BATTLE',stacking='swarmHeroes.adaptedArmor',icon='swarm/heroAbilities/adapt-bonus.png',hidden=true},false)
  end
 elseif self.mode=='link' then
  local e=self:ownEntry(u,p);if e then H.transfer(s,b,u,e.damage) end
 end
end
function Script:onAfterAttack(s,b,u,other,p)
 if self.mode~='overload' then return end
 H.clear(s,b,u,'overload')
 H.clear(s,b,u,'overloadOwner')
 if u:isAlive() and not u:isInvincible() and self.val>0 then
  H.animate(s,b,{{unit=u}},'swarm/spells/personal/overload','',1,true)
  s:damageUnit(b,u,self.val)
 end
end
return Script
