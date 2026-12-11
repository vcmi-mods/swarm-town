local H = {}
local textScripts = {mark="swHeroMarkText", cocoon="swHeroCocoonText", link="swHeroLinkText", overload="swHeroOverloadText", adapt="swHeroAdaptText", fallback="swHeroFallbackText", echo="swHeroEchoCharge"}
local hiddenScripts = {
 ['echoOwner'] = 'swHeroEchoOwner',
 ['overloadOwner'] = 'swHeroOverloadOwner',
 ['used.disperse'] = 'swHeroDisperseSpent',
 ['used.cocoon'] = 'swHeroCocoonSpent',
 ['used.sever'] = 'swHeroSeverSpent',
 ['used.returnLife'] = 'swHeroReturnSpent',
}
function H.isSwarm(u)
 return u and u:getCreature():getJsonKey():match('^swarm%-town%.modern:') ~= nil and not u:isCommander() and not u:isTurret()
end
function H.list(u,key)
 return u:getBonuses({type='BATTLE_EVENT_TRIGGER'}):filter(function(b) return b:getStacking()=='swarmHeroes.'..key end)
end
function H.value(u,key)
 local b=H.list(u,key); if b:size()==0 then return nil end; return b:getBonus(1):getVal()
end
function H.clear(s,b,u,key)
 local current=H.list(u,key)
 if current:size()>0 then s:removeUnitBonuses(b,u,current) end
end
function H.state(s,b,u,key,val,turns,script,params,visible)
 H.clear(s,b,u,key)
 local selectedScript=visible and (textScripts[visible] or textScripts.fallback) or script or hiddenScripts[key] or 'swHeroState'
 local x={type='BATTLE_EVENT_TRIGGER',subtype='swarm-town.modern:'..selectedScript,val=val or 1,
 sourceType='OTHER',stacking='swarmHeroes.'..key,hidden=not visible,addInfo=params or {},duration='ONE_BATTLE'}
 if turns then x.duration='N_TURNS';x.turns=turns end
 if visible then
  x.icon='swarm/heroAbilities/'..visible..'-bonus.png'
 end
 s:addUnitBonus(b,u,x,false)
end
function H.units(b,owner,alive)
 return b:getUnitsIf(function(u) return u:getOwner()==owner and (not alive or u:isAlive()) and not u:isGhost() end)
end
function H.used(b,owner,key)
 for _,u in ipairs(H.units(b,owner,false)) do if H.value(u,key) then return true end end;return false
end
function H.use(s,b,owner,key)
 for _,u in ipairs(H.units(b,owner,false)) do H.state(s,b,u,key,1) end
end
function H.bonus(s,b,u,key,kind,val,subtype,turns,icon)
 local source=key:match('^sever') and 'swHeroSever' or key:match('^disperse') and 'swHeroDisperse' or 'swHeroCocoon'
 local x={type=kind,val=val,sourceType='SPELL_EFFECT',sourceSecondaryID='none',sourceID='swarm-town.modern:'..source,stacking='swarmHeroes.'..key,
 duration='N_TURNS',turns=turns or 1,hidden=not icon}
 if subtype then x.subtype=subtype end
 if icon then x.icon='swarm/heroAbilities/'..icon..'-bonus.png' end
 s:addUnitBonus(b,u,x,false)
end
function H.hero(m,key)
 local h=m:getHeroCaster();return h and h:getHeroType()==LIBRARY:getHeroTypeByName('swarm-town.modern:'..key)
end
function H.find(b,id)
 for _,u in ipairs(b:getUnitsIf(function(v) return v:unitID()==id end)) do return u end
end
function H.donor(b,u)
 local id=H.value(u,'link');if not id then return nil end
 local d=H.find(b,id)
 if d and d:isAlive() and d:getOwner()==u:getOwner() and b:getUnitController(u)==u:getOwner() and b:getUnitController(d)==u:getOwner() and not d:isInvincible() then return d end
end
function H.transfer(s,b,u,amount)
 local d=H.donor(b,u)
 if d and amount>0 then
  local paid=math.min(math.floor(amount/4),d:getAvailableHealth())
  if paid>0 then
   if paid>=d:getAvailableHealth() or d:isClone() then
    -- Preserve native death, clone removal and rebirth handling.
    s:damageUnit(b,d,paid)
   else
    local state=d:copy()
    state:damage(paid)
    s:changeUnit(b,state,-paid)
   end
  end
 end
end
function H.animate(s,...)
 if s:describeChanges() then s:showBattleAnimation(...) end
end
return H
