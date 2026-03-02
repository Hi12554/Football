-- ============================================================
--   🏈 AMERICAN FOOTBALL SCRIPT | Rayfield UI Library
--   Full rewrite - robust & reliable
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

-- =====================
-- CHARACTER HELPERS
-- =====================
local function GetChar()    return LocalPlayer.Character end
local function GetRoot()    local c = GetChar() return c and c:FindFirstChild("HumanoidRootPart") end
local function GetHuman()   local c = GetChar() return c and c:FindFirstChildOfClass("Humanoid") end

-- =====================
-- BALL FINDER
-- =====================
local BALL_KEYS = {"ball", "football", "pigskin", "af_ball", "americanfootball"}

local function FindBall()
    -- Search workspace top-level first (most common)
    for _, obj in ipairs(workspace:GetChildren()) do
        local n = obj.Name:lower()
        for _, k in ipairs(BALL_KEYS) do
            if n == k or n:find(k) then
                if obj:IsA("BasePart") then return obj end
                if obj:IsA("Model") then
                    return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
                end
            end
        end
    end
    -- Deep search fallback
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") then
            local n = obj.Name:lower()
            for _, k in ipairs(BALL_KEYS) do
                if n == k or n:find(k) then return obj end
            end
        end
    end
    return nil
end

-- =====================
-- STATE
-- =====================
local State = {
    SpeedEnabled    = false,
    SpeedValue      = 32,
    JumpEnabled     = false,
    JumpValue       = 50,
    NoclipEnabled   = false,
    InfStamina      = false,

    BallMagnet      = false,
    MagnetStrength  = 0.3,
    MagnetRadius    = 60,
    BallTrail       = false,
    TrailColor      = Color3.fromRGB(255, 165, 0),
    BallESP         = false,
    AutoCatch       = false,
    CatchRadius     = 20,

    QBAimbot        = false,
    AimbotFOV       = 150,
    AimbotSmooth    = 8,
    ThrowPrediction = false,

    AutoIntercept   = false,

    PlayerESP       = false,
    ESPColor        = Color3.fromRGB(255, 50, 50),
    Fullbright      = false,
}

-- Trail cleanup
local TrailAttach0, TrailAttach1, TrailObj = nil, nil, nil

local function CleanupTrail()
    if TrailAttach0 and TrailAttach0.Parent then TrailAttach0:Destroy() end
    if TrailAttach1 and TrailAttach1.Parent then TrailAttach1:Destroy() end
    if TrailObj and TrailObj.Parent then TrailObj:Destroy() end
    TrailAttach0, TrailAttach1, TrailObj = nil, nil, nil
end

-- FOV circle
local FOVCircle = nil
local function UpdateFOVCircle(show, radius)
    if FOVCircle then pcall(function() FOVCircle:Remove() end) FOVCircle = nil end
    if not show then return end
    local ok, draw = pcall(function() return Drawing.new("Circle") end)
    if not ok then return end
    draw.Visible   = true
    draw.Radius    = radius or State.AimbotFOV
    draw.Thickness = 1.5
    draw.Color     = Color3.fromRGB(255, 220, 0)
    draw.Filled    = false
    draw.NumSides  = 64
    draw.Position  = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    FOVCircle = draw
end

-- =====================
-- NOTIFY HELPER
-- =====================
local function Notify(title, content, dur)
    Rayfield:Notify({ Title = title, Content = content, Duration = dur or 3, Image = 4483362458 })
end

-- =====================
-- SCREEN HELPERS
-- =====================
local function ScreenDistFromCenter(worldPos)
    local vp, onScreen = Camera:WorldToViewportPoint(worldPos)
    if not onScreen then return math.huge end
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    return (Vector2.new(vp.X, vp.Y) - center).Magnitude
end

-- =====================
-- ESP HELPERS
-- =====================
local ESPBoxes = {}

local function AddESP(player, color)
    if not player or not player.Character then return end
    if ESPBoxes[player] and ESPBoxes[player].Parent then return end
    local box = Instance.new("SelectionBox")
    box.Adornee             = player.Character
    box.Color3              = color
    box.LineThickness       = 0.05
    box.SurfaceTransparency = 0.8
    box.SurfaceColor3       = color
    box.Parent              = workspace
    ESPBoxes[player]        = box
end

local function RemoveESP(player)
    if ESPBoxes[player] then
        pcall(function() ESPBoxes[player]:Destroy() end)
        ESPBoxes[player] = nil
    end
end

local function ClearAllESP()
    for player, _ in pairs(ESPBoxes) do RemoveESP(player) end
end

-- =====================
-- TAB: MOVEMENT
-- =====================
local MovementTab = Window:CreateTab("🏃 Movement", 4483362458)
MovementTab:CreateSection("Speed")

MovementTab:CreateToggle({
    Name = "Speed Hack", CurrentValue = false, Flag = "SpeedToggle",
    Callback = function(v)
        State.SpeedEnabled = v
        if not v then local h = GetHuman() if h then h.WalkSpeed = 16 end end
    end
})

MovementTab:CreateSlider({
    Name = "Walk Speed", Range = {16, 300}, Increment = 1,
    Suffix = "studs/s", CurrentValue = 32, Flag = "SpeedSlider",
    Callback = function(v) State.SpeedValue = v end
})

MovementTab:CreateSection("Jump")

MovementTab:CreateToggle({
    Name = "Jump Hack", CurrentValue = false, Flag = "JumpToggle",
    Callback = function(v)
        State.JumpEnabled = v
        if not v then local h = GetHuman() if h then h.JumpPower = 50 end end
    end
})

MovementTab:CreateSlider({
    Name = "Jump Power", Range = {50, 500}, Increment = 5,
    Suffix = "power", CurrentValue = 50, Flag = "JumpSlider",
    Callback = function(v) State.JumpValue = v end
})

MovementTab:CreateSection("Other")

MovementTab:CreateToggle({
    Name = "Noclip", CurrentValue = false, Flag = "NoclipToggle",
    Callback = function(v) State.NoclipEnabled = v end
})

MovementTab:CreateToggle({
    Name = "Infinite Stamina", CurrentValue = false, Flag = "InfStamina",
    Callback = function(v) State.InfStamina = v end
})

MovementTab:CreateButton({
    Name = "Reset Character",
    Callback = function()
        local h = GetHuman() if h then h.Health = 0 end
    end
})

-- =====================
-- TAB: BALL
-- =====================
local BallTab = Window:CreateTab("🏈 Ball", 4483362458)
BallTab:CreateSection("Ball Magnet")

BallTab:CreateToggle({
    Name = "Ball Magnet", CurrentValue = false, Flag = "BallMagnet",
    Callback = function(v)
        State.BallMagnet = v
        Notify("Ball Magnet", v and "Active! Ball will be pulled toward you." or "Disabled.", 3)
    end
})

BallTab:CreateSlider({
    Name = "Magnet Strength", Range = {1, 100}, Increment = 1,
    Suffix = "%", CurrentValue = 30, Flag = "MagnetStrength",
    Callback = function(v) State.MagnetStrength = v / 100 end
})

BallTab:CreateSlider({
    Name = "Magnet Radius", Range = {10, 200}, Increment = 5,
    Suffix = "studs", CurrentValue = 60, Flag = "MagnetRadius",
    Callback = function(v) State.MagnetRadius = v end
})

BallTab:CreateSection("Ball Trail")

BallTab:CreateToggle({
    Name = "Ball Trail", CurrentValue = false, Flag = "BallTrail",
    Callback = function(v)
        State.BallTrail = v
        if not v then CleanupTrail() end
        Notify("Ball Trail", v and "Trail enabled!" or "Trail removed.", 2)
    end
})

BallTab:CreateColorPicker({
    Name = "Trail Color", Color = Color3.fromRGB(255, 165, 0), Flag = "TrailColor",
    Callback = function(v)
        State.TrailColor = v
        if TrailObj and TrailObj.Parent then
            TrailObj.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, v),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255))
            })
        end
    end
})

BallTab:CreateSection("Auto Catch")

BallTab:CreateToggle({
    Name = "Auto Catch", CurrentValue = false, Flag = "AutoCatch",
    Callback = function(v)
        State.AutoCatch = v
        Notify("Auto Catch", v and "Will snap you to airborne ball when close!" or "Disabled.", 3)
    end
})

BallTab:CreateSlider({
    Name = "Catch Radius", Range = {5, 100}, Increment = 5,
    Suffix = "studs", CurrentValue = 20, Flag = "CatchRadius",
    Callback = function(v) State.CatchRadius = v end
})

BallTab:CreateSection("Utilities")

BallTab:CreateToggle({
    Name = "Ball ESP", CurrentValue = false, Flag = "BallESP",
    Callback = function(v)
        State.BallESP = v
        if not v then
            local e = workspace:FindFirstChild("_BallESP")
            if e then e:Destroy() end
        end
    end
})

BallTab:CreateButton({
    Name = "Teleport to Ball",
    Callback = function()
        local ball = FindBall()
        local root = GetRoot()
        if ball and root then
            root.CFrame = CFrame.new(ball.Position + Vector3.new(0, 5, 0))
            Notify("Teleport", "Warped to ball!", 2)
        else
            Notify("Error", "Ball not found in workspace!", 3)
        end
    end
})

BallTab:CreateButton({
    Name = "Fling Ball",
    Callback = function()
        local ball = FindBall()
        local root = GetRoot()
        if ball and root then
            local dir = (ball.Position - root.Position + Vector3.new(0, 1, 0)).Unit
            pcall(function() ball.AssemblyLinearVelocity = dir * 250 + Vector3.new(0, 80, 0) end)
            Notify("Flung!", "Ball launched!", 2)
        else
            Notify("Error", "Ball not found!", 3)
        end
    end
})

BallTab:CreateButton({
    Name = "Copy Ball Name (Debug)",
    Callback = function()
        local ball = FindBall()
        if ball then
            local info = ball.Name .. " | Parent: " .. tostring(ball.Parent and ball.Parent.Name)
            pcall(function() setclipboard(info) end)
            Notify("Ball Found!", info, 5)
        else
            Notify("Error", "No ball found. Keyword may not match this game.", 5)
        end
    end
})

-- =====================
-- TAB: QB AIMBOT
-- =====================
local QBTab = Window:CreateTab("🎯 QB Aimbot", 4483362458)
QBTab:CreateSection("Aimbot")

QBTab:CreateToggle({
    Name = "QB Aimbot (Hold Right Click)", CurrentValue = false, Flag = "QBAimbot",
    Callback = function(v)
        State.QBAimbot = v
        UpdateFOVCircle(v, State.AimbotFOV)
        Notify("QB Aimbot", v and "Hold RIGHT CLICK to aim at nearest receiver!" or "Disabled.", 4)
    end
})

QBTab:CreateSlider({
    Name = "FOV Size", Range = {50, 600}, Increment = 10,
    Suffix = "px", CurrentValue = 150, Flag = "AimbotFOV",
    Callback = function(v)
        State.AimbotFOV = v
        if FOVCircle then pcall(function() FOVCircle.Radius = v end) end
    end
})

QBTab:CreateSlider({
    Name = "Smoothness (lower = faster)", Range = {1, 30}, Increment = 1,
    Suffix = "x", CurrentValue = 8, Flag = "AimbotSmooth",
    Callback = function(v) State.AimbotSmooth = v end
})

QBTab:CreateToggle({
    Name = "Throw Prediction (Lead Target)", CurrentValue = false, Flag = "ThrowPrediction",
    Callback = function(v) State.ThrowPrediction = v end
})

QBTab:CreateSection("Receiver ESP")

QBTab:CreateToggle({
    Name = "Receiver ESP", CurrentValue = false, Flag = "ReceiverESP",
    Callback = function(v)
        if v then
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then AddESP(player, Color3.fromRGB(0, 200, 255)) end
            end
        else
            ClearAllESP()
        end
    end
})

-- =====================
-- TAB: DEFENSE
-- =====================
local DefenseTab = Window:CreateTab("🛡️ Defense", 4483362458)
DefenseTab:CreateSection("Auto Intercept")

DefenseTab:CreateToggle({
    Name = "Auto Intercept", CurrentValue = false, Flag = "AutoIntercept",
    Callback = function(v)
        State.AutoIntercept = v
        Notify("Auto Intercept", v and "Will warp to intercept airborne balls!" or "Disabled.", 3)
    end
})

DefenseTab:CreateSection("Enemy ESP")

DefenseTab:CreateToggle({
    Name = "Enemy ESP", CurrentValue = false, Flag = "EnemyESP",
    Callback = function(v)
        if v then
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then AddESP(player, State.ESPColor) end
            end
        else
            ClearAllESP()
        end
    end
})

DefenseTab:CreateColorPicker({
    Name = "Enemy ESP Color", Color = Color3.fromRGB(255, 50, 50), Flag = "ESPColor",
    Callback = function(v)
        State.ESPColor = v
        for _, box in pairs(ESPBoxes) do
            if box and box.Parent then box.Color3 = v box.SurfaceColor3 = v end
        end
    end
})

DefenseTab:CreateButton({
    Name = "Teleport Behind Nearest Enemy",
    Callback = function()
        local root = GetRoot()
        if not root then return end
        local closest, closestDist = nil, math.huge
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local pr = player.Character:FindFirstChild("HumanoidRootPart")
                if pr then
                    local d = (pr.Position - root.Position).Magnitude
                    if d < closestDist then closestDist = d closest = pr end
                end
            end
        end
        if closest then
            root.CFrame = closest.CFrame * CFrame.new(0, 2, 4)
            Notify("Teleport", "Warped behind enemy!", 2)
        else
            Notify("Error", "No enemy found.", 3)
        end
    end
})

-- =====================
-- TAB: VISUALS
-- =====================
local VisualsTab = Window:CreateTab("🎨 Visuals", 4483362458)
VisualsTab:CreateSection("Environment")

VisualsTab:CreateToggle({
    Name = "Fullbright", CurrentValue = false, Flag = "Fullbright",
    Callback = function(v)
        State.Fullbright = v
        local L = game:GetService("Lighting")
        if v then
            L.Brightness      = 10
            L.ClockTime       = 14
            L.FogEnd          = 100000
            L.GlobalShadows   = false
            L.Ambient         = Color3.fromRGB(255, 255, 255)
            L.OutdoorAmbient  = Color3.fromRGB(255, 255, 255)
        else
            L.Brightness      = 1
            L.ClockTime       = 14
            L.FogEnd          = 10000
            L.GlobalShadows   = true
            L.Ambient         = Color3.fromRGB(127, 127, 127)
            L.OutdoorAmbient  = Color3.fromRGB(127, 127, 127)
        end
    end
})

VisualsTab:CreateSection("Camera")

VisualsTab:CreateSlider({
    Name = "Field of View", Range = {70, 120}, Increment = 1,
    Suffix = "°", CurrentValue = 70, Flag = "FOVSlider",
    Callback = function(v) Camera.FieldOfView = v end
})

-- =====================
-- TAB: MISC
-- =====================
local MiscTab = Window:CreateTab("⚙️ Misc", 4483362458)
MiscTab:CreateSection("Teleports")

MiscTab:CreateButton({
    Name = "Teleport to Endzone",
    Callback = function()
        local root = GetRoot()
        if not root then return end
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") then
                local n = obj.Name:lower()
                if n:find("endzone") or n:find("end zone") or n:find("touchdown") then
                    root.CFrame = CFrame.new(obj.Position + Vector3.new(0, 5, 0))
                    Notify("Endzone", "Teleported!", 3)
                    return
                end
            end
        end
        Notify("Error", "Endzone not found.", 3)
    end
})

MiscTab:CreateButton({
    Name = "Teleport to Goal Post",
    Callback = function()
        local root = GetRoot()
        if not root then return end
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") then
                local n = obj.Name:lower()
                if n:find("goal") or n:find("upright") or n:find("fieldgoal") then
                    root.CFrame = CFrame.new(obj.Position + Vector3.new(0, 10, 0))
                    Notify("Goal Post", "Teleported!", 3)
                    return
                end
            end
        end
        Notify("Error", "Goal post not found.", 3)
    end
})

MiscTab:CreateSection("Server")

MiscTab:CreateButton({
    Name = "Rejoin Server",
    Callback = function()
        game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
    end
})

-- =====================================================================
-- MAIN HEARTBEAT LOOP
-- =====================================================================
RunService.Heartbeat:Connect(function(dt)
    local root  = GetRoot()
    local human = GetHuman()

    -- Speed
    if State.SpeedEnabled and human then
        human.WalkSpeed = State.SpeedValue
    end

    -- Jump
    if State.JumpEnabled and human then
        human.JumpPower = State.JumpValue
    end

    -- Noclip
    if State.NoclipEnabled then
        local char = GetChar()
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end

    -- Infinite Stamina
    if State.InfStamina then
        local char = GetChar()
        if char then
            for _, obj in ipairs(char:GetDescendants()) do
                if obj:IsA("NumberValue") or obj:IsA("IntValue") then
                    local n = obj.Name:lower()
                    if n:find("stamina") or n:find("energy") or n:find("boost") or n:find("endurance") then
                        pcall(function() obj.Value = 100 end)
                    end
                end
            end
        end
    end

    -- Ball Features
    local ball = FindBall()

    if ball then

        -- Ball Magnet
        if State.BallMagnet and root then
            local dist = (ball.Position - root.Position).Magnitude
            if dist < State.MagnetRadius then
                local targetPos = root.Position + Vector3.new(0, 2, 0)
                ball.CFrame = ball.CFrame:Lerp(CFrame.new(targetPos), State.MagnetStrength)
                pcall(function() ball.AssemblyLinearVelocity = Vector3.new(0, 0, 0) end)
            end
        end

        -- Ball Trail
        if State.BallTrail then
            if not TrailObj or not TrailObj.Parent or TrailObj.Parent ~= ball then
                CleanupTrail()
                local a0 = Instance.new("Attachment", ball)
                a0.Position = Vector3.new(0, 0.5, 0)
                local a1 = Instance.new("Attachment", ball)
                a1.Position = Vector3.new(0, -0.5, 0)
                local trail = Instance.new("Trail", ball)
                trail.Attachment0  = a0
                trail.Attachment1  = a1
                trail.Lifetime     = 0.6
                trail.MinLength    = 0
                trail.FaceCamera   = true
                trail.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, State.TrailColor),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255))
                })
                trail.Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(1, 1)
                })
                trail.WidthScale = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1.2),
                    NumberSequenceKeypoint.new(1, 0)
                })
                TrailAttach0 = a0
                TrailAttach1 = a1
                TrailObj     = trail
            end
        elseif TrailObj then
            CleanupTrail()
        end

        -- Ball ESP
        if State.BallESP then
            local existing = workspace:FindFirstChild("_BallESP")
            if not existing then
                local box = Instance.new("SelectionBox", workspace)
                box.Name                = "_BallESP"
                box.Adornee             = ball
                box.Color3              = Color3.fromRGB(255, 220, 0)
                box.LineThickness       = 0.06
                box.SurfaceTransparency = 0.75
                box.SurfaceColor3       = Color3.fromRGB(255, 180, 0)
            elseif existing.Adornee ~= ball then
                existing.Adornee = ball
            end
        else
            local existing = workspace:FindFirstChild("_BallESP")
            if existing then existing:Destroy() end
        end

        -- Auto Catch
        if State.AutoCatch and root then
            local vel = Vector3.new()
            pcall(function() vel = ball.AssemblyLinearVelocity end)
            if vel.Magnitude > 5 then
                local dist = (ball.Position - root.Position).Magnitude
                if dist < State.CatchRadius then
                    root.CFrame = CFrame.new(ball.Position + Vector3.new(0, 3, 0))
                end
            end
        end

        -- Auto Intercept
        if State.AutoIntercept and root then
            local vel = Vector3.new()
            pcall(function() vel = ball.AssemblyLinearVelocity end)
            local isAirborne = ball.Position.Y > (root.Position.Y + 4) and vel.Magnitude > 10
            if isAirborne then
                local futurePos = ball.Position + vel * 0.4
                local dist = (futurePos - root.Position).Magnitude
                if dist < 80 then
                    root.CFrame = CFrame.new(futurePos + Vector3.new(0, 2, 0))
                end
            end
        end

    end -- end ball block

    -- QB Aimbot (only while right mouse held)
    if State.QBAimbot and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        local bestTarget = nil
        local bestDist   = State.AimbotFOV

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local tr  = player.Character:FindFirstChild("HumanoidRootPart")
                local hum = player.Character:FindFirstChildOfClass("Humanoid")
                if tr and hum and hum.Health > 0 then
                    local sd = ScreenDistFromCenter(tr.Position)
                    if sd < bestDist then
                        bestDist   = sd
                        bestTarget = tr
                    end
                end
            end
        end

        if bestTarget then
            local aimPos = bestTarget.Position + Vector3.new(0, 1.5, 0)
            if State.ThrowPrediction then
                local tv = Vector3.new()
                pcall(function() tv = bestTarget.AssemblyLinearVelocity end)
                aimPos = aimPos + tv * 0.3
            end
            local camCF  = Camera.CFrame
            local lookAt = CFrame.new(camCF.Position, aimPos)
            Camera.CFrame = camCF:Lerp(lookAt, 1 / State.AimbotSmooth)
        end
    end

    -- Keep FOV circle centered
    if FOVCircle then
        pcall(function()
            FOVCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
        end)
    end

    -- Keep ESP boxes pointing at correct character
    for player, box in pairs(ESPBoxes) do
        if box and box.Parent and player.Character then
            box.Adornee = player.Character
        end
    end

end)

-- =====================
-- PLAYER EVENTS
-- =====================
Players.PlayerRemoving:Connect(function(player)
    RemoveESP(player)
end)

LocalPlayer.CharacterAdded:Connect(function()
    CleanupTrail()
end)

-- =====================
-- STARTUP
-- =====================
task.wait(1)
Notify("🏈 American Football Script", "Loaded! QB Aimbot = hold Right Click. Use Debug button to find ball name.", 7)
Rayfield:LoadConfiguration()
