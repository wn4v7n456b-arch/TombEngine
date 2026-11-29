-- Asha PLS: native TEN shadow-casting shoulder beam.
-- Original shoulder offsets and tint from apply-build69-pls.ps1.
local P = {}
local active = false
P.Joint = 7
P.Origin = {-58,-151,42}
P.Aim = {-58,-145,540}
P.Face = {-72,-238,76}
-- TEN cone parameters are in clicks; initial tuning, not a 1:1 TR4 conversion.
P.Radius = 10
P.Falloff = 5
P.Distance = 20
P.FaceFill = false -- enable only after checking self-lighting in game
P.Shadows = true
local function joint(offset)
    return Lara:GetJointPosition(P.Joint,TEN.Vec3(offset[1],offset[2],offset[3]))
end
function P.IsActive() return active end
function P.Reset() active=false end
function P.Toggle()
    if Lara and Lara:GetHP()>0 then active=not active else active=false end
end
function P.Update()
    if not Lara or Lara:GetHP()<=0 then P.Reset(); return end
    if not active then return end
    local origin, aim = joint(P.Origin), joint(P.Aim)
    local x,y,z=aim.x-origin.x,aim.y-origin.y,aim.z-origin.z
    local length=math.sqrt(x*x+y*y+z*z)
    if length<0.001 then return end
    local direction=TEN.Vec3(x/length,y/length,z/length)
    TEN.Effects.EmitSpotLight(origin,direction,TEN.Color(170,215,255),
        P.Radius,P.Falloff,P.Distance,P.Shadows,"Asha.PLS.Beam")
    if P.FaceFill then
        TEN.Effects.EmitLight(joint(P.Face),TEN.Color(58,76,92),3,false,"Asha.PLS.Face")
    end
end
return P
