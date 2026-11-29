-- Asha HUD / TEN 2.0.2: first playable weapon HUD prototype.
-- Place this file in the game's Scripts folder as AshaHUD.lua.
-- In your playable level's Lua script:
--     local AshaHUD = require("AshaHUD")
--     -- Inside existing LevelFuncs.OnLoop (do not replace other logic):
--     AshaHUD.Update()
--     -- Inside existing LevelFuncs.OnEnd, if used:
--     AshaHUD.Hide()
-- Native status bars remain enabled. No engine rebuild or WAD edits required
-- for the text-only test. Configure the optional sprite sequence AFTER importing
-- the approved icons into the level's WAD and compiling the level.

local HUD = {}
local W = TEN.Objects.WeaponType
local H = TEN.Objects.HandStatus
local strings = TEN.Strings
local options = strings.DisplayStringOption
local names = {
    [W.PISTOLS] = "PISTOLS",
    [W.SHOTGUN] = "SHOTGUN",
    [W.HK] = "MP5"
}
-- Imported sequence order: pistol, shotgun, MP5, panel, infinity.
-- Indices are zero-based. These are a NEW sequence contract, not TR4 atlas cells.
local icons = { [W.PISTOLS] = 0, [W.SHOTGUN] = 1, [W.HK] = 2 }
HUD.SpriteSlot = nil
HUD.PanelIndex = 3
HUD.InfinityIndex = 4
HUD.HoldFrames = 90
HUD.FadeFrames = 22
HUD.AmmoX = 9
HUD.WeaponX = 18
HUD.Y = 13.5

local previousWeapon, previousReady
local remaining = 0
local ammoText, weaponText
local sprites = {}

local function position(x, y)
    return TEN.Util.PercentToScreen(TEN.Vec2(x, y))
end

local function showText(obj, value, x, y, alpha, scale)
    if not obj then
        obj = strings.DisplayString(value, position(x, y), scale,
            TEN.Color(255, 255, 255, alpha), false,
            {options.CENTER, options.VERTICAL_CENTER, options.SHADOW})
    end
    obj:SetKey(value)
    obj:SetPosition(position(x, y))
    obj:SetColor(TEN.Color(255, 255, 255, alpha))
    -- Short lifetime avoids infinite strings persisting after level transitions.
    strings.ShowString(obj, 0.1, false)
    return obj
end

local function hideText(obj)
    if obj then strings.HideString(obj) end
end

local function drawSprite(index, x, y, sx, sy, alpha, priority)
    if not HUD.SpriteSlot or index == nil then return end
    local s = sprites[index]
    if not s then
        s = TEN.View.DisplaySprite(HUD.SpriteSlot, index, TEN.Vec2(x, y),
            0, TEN.Vec2(sx, sy), TEN.Color(255, 255, 255, alpha))
        sprites[index] = s
    end
    s:SetObjectID(HUD.SpriteSlot)
    s:SetPosition(TEN.Vec2(x, y))
    s:SetScale(TEN.Vec2(sx, sy))
    s:SetColor(TEN.Color(255, 255, 255, alpha))
    s:Draw(priority, TEN.View.AlignMode.CENTER, TEN.View.ScaleMode.FIT,
        TEN.Effects.BlendID.ALPHABLEND)
end

function HUD.Hide()
    hideText(ammoText)
    hideText(weaponText)
    remaining = 0
    previousWeapon, previousReady = nil, false
end

-- Call when changing weapons through a future D-pad implementation.
function HUD.RevealWeapon()
    remaining = HUD.HoldFrames + HUD.FadeFrames
end

function HUD.Update()
    if not Lara or Lara:GetHP() <= 0 then
        HUD.Hide()
        return
    end
    local weapon = Lara:GetWeaponType()
    local ready = Lara:GetHandStatus() == H.WEAPON_READY
    if not names[weapon] then
        HUD.Hide()
        return
    end
    if ready or previousReady or (previousWeapon ~= nil and weapon ~= previousWeapon) then
        HUD.RevealWeapon()
    elseif remaining > 0 then
        remaining = remaining - 1
    end
    previousWeapon, previousReady = weapon, ready
    if remaining <= 0 then
        hideText(ammoText)
        hideText(weaponText)
        return
    end

    local alpha = math.floor(255 * math.min(1, remaining / HUD.FadeFrames))
    local ammo = Lara:GetAmmoCount()
    local unlimited = ammo == -1
    if HUD.SpriteSlot then
        -- Artwork-backed mode: draw the panel below the white icons and text.
        drawSprite(HUD.PanelIndex, 13.5, HUD.Y, 20, 12, alpha, 2)
        drawSprite(icons[weapon], HUD.WeaponX, HUD.Y, 8, 8, alpha, 1)
        hideText(weaponText)
        if unlimited and HUD.InfinityIndex ~= nil then
            drawSprite(HUD.InfinityIndex, HUD.AmmoX, HUD.Y, 4, 4, alpha, 1)
            hideText(ammoText)
        else
            ammoText = showText(ammoText, unlimited and "INF" or tostring(ammo),
                HUD.AmmoX, HUD.Y, alpha, 0.85)
        end
    else
        -- Asset-free test: validate live ammo, weapon switching and fade first.
        -- INF is intentional until the approved infinity artwork is imported.
        ammoText = showText(ammoText, unlimited and "INF" or tostring(ammo),
            HUD.AmmoX, HUD.Y, alpha, 0.85)
        weaponText = showText(weaponText, names[weapon],
            HUD.WeaponX, HUD.Y, alpha, 0.70)
    end
end

return HUD
