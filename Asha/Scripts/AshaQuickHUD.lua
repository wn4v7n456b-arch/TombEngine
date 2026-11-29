-- Original Asha quick HUD, ported from TR4 commit 392642f.
-- Call Update once in the playable level OnLoop, before AshaHUD.Update.
-- Set SpriteSlot to the imported Asha sequence (indices 6..11).
-- Native health/air bars remain untouched.
local Q = {}
local I, A = TEN.Input, TEN.Input.ActionID
local S, O = TEN.Strings, TEN.Strings.DisplayStringOption
local keys = {A.GAMEPAD_DPAD_UP,A.GAMEPAD_DPAD_LEFT,A.GAMEPAD_DPAD_RIGHT,A.GAMEPAD_DPAD_DOWN}
local icon = {6,7,8,9}
local labels = {"MED","PLS","BINO","CYCLE"}
local last, remaining, wasBinos = 0,0,false
local text = {}
Q.SpriteSlot = nil
Q.GetPLSActive = function() return false end
Q.TogglePLS = function() end
Q.GetBinocularsActive = function() return false end
Q.ToggleBinoculars = function() end
Q.RevealWeapon = function() end
Q.CanUpdate = function() return true end
Q.MedpackID = TEN.Objects.ObjID.BIGMEDI_ITEM
Q.HoldFrames = 90
Q.FadeFrames = 24
local function hide(i)
    if text[i] then S.HideString(text[i]) end
end
local function show(i,value,x,y,alpha,selected)
    local color = selected and TEN.Color(56,233,212,alpha) or TEN.Color(255,255,255,alpha)
    local pos = TEN.Util.PercentToScreen(TEN.Vec2(x,y))
    if not text[i] then
        text[i] = S.DisplayString(value,pos,0.65,color,false,{O.CENTER,O.VERTICAL_CENTER})
    end
    text[i]:SetKey(value)
    text[i]:SetColor(color)
    text[i]:SetPosition(pos)
    S.ShowString(text[i],0.1,false)
end
local function sprite(index,x,y,w,h,alpha,priority)
    local s = TEN.View.DisplaySprite(Q.SpriteSlot,index,TEN.Vec2(x,y),0,TEN.Vec2(w,h),TEN.Color(255,255,255,alpha))
    s:Draw(priority,TEN.View.AlignMode.CENTER,TEN.View.ScaleMode.STRETCH,TEN.Effects.BlendID.ALPHA_BLEND)
end
local function hideAll()
    for i=1,5 do hide(i) end
end
function Q.Reset()
    hideAll()
    last,remaining,wasBinos=0,0,false
end
function Q.Update()
    if not Lara or Lara:GetHP() <= 0 or not Q.CanUpdate() then Q.Reset(); return end
    local held = false
    for i=1,4 do
        if keys[i] then
            if I.IsKeyHeld(keys[i]) then held = true end
            if I.IsKeyHit(keys[i]) then
                last=i
                remaining=Q.HoldFrames+Q.FadeFrames
                if i==1 then
                    if Q.MedpackID and TEN.Inventory.GetItemCount(Q.MedpackID) ~= 0 then
                        TEN.Inventory.UseItem(Q.MedpackID)
                    end
                elseif i==2 then Q.TogglePLS()
                elseif i==3 then Q.ToggleBinoculars()
                elseif i==4 then
                    I.PushKey(A.NEXT_WEAPON)
                    Q.RevealWeapon()
                end
            end
        end
    end
    local binos = Q.GetBinocularsActive()
    if wasBinos and not binos then last=3; remaining=Q.HoldFrames+Q.FadeFrames end
    wasBinos=binos
    if binos then hideAll(); return end
    if held then remaining=Q.HoldFrames+Q.FadeFrames
    elseif remaining>0 then remaining=remaining-1 end
    local pls=Q.GetPLSActive()
    local onlyPLS=pls and remaining<=0
    if remaining<=0 and not pls then hideAll(); return end
    local a=onlyPLS and 255 or math.floor(255*math.min(1,remaining/Q.FadeFrames))
    local size=TEN.Util.PercentToScreen(TEN.Vec2(100,100))
    local aspect=size.x>0 and size.y>0 and size.x/size.y or 16/9
    local function X(v) return 100*v/(720*aspect) end
    local function Y(v) return 100*v/720 end
    -- TR4 source: 44 tile, 3 gap, 8 bottom margin, x=86.
    local cx,cy=86,720-8-44-3-22
    local pos={{cx,cy-47},{cx-47,cy},{cx+47,cy},{cx,cy+47}}
    local count=Q.MedpackID and TEN.Inventory.GetItemCount(Q.MedpackID) or nil
    for i=1,4 do
        if onlyPLS and i~=2 then hide(i)
        else
            local x,y=X(pos[i][1]),Y(pos[i][2])
            local ta=(i==2 and pls) and 255 or a
            local ia=(i==1 and count==0) and math.floor(ta*0.35) or ta
            if Q.SpriteSlot then
                hide(i)
                sprite(10,x,y,X(44),Y(44),ta,1)
                sprite(icon[i],x,y,X(37),Y(37),ia,2)
                if last==i and not onlyPLS then sprite(11,x,y,X(44),Y(44),a,3) end
            else
                show(i,labels[i],x,y,ia,last==i and not onlyPLS)
            end
        end
    end
    if onlyPLS or count==nil then hide(5)
    else
        if Q.SpriteSlot then sprite(10,X(cx),Y(cy),X(44),Y(44),a,1) end
        show(5,count==-1 and "INF" or tostring(count),X(cx),Y(cy+4),a,false)
    end
end
return Q
