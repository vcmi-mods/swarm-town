local Script=setmetatable({}, {__index=Base});Script.__index=Script
local H=require('swarmHeroes/common')
local Echo=require('swarmHeroes/psionicEcho')
-- Expose the optional targeting callback on the patch object for VCMI 1.8.
function Script:describeTargetStep(mechanics, partial, hoveredHex)
 local describe=Base.describeTargetStep
 if describe then return describe(self,mechanics,partial,hoveredHex) end
 return nil
end
function Script:damageForTarget(i,m,u)
 local damage=Base.damageForTarget(self,i,m,u)
 if H.value(u,'cocoon') then damage=math.floor(damage*60/100) end
 local donor=H.donor(m:getBattle(),u)
 if donor then damage=damage-math.min(math.floor(damage/5),donor:getAvailableHealth()) end
 return damage
end
function Script:apply(m,s,target)
 local b=m:getBattle();local before={}
 for _,d in ipairs(target) do if d.unit then before[d.unit:unitID()]=d.unit:getAvailableHealth() end end
 Base.apply(self,m,s,target)
 local first,loss=nil,0
 for _,d in ipairs(target) do
  local u=d.unit
  if u then
   local lost=math.max(0,(before[u:unitID()] or 0)-u:getAvailableHealth())
   H.transfer(s,b,u,lost)
   if not first and lost>0 and u:getOwner()~=m:getCasterColor() then first=u;loss=lost end
  end
 end
 if not first then return end
 if H.hero(m,'kerrigan') then
  for _,u in ipairs(b:getUnitsIf(function(u) return H.value(u,'mark')==m:getCasterColor()+1 end)) do H.clear(s,b,u,'mark') end
  if first:isAlive() then H.state(s,b,first,'mark',m:getCasterColor()+1,2,nil,nil,'mark') end
 elseif H.hero(m,'morex') and ({['core:magicArrow']=true,['core:iceBolt']=true,['core:lightningBolt']=true,['core:implosion']=true})[m:getSpell():getJsonKey()] and #target==1 and not m:isMassive() and (self.chainLength or 0)<=1 and not self.killByCount and not self.killByPercentage then
  Echo.arm(m,s,first,loss)
 end
end
return Script
