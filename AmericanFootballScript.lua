-- ============================================================
--   🏈 AMERICAN FOOTBALL SCRIPT | Rayfield UI Library
--   Features: QB Aimbot, Ball Magnet, Ball Trail, ESP, & more
-- ============================================================

local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Rayfield:CreateWindow({
    Name = "🏈 American Football Script",
    LoadingTitle = "American Football Script",
    LoadingSubtitle = "Powered by Rayfield",
    Theme = "Default",
    DisableRayfieldPrompts = false,
    DisableBuildWarnings = false,
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "AFBScript",
        FileName = "Config"
    },
    Discord = { Enabled = false },
    KeySystem = false,
})

-- =====================
-- SERVICES
-- =====================
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Camera           = workspace.CurrentCamera

local LocalPlayer = Players.LocalPlayer
local Mouse       = LocalPlayer:GetMouse()

-- =====================
-- HELPER: FIND BALL
-- =====================
local BALL_KEYWORDS = {"ball", "football", "pigskin", "rugby"}

local function FindBall()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") then
            local n = obj.Name:lower()
            for _, kw in ipairs(BALL_KEYWORDS) do
                if n:find(kw) then return obj end
            end
        end
    end
    return nil
end

-- =====================
-- STATE
-- =====================
local State = {
    -- Movement
    SpeedEnabled   = false, SpeedValue   = 32,
    JumpEnabled    = false, JumpValue    = 50,
    NoclipEnabled  = false,
    AntiSlip       = false,
    -- Ball
    BallMagnet     = false, MagnetStrength = 0.3,
    BallTrail      = false, TrailColor     = Color3.fromRGB(255, 165, 0),
    BallESP        = false,
    AutoCatch      = false,
    -- QB / Throwing
    QBAimbot       = false, AimbotFOV = 80, AimbotSmooth = 0.15,
    ThrowPrediction = false,
    -- Receiver
    AutoRoute      = false, RouteType = "Post",
    ReceiverESP    = false,
    -- Defense
    AutoIntercept  = false,
    BlockAssist    = false,
    -- Visuals
    PlayerESP      = false, ESPColor = Color3.fromRGB(255, 50, 50),
    Fullbright     = false,
    BallChams      = false,
    -- Misc
    InfStamina     = false,
    AutoSprint     = false,
}

local TrailInstance  = nil
local AimbotTarget   = nil
local AimbotCircle   = nil  -- screen circle for FOV

-- Character references (refreshed on respawn)
local Character, Humanoid, RootPart

local function RefreshCharacter(char)
    Character = char or LocalPlayer.Character
    if not Character then return end
    Humanoid = Character:WaitForChild("Humanoid")
    RootPart = Character:WaitForChild("HumanoidRootPart")
end
RefreshCharacter()
LocalPlayer.CharacterAdded:Connect(RefreshCharacter)

-- =====================
-- UTILITY
-- =====================
local function Notify(title, content, dur)
    Rayfield:Notify({ Title = title, Content = content, Duration = dur or 3, Image = 4483362458 })
end

local function WorldToScreen(pos)
    local screenPos, onScreen = Camera:WorldToViewportPoint(pos)
    return Vector2.new(screenPos.X, screenPos.Y), onScreen
end

local function ScreenDistance(pos)
    local sp, _ = WorldToScreen(pos)
    return (sp - Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)).Magnitude
end

local function FOVCheck(pos, fov)
    return ScreenDistance(pos) <= fov
end

-- =====================
-- FOV CIRCLE DRAWING
-- =====================
local function DrawFOVCircle(radius)
    if AimbotCircle then AimbotCircle:Remove() end
    local draw = Drawing.new("Circle")
    draw.Radius    = radius
    draw.Color     = Color3.fromRGB(255, 255, 0)
    draw.Thickness = 1.5
    draw.Filled    = false
    draw.Visible   = true
    draw.Position  = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    draw.NumSides  = 64
    AimbotCircle   = draw
    return draw
end

-- =====================
-- TAB: 🏃 MOVEMENT
-- =====================
local MovementTab = Window:CreateTab("🏃 Movement", 4483362458)
MovementTab:CreateSection("Speed & Jump")

MovementTab:CreateToggle({ Name = "Speed Hack", CurrentValue = false, Flag = "SpeedToggle",
    Callback = function(v) State.SpeedEnabled = v
        if not v and Humanoid then Humanoid.WalkSpeed = 16 end end })

MovementTab:CreateSlider({ Name = "Walk Speed", Range = {16,300}, Increment = 1,
    Suffix = "studs/s", CurrentValue = 32, Flag = "SpeedSlider",
    Callback = function(v) State.SpeedValue = v end })

MovementTab:CreateToggle({ Name = "Jump Hack", CurrentValue = false, Flag = "JumpToggle",
    Callback = function(v) State.JumpEnabled = v
        if not v and Humanoid then Humanoid.JumpPower = 50 end end })

MovementTab:CreateSlider({ Name = "Jump Power", Range = {50,500}, Increment = 5,
    Suffix = "power", CurrentValue = 50, Flag = "JumpSlider",
    Callback = function(v) State.JumpValue = v end })

MovementTab:CreateSection("Advanced Movement")

MovementTab:CreateToggle({ Name = "Auto Sprint", CurrentValue = false, Flag = "AutoSprint",
    Callback = function(v) State.AutoSprint = v end })

MovementTab:CreateToggle({ Name = "Anti-Slip (Better Traction)", CurrentValue = false, Flag = "AntiSlip",
    Callback = function(v)
        State.AntiSlip = v
        if Character then
            for _, p in ipairs(Character:GetDescendants()) do
                if p:IsA("BasePart") then
                    p.CustomPhysicalProperties = v
                        and PhysicalProperties.new(0.7, 3, 0.5, 0.1, 0.1)
                        or  PhysicalProperties.new(0.7, 0.3, 0.5, 0.1, 0.1)
                end
            end
        end
    end })

MovementTab:CreateToggle({ Name = "Noclip", CurrentValue = false, Flag = "NoclipToggle",
    Callback = function(v) State.NoclipEnabled = v end })

MovementTab:CreateToggle({ Name = "Infinite Stamina", CurrentValue = false, Flag = "InfStamina",
    Callback = function(v) State.InfStamina = v end })

-- =====================
-- TAB: 🏈 BALL
-- =====================
local BallTab = Window:CreateTab("🏈 Ball", 4483362458)
BallTab:CreateSection("Ball Magnet")

BallTab:CreateToggle({ Name = "Ball Magnet", CurrentValue = false, Flag = "BallMagnet",
    Callback = function(v)
        State.BallMagnet = v
        Notify("Ball Magnet", v and "Ball will be attracted to you!" or "Magnet disabled.", 3)
    end })

BallTab:CreateSlider({ Name = "Magnet Strength", Range = {0.05, 1}, Increment = 0.05,
    Suffix = "x", CurrentValue = 0.3, Flag = "MagnetStrength",
    Callback = function(v) State.MagnetStrength = v end })

BallTab:CreateSection("Ball Trail")

BallTab:CreateToggle({ Name = "Ball Trail", CurrentValue = false, Flag = "BallTrail",
    Callback = function(v)
        State.BallTrail = v
        local ball = FindBall()
        if not v then
            -- Remove trail
            if ball then
                local t = ball:FindFirstChild("ScriptTrail")
                if t then t:Destroy() end
            end
            if TrailInstance then TrailInstance:Destroy() TrailInstance = nil end
            return
        end
        if ball then
            -- Create attachment points
            local a0 = Instance.new("Attachment", ball)
            a0.Position = Vector3.new(0,  1, 0)
            local a1 = Instance.new("Attachment", ball)
            a1.Position = Vector3.new(0, -1, 0)
            local trail = Instance.new("Trail", ball)
            trail.Name         = "ScriptTrail"
            trail.Attachment0  = a0
            trail.Attachment1  = a1
            trail.Lifetime     = 0.8
            trail.MinLength    = 0
            trail.FaceCamera   = true
            trail.Color        = ColorSequence.new({
                ColorSequenceKeypoint.new(0, State.TrailColor),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(255,255,255))
            })
            trail.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(1, 1)
            })
            trail.WidthScale = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(1, 0)
            })
            TrailInstance = trail
        end
    end })

BallTab:CreateColorPicker({ Name = "Trail Color", Color = Color3.fromRGB(255,165,0), Flag = "TrailColor",
    Callback = function(v)
        State.TrailColor = v
        if TrailInstance then
            TrailInstance.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, v),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(255,255,255))
            })
        end
    end })

BallTab:CreateSection("Ball Controls")

BallTab:CreateToggle({ Name = "Ball ESP", CurrentValue = false, Flag = "BallESP",
    Callback = function(v)
        State.BallESP = v
        for _, o in ipairs(workspace:GetDescendants()) do
            if o:IsA("SelectionBox") and o.Name == "BallESP_Box" then o:Destroy() end
        end
        if v then
            local ball = FindBall()
            if ball then
                local box = Instance.new("SelectionBox", workspace)
                box.Name              = "BallESP_Box"
                box.Adornee           = ball
                box.Color3            = Color3.fromRGB(255,220,0)
                box.LineThickness     = 0.06
                box.SurfaceTransparency = 0.7
                box.SurfaceColor3     = Color3.fromRGB(255,180,0)
            end
        end
    end })

BallTab:CreateToggle({ Name = "Ball Chams (Glow)", CurrentValue = false, Flag = "BallChams",
    Callback = function(v)
        State.BallChams = v
        local ball = FindBall()
        if ball then
            local existing = ball:FindFirstChild("BallHighlight")
            if v and not existing then
                local hl = Instance.new("SelectionHighlight", ball)
                hl.Name = "BallHighlight"
                -- Fallback: use a PointLight for glow effect
                local pl = Instance.new("PointLight", ball)
                pl.Name       = "BallGlow"
                pl.Brightness = 5
                pl.Range      = 20
                pl.Color      = Color3.fromRGB(255,165,0)
            elseif not v then
                local h = ball:FindFirstChild("BallGlow")
                if h then h:Destroy() end
            end
        end
    end })

BallTab:CreateToggle({ Name = "Auto Catch (Teleport Ball to You)", CurrentValue = false, Flag = "AutoCatch",
    Callback = function(v)
        State.AutoCatch = v
        Notify("Auto Catch", v and "Will snap ball to you when airborne!" or "Disabled.", 3)
    end })

BallTab:CreateButton({ Name = "Teleport to Ball",
    Callback = function()
        local ball = FindBall()
        if ball and RootPart then
            RootPart.CFrame = ball.CFrame + Vector3.new(0,5,0)
            Notify("Teleport", "Warped to ball!", 3)
        else Notify("Error", "Ball not found.", 3) end
    end })

BallTab:CreateButton({ Name = "Fling Ball (Power Kick)",
    Callback = function()
        local ball = FindBall()
        if ball and RootPart then
            local dir = (ball.Position - RootPart.Position).Unit
            ball.AssemblyLinearVelocity = dir * 300 + Vector3.new(0, 120, 0)
            Notify("💨 Flung!", "Ball launched!", 2)
        end
    end })

-- =====================
-- TAB: 🎯 QB / AIMBOT
-- =====================
local QBTab = Window:CreateTab("🎯 QB Aimbot", 4483362458)
QBTab:CreateSection("Quarterback Aimbot")

QBTab:CreateToggle({ Name = "QB Aimbot", CurrentValue = false, Flag = "QBAimbot",
    Callback = function(v)
        State.QBAimbot = v
        if v then
            DrawFOVCircle(State.AimbotFOV)
            Notify("QB Aimbot", "Lock onto receivers and lead throws!", 4)
        else
            if AimbotCircle then AimbotCircle:Remove() AimbotCircle = nil end
        end
    end })

QBTab:CreateSlider({ Name = "Aimbot FOV", Range = {30,500}, Increment = 5,
    Suffix = "px", CurrentValue = 80, Flag = "AimbotFOV",
    Callback = function(v)
        State.AimbotFOV = v
        if AimbotCircle then AimbotCircle.Radius = v end
    end })

QBTab:CreateSlider({ Name = "Aimbot Smoothness", Range = {0.01, 1}, Increment = 0.01,
    Suffix = "x", CurrentValue = 0.15, Flag = "AimbotSmooth",
    Callback = function(v) State.AimbotSmooth = v end })

QBTab:CreateSection("Throw Assist")

QBTab:CreateToggle({ Name = "Throw Prediction (Lead Target)", CurrentValue = false, Flag = "ThrowPrediction",
    Callback = function(v)
        State.ThrowPrediction = v
        Notify("Throw Prediction", v and "Leading targets for perfect throws!" or "Disabled.", 3)
    end })

QBTab:CreateSection("Receiver ESP")

QBTab:CreateToggle({ Name = "Receiver / Teammate ESP", CurrentValue = false, Flag = "ReceiverESP",
    Callback = function(v)
        State.ReceiverESP = v
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local existing = player.Character:FindFirstChild("ReceiverESP_Box")
                if v and not existing then
                    local box = Instance.new("SelectionBox", player.Character)
                    box.Name              = "ReceiverESP_Box"
                    box.Adornee           = player.Character
                    box.Color3            = Color3.fromRGB(0, 200, 255)
                    box.LineThickness     = 0.05
                    box.SurfaceTransparency = 0.8
                    box.SurfaceColor3     = Color3.fromRGB(0, 150, 255)
                elseif not v and existing then
                    existing:Destroy()
                end
            end
        end
    end })

-- =====================
-- TAB: 🏃‍♂️ RECEIVER
-- =====================
local RecvTab = Window:CreateTab("🏃 Receiver", 4483362458)
RecvTab:CreateSection("Route Running")

RecvTab:CreateToggle({ Name = "Auto Route Runner", CurrentValue = false, Flag = "AutoRoute",
    Callback = function(v)
        State.AutoRoute = v
        Notify("Auto Route", v and ("Running: "..State.RouteType.." route!") or "Route disabled.", 3)
    end })

RecvTab:CreateDropdown({ Name = "Route Type",
    Options = {"Post", "Curl", "Corner", "Go Route (Fly)", "Slant", "Out", "Cross"},
    CurrentOption = {"Post"}, Flag = "RouteType", MultipleOptions = false,
    Callback = function(v)
        State.RouteType = v[1] or v
    end })

RecvTab:CreateSection("Catching")

RecvTab:CreateToggle({ Name = "Perfect Catch Timing", CurrentValue = false, Flag = "PerfectCatch",
    Callback = function(v)
        State.AutoCatch = v
        Notify("Perfect Catch", v and "Auto-align to incoming ball." or "Disabled.", 3)
    end })

RecvTab:CreateToggle({ Name = "Break Tackle Assist", CurrentValue = false, Flag = "BreakTackle",
    Callback = function(v)
        if v and Humanoid then Humanoid.PlatformStand = false end
        Notify("Break Tackle", v and "Tackle resistance enabled!" or "Disabled.", 3)
    end })

RecvTab:CreateSlider({ Name = "Catch Radius", Range = {5, 50}, Increment = 1,
    Suffix = "studs", CurrentValue = 15, Flag = "CatchRadius",
    Callback = function(v) State.CatchRadius = v end })

-- =====================
-- TAB: 🛡️ DEFENSE
-- =====================
local DefenseTab = Window:CreateTab("🛡️ Defense", 4483362458)
DefenseTab:CreateSection("Interception")

DefenseTab:CreateToggle({ Name = "Auto Intercept", CurrentValue = false, Flag = "AutoIntercept",
    Callback = function(v)
        State.AutoIntercept = v
        Notify("Auto Intercept", v and "Warping to intercept airborne balls!" or "Disabled.", 3)
    end })

DefenseTab:CreateSection("Block Assist")

DefenseTab:CreateToggle({ Name = "Block Assist", CurrentValue = false, Flag = "BlockAssist",
    Callback = function(v)
        State.BlockAssist = v
        Notify("Block Assist", v and "Auto-positioning to block!" or "Disabled.", 3)
    end })

DefenseTab:CreateSection("Defense ESP")

DefenseTab:CreateToggle({ Name = "Enemy ESP", CurrentValue = false, Flag = "EnemyESP",
    Callback = function(v)
        State.PlayerESP = v
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local existing = player.Character:FindFirstChild("EnemyESP_Box")
                if v and not existing then
                    local box = Instance.new("SelectionBox", player.Character)
                    box.Name              = "EnemyESP_Box"
                    box.Adornee           = player.Character
                    box.Color3            = State.ESPColor
                    box.LineThickness     = 0.05
                    box.SurfaceTransparency = 0.8
                    box.SurfaceColor3     = State.ESPColor
                elseif not v and existing then
                    existing:Destroy()
                end
            end
        end
    end })

DefenseTab:CreateColorPicker({ Name = "Enemy ESP Color", Color = Color3.fromRGB(255,50,50),
    Flag = "ESPColor",
    Callback = function(v)
        State.ESPColor = v
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local box = player.Character:FindFirstChild("EnemyESP_Box")
                if box then box.Color3 = v box.SurfaceColor3 = v end
            end
        end
    end })

DefenseTab:CreateButton({ Name = "Teleport to Nearest Enemy",
    Callback = function()
        if not RootPart then return end
        local closest, closestDist = nil, math.huge
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local pr = player.Character:FindFirstChild("HumanoidRootPart")
                if pr then
                    local d = (pr.Position - RootPart.Position).Magnitude
                    if d < closestDist then closestDist = d closest = pr end
                end
            end
        end
        if closest then
            RootPart.CFrame = closest.CFrame + Vector3.new(3, 2, 0)
            Notify("Teleport", "Warped to enemy!", 3)
        else Notify("Error", "No enemy found.", 3) end
    end })

-- =====================
-- TAB: 🎨 VISUALS
-- =====================
local VisualsTab = Window:CreateTab("🎨 Visuals", 4483362458)
VisualsTab:CreateSection("Field & Environment")

VisualsTab:CreateToggle({ Name = "Fullbright", CurrentValue = false, Flag = "Fullbright",
    Callback = function(v)
        State.Fullbright = v
        local L = game:GetService("Lighting")
        L.Brightness    = v and 10 or 1
        L.ClockTime     = 14
        L.FogEnd        = v and 100000 or 10000
        L.GlobalShadows = not v
    end })

VisualsTab:CreateToggle({ Name = "Field Lines ESP", CurrentValue = false, Flag = "FieldESP",
    Callback = function(v)
        -- Highlight all yard line parts
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") and (obj.Name:lower():find("yard") or obj.Name:lower():find("line") or obj.Name:lower():find("endzone")) then
                if v then
                    obj.Material = Enum.Material.Neon
                    obj.BrickColor = BrickColor.new("Bright yellow")
                else
                    obj.Material = Enum.Material.SmoothPlastic
                end
            end
        end
    end })

VisualsTab:CreateSection("Camera")

VisualsTab:CreateSlider({ Name = "Field of View", Range = {70, 120}, Increment = 1,
    Suffix = "°", CurrentValue = 70, Flag = "FOVSlider",
    Callback = function(v) Camera.FieldOfView = v end })

-- =====================
-- TAB: ⚙️ MISC
-- =====================
local MiscTab = Window:CreateTab("⚙️ Misc", 4483362458)
MiscTab:CreateSection("Player Utilities")

MiscTab:CreateToggle({ Name = "Infinite Stamina", CurrentValue = false, Flag = "InfStaminaMisc",
    Callback = function(v) State.InfStamina = v end })

MiscTab:CreateButton({ Name = "Teleport to Endzone",
    Callback = function()
        local endzone = nil
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") and (obj.Name:lower():find("endzone") or obj.Name:lower():find("end zone") or obj.Name:lower():find("touchdown")) then
                endzone = obj break
            end
        end
        if endzone and RootPart then
            RootPart.CFrame = endzone.CFrame + Vector3.new(0,5,0)
            Notify("🎉 Endzone", "Teleported to endzone!", 3)
        else Notify("Error", "Endzone not found.", 3) end
    end })

MiscTab:CreateButton({ Name = "Teleport to Goal Post",
    Callback = function()
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") and (obj.Name:lower():find("goal") or obj.Name:lower():find("post") or obj.Name:lower():find("upright")) then
                if RootPart then
                    RootPart.CFrame = obj.CFrame + Vector3.new(0,10,0)
                    Notify("🏈 Goal Post", "Teleported!", 3)
                    return
                end
            end
        end
        Notify("Error", "Goal post not found.", 3)
    end })

MiscTab:CreateSection("Server")

MiscTab:CreateButton({ Name = "Rejoin Server",
    Callback = function()
        game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
    end })

MiscTab:CreateButton({ Name = "Reset Character",
    Callback = function()
        if Humanoid then Humanoid.Health = 0 end
    end })

MiscTab:CreateDropdown({ Name = "UI Theme",
    Options = {"Default","Ocean","Forest","Amethyst","Serenity"},
    CurrentOption = {"Default"}, MultipleOptions = false, Flag = "UITheme",
    Callback = function(v)
        Rayfield:SetTheme(v[1] or v)
    end })

-- =====================================================================
-- MAIN HEARTBEAT LOOP
-- =====================================================================
RunService.Heartbeat:Connect(function(dt)
    if not LocalPlayer.Character then return end
    Character = LocalPlayer.Character
    Humanoid  = Character:FindFirstChildOfClass("Humanoid")
    RootPart  = Character:FindFirstChild("HumanoidRootPart")
    if not Humanoid or not RootPart then return end

    -- ── Speed ──
    if State.SpeedEnabled then
        Humanoid.WalkSpeed = State.SpeedValue
    end

    -- ── Auto Sprint ──
    if State.AutoSprint then
        Humanoid.WalkSpeed = math.max(Humanoid.WalkSpeed, 24)
    end

    -- ── Jump ──
    if State.JumpEnabled then
        Humanoid.JumpPower = State.JumpValue
    end

    -- ── Noclip ──
    if State.NoclipEnabled then
        for _, p in ipairs(Character:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end

    -- ── Infinite Stamina ──
    if State.InfStamina then
        for _, obj in ipairs(Character:GetDescendants()) do
            if obj:IsA("NumberValue") then
                local n = obj.Name:lower()
                if n:find("stamina") or n:find("energy") or n:find("boost") then
                    obj.Value = 100
                end
            end
        end
    end

    -- ── Ball Magnet ──
    if State.BallMagnet then
        local ball = FindBall()
        if ball and ball.AssemblyLinearVelocity then
            local dir = (RootPart.Position - ball.Position)
            if dir.Magnitude > 1 then
                local target = RootPart.Position + Vector3.new(0, 1, 0)
                ball.CFrame = ball.CFrame:Lerp(CFrame.new(target), State.MagnetStrength)
            end
        end
    end

    -- ── Auto Catch ──
    if State.AutoCatch then
        local ball = FindBall()
        if ball then
            local vel = ball.AssemblyLinearVelocity
            local isAirborne = ball.Position.Y > (RootPart.Position.Y + 2) and vel.Magnitude > 5
            if isAirborne then
                local dist = (ball.Position - RootPart.Position).Magnitude
                if dist < (State.CatchRadius or 15) then
                    RootPart.CFrame = CFrame.new(ball.Position + Vector3.new(0, -3, 0))
                end
            end
        end
    end

    -- ── QB Aimbot ──
    if State.QBAimbot then
        local bestTarget = nil
        local bestDist   = State.AimbotFOV

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local targetRoot = player.Character:FindFirstChild("HumanoidRootPart")
                local targetHum  = player.Character:FindFirstChildOfClass("Humanoid")
                if targetRoot and targetHum and targetHum.Health > 0 then
                    local screenDist = ScreenDistance(targetRoot.Position)
                    if screenDist < bestDist then
                        bestDist   = screenDist
                        bestTarget = targetRoot
                    end
                end
            end
        end

        AimbotTarget = bestTarget

        if bestTarget then
            -- Lead the target if throw prediction is on
            local aimPos = bestTarget.Position
            if State.ThrowPrediction then
                local tv = bestTarget.AssemblyLinearVelocity or Vector3.new()
                aimPos = aimPos + tv * 0.25 -- lead by quarter second
            end

            local sp = Camera:WorldToViewportPoint(aimPos)
            local center = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
            local targetScreen = Vector2.new(sp.X, sp.Y)
            local delta = targetScreen - center

            -- Smooth camera to target
            local newLook = Camera.CFrame.Position + Camera.CFrame.LookVector * 10 + Camera.CFrame:VectorToWorldSpace(Vector3.new(delta.X, -delta.Y, 0) * State.AimbotSmooth * 0.05)
            Camera.CFrame = CFrame.new(Camera.CFrame.Position, newLook)
        end
    end

    -- ── Auto Intercept ──
    if State.AutoIntercept and RootPart then
        local ball = FindBall()
        if ball then
            local vel  = ball.AssemblyLinearVelocity
            local isAirborne = ball.Position.Y > (RootPart.Position.Y + 3) and vel.Magnitude > 8
            if isAirborne then
                -- Predict ball position 0.5s ahead
                local futurePos = ball.Position + vel * 0.5
                local dist = (futurePos - RootPart.Position).Magnitude
                if dist < 60 then
                    RootPart.CFrame = CFrame.new(futurePos + Vector3.new(0, -3, 0))
                end
            end
        end
    end

    -- ── Auto Route Runner ──
    if State.AutoRoute and RootPart and Humanoid then
        local route = State.RouteType or "Post"
        local time = tick()
        local offset

        if route == "Go Route (Fly)" then
            offset = Vector3.new(0, 0, -60)  -- straight up field
        elseif route == "Post" then
            offset = Vector3.new(math.sin(time*0.5)*20, 0, -40)
        elseif route == "Curl" then
            offset = Vector3.new(0, 0, -25)  -- run, stop short
        elseif route == "Corner" then
            offset = Vector3.new(15, 0, -30)
        elseif route == "Slant" then
            offset = Vector3.new(math.min(time * 5, 20), 0, -20)
        elseif route == "Out" then
            offset = Vector3.new(30, 0, -10)
        elseif route == "Cross" then
            offset = Vector3.new(math.sin(time) * 30, 0, -15)
        else
            offset = Vector3.new(0, 0, -30)
        end

        local goal = RootPart.Position + RootPart.CFrame:VectorToWorldSpace(offset)
        Humanoid:MoveTo(goal)
    end
end)

-- =====================
-- NEW CHARACTER CLEANUP
-- =====================
LocalPlayer.CharacterAdded:Connect(function(char)
    RefreshCharacter(char)
    -- Remove old trail on respawn
    if TrailInstance then TrailInstance = nil end
end)

-- =====================
-- STARTUP NOTIFICATION
-- =====================
Notify("🏈 American Football Script", "Loaded! All features ready. Check every tab.", 6)

Rayfield:LoadConfiguration()
