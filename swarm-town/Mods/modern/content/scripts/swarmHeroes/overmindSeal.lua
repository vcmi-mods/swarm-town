-- Display marker only. Health and immunity bonuses remain native hero bonuses.
local Base = require('battleEvent/battleEvent')
local Script = setmetatable({}, {__index=Base})
Script.__index = Script
return Script
