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
-- Imported sequence order: pistol, shotgun, MP5, panel, infinity, divider.
-- Indices are zero-based. These are a NEW sequence contract, not TR4 atlas cells.
local icons = { [W.PISTOLS] = 0, [W.SHOTGUN] = 1, [W.HK] = 2 }
HUD.SpriteSlot = nil
HUD.PanelIndex = 3
HUD.InfinityIndex = 4
HUD.HoldFrames = 90
HUD.FadeFrames = 22
-- Reference layout uses 720 vertical design units and the original
-- 206 x 57 panel proportions. Horizontal positions follow screen height.
HUD.Layout = {left = 24, top = 64, ammoWidth = 76, gap = 6,
    weaponWidth = 124, height = 57, referenceHeight = 720}
HUD.DividerIndex = 5

local function layout()
    local l = HUD.Layout
    local size = TEN.Util.PercentToScreen(TEN.Vec2(100, 100))
    local aspect = size.x > 0 and size.y > 0 and size.x / size.y or 16 / 9
    local function x(v) return v * 100 / (l.referenceHeight * aspect) end
    local function y(v) return v * 100 / l.referenceHeight end
    local width = l.ammoWidth + l.gap + l.weaponWidth
    return {
        panelX = x(l.left + width / 2),
        ammoX = x(l.left + l.ammoWidth / 2),
        weaponX = x(l.left + l.ammoWidth + l.gap + l.weaponWidth / 2),
        dividerX = x(l.left + l.ammoWidth + l.gap / 2),
        y = y(l.top + l.height / 2), panelW = x(width), panelH = y(l.height),
        x = x, v = y
    }
end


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
    obj:SetScale(scale)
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
    s:Draw(priority, TEN.View.AlignMode.CENTER, TEN.View.ScaleMode.STRETCH,
        TEN.Effects.BlendID.ALPHA_BLEND)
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
    local p = layout()
    if HUD.SpriteSlot then
        -- Larger priority takes precedence; panel stays below text and icons.
        drawSprite(HUD.PanelIndex, p.panelX, p.y, p.panelW, p.panelH, alpha, 1)
        local iconSize = weapon == W.SHOTGUN and 60 or (weapon == W.HK and 52 or 43)
        drawSprite(icons[weapon], p.weaponX, p.y, p.x(iconSize), p.v(iconSize), alpha, 2)
        if HUD.DividerIndex then
            drawSprite(HUD.DividerIndex, p.dividerX, p.y, p.x(5), p.v(45), alpha, 2)
        end
        hideText(weaponText)
        if unlimited and HUD.InfinityIndex ~= nil then
            drawSprite(HUD.InfinityIndex, p.ammoX, p.y, p.x(28), p.v(28), alpha, 2)
            hideText(ammoText)
        else
            ammoText = showText(ammoText, unlimited and "INF" or tostring(ammo),
                p.ammoX, p.y, alpha, 0.85)
        end
    else
        -- Asset-free test: validate live ammo, weapon switching and fade first.
        -- INF is intentional until the approved infinity artwork is imported.
        ammoText = showText(ammoText, unlimited and "INF" or tostring(ammo),
            p.ammoX, p.y, alpha, 0.85)
        weaponText = showText(weaponText, names[weapon],
            p.weaponX, p.y, alpha, 0.70)
    end
end

return HUD
