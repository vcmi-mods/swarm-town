local Script=setmetatable({}, {__index=Base});Script.__index=Script
Script:declareBonus("BATTLE_EVENT_TRIGGER")
function Script:calculate(b,info)
 local r=Base.calculate(self,b,info)
 if not self:hasBonusOfType(info.attackerBonuses,"BATTLE_EVENT_TRIGGER") then return r end
 local value=math.min(25,math.max(0,info.attacker:getBonusesValue({type='BATTLE_EVENT_TRIGGER',subtype='swarm-town.modern:swNeurotoxinCounter'})))
 if value>0 then
  local function reduced(n) if n<=0 then return 0 end;return math.max(1,math.floor(n*(100-value)/100)) end
  r.damage.min=reduced(r.damage.min);r.damage.max=reduced(r.damage.max)
  if r.damageBeforeDefense then
   r.damageBeforeDefense.min=reduced(r.damageBeforeDefense.min);r.damageBeforeDefense.max=reduced(r.damageBeforeDefense.max)
  end
  r.kills.min,r.kills.max=self:getCasualties(info,r.damage.min,r.damage.max)
 end
 return r
end
return Script
