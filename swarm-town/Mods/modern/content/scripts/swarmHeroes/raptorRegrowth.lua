-- Legacy trigger ID retained for existing maps/saves. Damage is evaluated in damagePatch.
local Base = require('battleEvent/battleEvent')
local Script = setmetatable({}, {__index=Base})
Script.__index = Script
return Script
