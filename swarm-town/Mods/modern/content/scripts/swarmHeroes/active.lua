local Base=require('spells/unitEffect')
local Sacrifice=require('spells/sacrifice')
local H=require('swarmHeroes/common')
local Script=setmetatable({}, {__index=Base});Script.__index=Script
local owners={disperse='eltriks',cocoon='areks',sever='gorn',link='izsha',overload='stukov',returnLife='tister'}
function Script:allowed(m)
 return H.hero(m,owners[self.mode]) and (not self.once or not H.used(m:getBattle(),m:getCasterColor(),'used.'..self.mode))
end
function Script:isValidTarget(m,u)
 if not self:allowed(m) then return false end
 if self.mode=='returnLife' then
  return H.isSwarm(u) and not u:isClone() and u:getOwner()==m:getCasterColor()
   and m:getBattle():getUnitController(u)==m:getCasterColor() and Sacrifice.isValidTarget(self,m,u)
 end
 if not u:isValidTarget(false) then return false end
 if self.mode=='sever' or self.mode=='overload' then return u:getOwner()~=m:getCasterColor() end
 return H.isSwarm(u) and not u:isClone() and u:getOwner()==m:getCasterColor() and m:getBattle():getUnitController(u)==m:getCasterColor()
end
local function validDonor(self,m,u,d)
 return d and d:unitID()~=u:unitID() and d:isAlive() and not d:isGhost() and not d:isClone()
  and not d:isInvincible() and H.isSwarm(d) and d:getOwner()==m:getCasterColor()
  and m:getBattle():getUnitController(d)==m:getCasterColor() and self:isReceptive(m,d)
  and (self.mode~='returnLife' or d:getAvailableHealth()>1)
end
local function needsDonor(self) return self.mode=='link' or self.mode=='returnLife' end
local function hasDonor(self,m,u)
 return #m:getBattle():getUnitsIf(function(d) return validDonor(self,m,u,d) end)>0
end
function Script:applicableGeneral(m,p)
 if not self:allowed(m) then return false end
 return #m:getBattle():getUnitsIf(function(u)
  return self:isValidTarget(m,u) and self:isReceptive(m,u) and (not needsDonor(self) or hasDonor(self,m,u))
 end)>0
end
function Script:adjustTargetTypes(m,types)
 if self.mode=='link' or self.mode=='returnLife' then return Sacrifice.adjustTargetTypes(self,m,types) end
 return types
end
function Script:transformTarget(m,aim,target)
 if self.mode=='link' or self.mode=='returnLife' then return Sacrifice.transformTarget(self,m,aim,target) end
 return Base.transformTarget(self,m,aim,target)
end
function Script:filterTarget(m,target)
 if self.mode=='link' or self.mode=='returnLife' then
  if #target<2 then return target end
  if self:applicableTarget(m,nil,target) then return target else return {} end
 end
 return Base.filterTarget(self,m,target)
end
function Script:applicableTarget(m,p,target)
 if not self:allowed(m) then return false end
 local u=target[1] and target[1].unit
 if not u or not self:isValidTarget(m,u) or not self:isReceptive(m,u) then return false end
 if self.mode=='link' or self.mode=='returnLife' then
  if #target==1 then return hasDonor(self,m,u) end
  return validDonor(self,m,u,target[2].unit)
 end
 return true
end
function Script:describeTargetStep(m,partial,hex)
 if #partial~=1 or (self.mode~='link' and self.mode~='returnLife') then return nil end
 return {cursor='combatSacrifice',text={append={'spell.swarm-town.modern.'..(self.mode=='link' and 'swHeroLink' or 'swHeroReturn')..'.description.none'}},blockedText={append={'core.genrltxt.543'}}}
end
function Script:getHealLevel() return ENUM.HealLevel.resurrect end
function Script:getHealPower() return ENUM.HealPower.permanent end
function Script:getHealthChange(m,target)
 if self.mode~='returnLife' then return Base.getHealthChange(self,m,target) end
 local u=target[1] and target[1].unit;local d=target[2] and target[2].unit
 if not u or not d then return {hpDelta=0,unitsDelta=0} end
 local n=math.min(u:getTotalHealth()-u:getAvailableHealth(),d:getAvailableHealth()-1)
 local copy=u:copy();local hp,count=copy:heal(math.max(0,n),self:getHealLevel(),self:getHealPower())
 return {hpDelta=hp,unitsDelta=count,unitType=u:getCreature()}
end
function Script:apply(m,s,target)
 if not self:applicableTarget(m,nil,target) then return end
 local b=m:getBattle();local owner=m:getCasterColor();local u=target[1] and target[1].unit
 if not u then return end
 if self.mode=='disperse' then
  local visualTargets={}
  for _,v in ipairs(H.units(b,owner,true)) do
   if H.isSwarm(v) and b:getUnitController(v)==owner then visualTargets[#visualTargets+1]={unit=v} end
  end
  H.animate(s,b,visualTargets,'swarm/spells/personal/disperse','',1,false)
  for _,v in ipairs(H.units(b,owner,true)) do
   if H.isSwarm(v) and b:getUnitController(v)==owner then H.bonus(s,b,v,'disperseMagic','SPELL_DAMAGE_REDUCTION',25,'any',1,'disperse');H.bonus(s,b,v,'disperseCounter','NO_RETALIATION',1,nil,1) end
  end
 elseif self.mode=='cocoon' then
  H.animate(s,b,{{unit=u}},'swarm/spells/personal/cocoon','',1,false)
  H.state(s,b,u,'cocoon',1,1,nil,nil,'cocoon')
  H.bonus(s,b,u,'cocoonInactive','NOT_ACTIVE',1,nil,1);H.bonus(s,b,u,'cocoonCounter','NO_RETALIATION',1,nil,1)
 elseif self.mode=='sever' then
  H.animate(s,b,{{unit=u}},'swarm/spells/personal/sever','',1,false)
  for _,stat in ipairs({'attack','defence'}) do
   local n=0
   for _,src in ipairs({ENUM.BonusSource.heroBaseSkill,ENUM.BonusSource.artifact,ENUM.BonusSource.heroSpecial}) do n=n+u:getBonusesValue({type='PRIMARY_SKILL',subtype=stat,sourceType=src}) end
   H.bonus(s,b,u,'sever.'..stat,'PRIMARY_SKILL',-math.max(0,n),stat,1,'sever')
  end
 elseif self.mode=='overload' then
  -- Native effect value: 20 * effective spell power + 20. Snapshot target protection at cast.
  local amount=math.max(0,m:adjustEffectValue(u))
  if amount<=0 then return end
  for _,v in ipairs(b:getUnitsIf(function(v) return H.value(v,'overloadOwner')==owner+1 end)) do H.clear(s,b,v,'overload');H.clear(s,b,v,'overloadOwner') end
  H.animate(s,b,{{unit=u}},'swarm/spells/personal/overload','',1,false)
  H.state(s,b,u,'overload',amount,2,'swHeroEvents',{mode='overload'},'overload');H.state(s,b,u,'overloadOwner',owner+1,2)
 elseif self.mode=='link' then
  local d=target[2] and target[2].unit;if not d then return end
  H.animate(s,b,{{unit=u},{unit=d}},'swarm/spells/personal/link','',1,false)
  for _,v in ipairs(H.units(b,owner,false)) do H.clear(s,b,v,'link') end
  H.state(s,b,u,'link',d:unitID(),2,'swHeroEvents',{mode='link'},'link')
 elseif self.mode=='returnLife' then
  local d=target[2] and target[2].unit;if not d then return end
  local amount=math.max(0,math.min(u:getTotalHealth()-u:getAvailableHealth(),d:getAvailableHealth()-1))
  if amount==0 then return end
  H.animate(s,b,{{unit=u}},'swarm/spells/personal/return','',0.5,true)
  local restored=s:healUnit(b,u,amount,self:getHealLevel(),self:getHealPower())
  if restored>0 then
   H.animate(s,b,{{unit=d}},'swarm/spells/personal/returnDonor','',1,true)
   s:damageUnit(b,d,restored)
  end
 end
 if self.once then H.use(s,b,owner,'used.'..self.mode) end
end
return Script
