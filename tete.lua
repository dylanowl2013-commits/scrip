local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local ESPEnabled = false
local AimbotEnabled = false
local ShowFOV = false
local FOVRadius = 150
local TargetPart = "Head"  -- Cambia a "HumanoidRootPart" si querés torso
local PredictionFactor = 0.165  -- Ajusta predicción (0.13-0.2 ideal)

-- Círculo FOV
local FOVCircle = Drawing.new("Circle")
FOVCircle.Radius = FOVRadius
FOVCircle.NumSides = 128
FOVCircle.Thickness = 3
FOVCircle.Color = Color3.fromRGB(255, 0, 0)
FOVCircle.Transparency = 0.6
FOVCircle.Filled = false
FOVCircle.Visible = false

-- Tabla de ESPs
local ESPs = {}

local function createESP(player)
    local data = {
        Box = Drawing.new("Square"),
        Name = Drawing.new("Text"),
        Tool = Drawing.new("Text"),
        Cash = Drawing.new("Text"),
        Tracer = Drawing.new("Line"),
        HealthOutline = Drawing.new("Line"),
        HealthBar = Drawing.new("Line")
    }
    
    -- Config Box
    data.Box.Filled = false
    data.Box.Thickness = 3
    data.Box.Color = Color3.fromRGB(255, 255, 255)
    data.Box.Transparency = 1
    
    -- Name
    data.Name.Size = 18
    data.Name.Center = true
    data.Name.Outline = true
    data.Name.Font = 2
    data.Name.Color = Color3.fromRGB(255, 255, 255)
    
    -- Tool
    data.Tool.Size = 15
    data.Tool.Center = true
    data.Tool.Outline = true
    data.Tool.Font = 2
    data.Tool.Color = Color3.fromRGB(0, 255, 255)
    
    -- Cash
    data.Cash.Size = 15
    data.Cash.Center = true
    data.Cash.Outline = true
    data.Cash.Font = 2
    data.Cash.Color = Color3.fromRGB(0, 255, 0)
    
    -- Tracer
    data.Tracer.Color = Color3.fromRGB(255, 0, 255)
    data.Tracer.Thickness = 2
    data.Tracer.Transparency = 0.6
    
    -- Health
    data.HealthOutline.Color = Color3.fromRGB(0, 0, 0)
    data.HealthOutline.Thickness = 4
    data.HealthBar.Thickness = 3
    data.HealthBar.Color = Color3.fromRGB(0, 255, 0)
    
    ESPs[player] = data
end

local function removeESP(player)
    if ESPs[player] then
        for i, drawObj in pairs(ESPs[player]) do
            if typeof(drawObj) == "table" then
                drawObj:Remove()
            else
                drawObj:Remove()
            end
        end
        ESPs[player] = nil
    end
end

local function updateESP()
    for player, data in pairs(ESPs) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") and player.Character:FindFirstChild("Humanoid") then
            local rootPos = player.Character.HumanoidRootPart.Position
            local humanoid = player.Character.Humanoid
            local headPos = rootPos + Vector3.new(0, 2.5, 0)
            local legPos = rootPos - Vector3.new(0, 4, 0)
            
            local top, onTopScreen = Camera:WorldToViewportPoint(headPos)
            local bottom, onBottomScreen = Camera:WorldToViewportPoint(legPos)
            local center, onScreen = Camera:WorldToViewportPoint(rootPos)
            
            if onScreen then
                local height = math.abs(top.Y - bottom.Y)
                local width = height / 2.2
                
                -- Box
                data.Box.Size = Vector2.new(width, height)
                data.Box.Position = Vector2.new(center.X - width / 2, center.Y - height / 2)
                data.Box.Visible = true
                
                -- Name
                data.Name.Text = player.Name
                data.Name.Position = Vector2.new(center.X, center.Y - height / 2 - 25)
                data.Name.Visible = true
                
                -- Tool
                local tool = player.Character:FindFirstChildOfClass("Tool")
                data.Tool.Text = tool and tool.Name or "No Weapon"
                data.Tool.Position = Vector2.new(center.X, top.Y + 2)
                data.Tool.Visible = true
                
                -- Cash
                local leaderstats = player:FindFirstChild("leaderstats")
                local cash = leaderstats and leaderstats:FindFirstChild("Cash")
                data.Cash.Text = cash and "$" .. tostring(math.floor(cash.Value)) or "$0"
                data.Cash.Position = Vector2.new(center.X, top.Y + 18)
                data.Cash.Visible = true
                
                -- Tracer
                data.Tracer.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
                data.Tracer.To = Vector2.new(center.X, center.Y)
                data.Tracer.Visible = true
                
                -- Health Bar
                local healthPercent = humanoid.Health / humanoid.MaxHealth
                local barHeight = (height * healthPercent)
                data.HealthOutline.From = Vector2.new(center.X - width / 2 - 6, center.Y - height / 2)
                data.HealthOutline.To = Vector2.new(center.X - width / 2 - 6, center.Y + height / 2)
                data.HealthOutline.Visible = true
                data.HealthBar.From = Vector2.new(center.X - width / 2 - 4, center.Y + height / 2)
                data.HealthBar.To = Vector2.new(center.X - width / 2 - 4, center.Y + height / 2 - barHeight)
                data.HealthBar.Color = Color3.fromRGB(255 - (255 * healthPercent), 255 * healthPercent, 0)
                data.HealthBar.Visible = true
            else
                data.Box.Visible = false
                data.Name.Visible = false
                data.Tool.Visible = false
                data.Cash.Visible = false
                data.Tracer.Visible = false
                data.HealthOutline.Visible = false
                data.HealthBar.Visible = false
            end
        else
            if data.Box then data.Box.Visible = false end
            if data.Name then data.Name.Visible = false end
            if data.Tool then data.Tool.Visible = false end
            if data.Cash then data.Cash.Visible = false end
            if data.Tracer then data.Tracer.Visible = false end
            if data.HealthOutline then data.HealthOutline.Visible = false end
            if data.HealthBar then data.HealthBar.Visible = false end
        end
    end
end

-- Aimbot: Encuentra closest
local function getClosestTarget()
    local closest, closestScreenDist = nil, FOVRadius
    local mousePos = UserInputService:GetMouseLocation()
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild(TargetPart) then
            local targetPart = player.Character[TargetPart]
            local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
            
            if onScreen then
                local dist = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
                if dist < closestScreenDist then
                    local predictPos = targetPart.Position
                    if PredictionFactor > 0 then
                        local velocity = targetPart.AssemblyLinearVelocity
                        predictPos = predictPos + (velocity * PredictionFactor)
                    end
                    closestScreenDist = dist
                    closest = predictPos
                end
            end
        end
    end
    return closest
end

-- Toggles con teclas
UserInputService.InputBegan:Connect(function(key, processed)
    if processed then return end
    if key.KeyCode == Enum.KeyCode.Insert then
        AimbotEnabled = not AimbotEnabled
        print("🟢 Aimbot " .. (AimbotEnabled and "ACTIVADO" or "DESACTIVADO"))
    elseif key.KeyCode == Enum.KeyCode.Delete then
        ESPEnabled = not ESPEnabled
        print("🟢 ESP " .. (ESPEnabled and "ACTIVADO" or "DESACTIVADO"))
        if not ESPEnabled then
            for p, _ in pairs(ESPs) do
                removeESP(p)
            end
        end
    elseif key.KeyCode == Enum.KeyCode.Home then
        ShowFOV = not ShowFOV
        print("🟢 FOV Circle " .. (ShowFOV and "MOSTRANDO" or "OCULTO"))
    end
end)

-- Inicializar ESP para players existentes
for _, player in pairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        createESP(player)
    end
end

Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        if ESPEnabled then
            createESP(player)
        end
    end)
end)

Players.PlayerRemoving:Connect(removeESP)

-- Loop principal
RunService.Heartbeat:Connect(function()
    FOVCircle.Position = UserInputService:GetMouseLocation()
    FOVCircle.Visible = ShowFOV
    
    if ESPEnabled then
        updateESP()
    end
end)

RunService.RenderStepped:Connect(function()
    if AimbotEnabled then
        local targetPos = getClosestTarget()
        if targetPos then
            local screenTarget, _ = Camera:WorldToViewportPoint(targetPos)
            local mousePos = UserInputService:GetMouseLocation()
            local deltaX = (screenTarget.X - mousePos.X) * 0.22  -- Smooth af
            local deltaY = (screenTarget.Y - mousePos.Y) * 0.22
            mousemoverel(deltaX, deltaY)
        end
    end
end)
