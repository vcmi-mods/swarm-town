local Script=setmetatable({}, {__index=Base});Script.__index=Script
local H=require('swarmHeroes/common')
Script:declareBonus("BATTLE_EVENT_TRIGGER")
function Script:calculate(b,info)
 local r=Base.calculate(self,b,info)
 local at=self:hasBonusOfType(info.attackerBonuses,"BATTLE_EVENT_TRIGGER")
 local dt=self:hasBonusOfType(info.defenderBonuses,"BATTLE_EVENT_TRIGGER")
 if not at and not dt then return r end
 local numerator,denominator=1,1
 local a,d=info.attacker,info.defender
 if at and a:hasBonuses({type='BATTLE_EVENT_TRIGGER',subtype='swarm-town.modern:swRaptorRegrowth'}) then
  numerator=numerator*(100+math.min(20,math.floor(a:getCount()/10)));denominator=denominator*100
 end
 if at and not info.shooting and a:hasBonuses({type='BATTLE_EVENT_TRIGGER',subtype='swarm-town.modern:swHeroHunt'}) then
  local attackerID=a:unitID()
  local owner=a:getOwner()
  local controller=b:getUnitController(a)
  for _,u in ipairs(b:getUnitsIf(function(u) return u:isAlive() and u:unitID()~=attackerID and u:getOwner()==owner and H.isSwarm(u) and b:getUnitController(u)==controller end)) do
   if b:isMeleeAttackPossible(u,d) then numerator=numerator*110;denominator=denominator*100;break end
  end
 end
 if dt and H.value(d,'mark')==a:getOwner()+1 and H.isSwarm(a) then numerator=numerator*115;denominator=denominator*100 end
 local attackN,attackD=numerator,denominator
 if dt and H.value(d,'cocoon') then numerator=numerator*60;denominator=denominator*100 end
 local donor=dt and H.donor(b,d) or nil
 if numerator~=denominator or donor then
  local function scale(n)
   if n<=0 then return 0 end
   n=math.max(1,math.floor(n*numerator/denominator))
   if donor then n=n-math.min(math.floor(n/5),donor:getAvailableHealth()) end
   return n
  end
  r.damage.min=scale(r.damage.min);r.damage.max=scale(r.damage.max)
  r.kills.min,r.kills.max=self:getCasualties(info,r.damage.min,r.damage.max)
 end
 -- Reflection uses incoming attack damage without the target's defensive mitigation.
 if r.damageBeforeDefense and attackN~=attackD then
  local function attackScale(n) if n<=0 then return 0 end;return math.max(1,math.floor(n*attackN/attackD)) end
  r.damageBeforeDefense.min=attackScale(r.damageBeforeDefense.min)
  r.damageBeforeDefense.max=attackScale(r.damageBeforeDefense.max)
 end
 return r
end
return Script
