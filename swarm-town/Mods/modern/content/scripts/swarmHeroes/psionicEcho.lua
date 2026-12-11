local Base=require('battleEvent/battleEvent')
local H=require('swarmHeroes/common')
local Script=setmetatable({}, {__index=Base});Script.__index=Script
local KEY='echoCharge'
local function clear(s,b,u)
 H.clear(s,b,u,KEY)
 H.clear(s,b,u,'echoOwner')
end
function Script.arm(m,s,u,loss)
 local b=m:getBattle();local owner=m:getCasterColor()
 if not H.hero(m,'morex') or H.used(b,owner,'echoUsed') then return false end
 if not u or not u:isAlive() or u:isGhost() or u:isInvincible() or u:getOwner()==owner then return false end
 local amount=math.floor(math.max(0,loss)/4)
 if amount<1 then return false end
 -- One pending charge per caster; replacing a charge never adds its old damage.
 for _,v in ipairs(b:getUnitsIf(function(v) return H.value(v,'echoOwner')==owner+1 end)) do clear(s,b,v) end
 clear(s,b,u)
 H.state(s,b,u,KEY,amount,2,nil,nil,'echo')
 H.state(s,b,u,'echoOwner',owner+1,2)
 for _,v in ipairs(H.units(b,owner,false)) do H.state(s,b,v,'echoUsed',1,1) end
 H.animate(s,b,{{unit=u}},'swarm/spells/psionicEcho/charge','',1,false)
 return true
end
function Script:onAfterAttacked(s,b,u,other,p)
 if not u or not u:isAlive() then if u then clear(s,b,u) end;return end
 local hit=self:ownEntry(u,p)
 if not hit or (hit.damage or 0)<=0 then return end
 local ownerKey=H.value(u,'echoOwner')
 if not ownerKey then return end
 local owner=ownerKey-1
 if not other or not H.isSwarm(other) or other:getOwner()~=owner
  or b:getUnitController(other)~=owner or not b:isHostile(other,u) then return end
 local amount=math.min(math.max(0,H.value(u,KEY) or 0),u:getAvailableHealth())
 -- Consume before applying damage, so secondary damage cannot re-enter the charge.
 clear(s,b,u)
 if amount>0 then
  H.animate(s,b,{{unit=u}},'swarm/spells/psionicEcho/release','',1,true)
  s:damageUnit(b,u,amount)
 end
end
function Script:onDeath(s,b,u) clear(s,b,u) end
return Script
