-- Load at the end of a playable level script, after existing callbacks.
-- local Asha = require("AshaGameplay")
-- Asha.Install() -- text HUD first, no WAD required
-- Asha.Install(spriteSlot) -- only when the 12 approved sprites are imported
local HUD=require("AshaHUD")
local Quick=require("AshaQuickHUD")
local PLS=require("AshaPLS")
local M={HUD=HUD,Quick=Quick,PLS=PLS}
Quick.GetPLSActive=PLS.IsActive
Quick.TogglePLS=PLS.Toggle
Quick.RevealWeapon=HUD.RevealWeapon
local installed=false
function M.Reset()
    PLS.Reset()
    Quick.Reset()
    HUD.Hide()
end
function M.Update()
    Quick.Update()
    PLS.Update()
    if Quick.GetBinocularsActive() then HUD.Hide() else HUD.Update() end
end
function M.Install(spriteSlot)
    HUD.SpriteSlot=spriteSlot
    Quick.SpriteSlot=spriteSlot
    if installed then return end
    installed=true
    local start,load,loop,finish=LevelFuncs.OnStart,LevelFuncs.OnLoad,LevelFuncs.OnLoop,LevelFuncs.OnEnd
    LevelFuncs.OnStart=function(...)
        M.Reset()
        if start then start(...) end
    end
    LevelFuncs.OnLoad=function(...)
        M.Reset()
        if load then load(...) end
    end
    LevelFuncs.OnLoop=function(...)
        if loop then loop(...) end
        M.Update()
    end
    LevelFuncs.OnEnd=function(...)
        M.Reset()
        if finish then finish(...) end
    end
end
return M
