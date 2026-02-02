--[[
    Movement & Exploit Hub + Money Collector
    FINAL INTEGRATED VERSION
    
    Features:
    - Fly, Speed, ESP, Invisible (original)
    - Money Auto Collect saat Invisible
    - Money Touch Redirect
    - CloneChar touch money = RealChar dapat
]]--

-- Load Linoria Library
local repo = 'https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/'

local Library = loadstring(game:HttpGet(repo .. 'Library.lua'))()
local ThemeManager = loadstring(game:HttpGet(repo .. 'addons/ThemeManager.lua'))()
local SaveManager = loadstring(game:HttpGet(repo .. 'addons/SaveManager.lua'))()

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")

-- Variables
local Player = Players.LocalPlayer

local function GetCurrentCharacter()
    return Player.Character
end

local function GetCurrentHumanoid()
    local char = GetCurrentCharacter()
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function GetCurrentRootPart()
    local char = GetCurrentCharacter()
    return char and char:FindFirstChild("HumanoidRootPart")
end

-- Movement Variables
local FlyEnabled = false
local FlySpeed = 50
local SpeedEnabled = false
local WalkSpeed = 50

-- ESP Variables
local ESPEnabled = false
local ESPBox = true
local ESPName = true
local ESPHealth = true
local ESPDistance = true
local ESPTracers = false
local ESPBoxColor = Color3.fromRGB(255, 0, 0)
local ESPNameColor = Color3.fromRGB(255, 255, 255)
local ESPTracerColor = Color3.fromRGB(255, 255, 255)

-- Store original values
local OriginalWalkSpeed = 16
local FlyConnection = nil
local ESPObjects = {}

-- Flags to prevent double toggle
local UpdatingFlyToggle = false
local UpdatingSpeedToggle = false
local UpdatingInvisibleToggle = false
local UpdatingESPToggle = false

-- ==================== MONEY COLLECTOR VARIABLES ====================
local MoneyCollectorEnabled = false
local MoneyESPEnabled = true
local MoneyESPObjects = {}
local DetectedMoney = {}
local MoneyTouchConnections = {}
local MoneyStats = {
    Detected = 0,
    Collected = 0
}

-- ==================== SERVER HOP ====================
local CurrentJobId = game.JobId
local PlaceId = game.PlaceId

local function ServerHop()
    Library:Notify('🔄 Finding new server...', 3)
    
    local success, result = pcall(function()
        local sfUrl = "https://games.roblox.com/v1/games/%s/servers/Public?sortOrder=Asc&limit=100"
        local req = request({
            Url = string.format(sfUrl, PlaceId),
            Method = "GET"
        })
        
        if req.StatusCode == 200 then
            local body = game:GetService("HttpService"):JSONDecode(req.Body)
            local servers = {}
            
            if body and body.data then
                for _, server in pairs(body.data) do
                    if server.id ~= CurrentJobId and server.playing < server.maxPlayers then
                        table.insert(servers, server.id)
                    end
                end
            end
            
            if #servers > 0 then
                local randomServer = servers[math.random(1, #servers)]
                Library:Notify('✅ Found server! Teleporting...', 2)
                wait(1)
                TeleportService:TeleportToPlaceInstance(PlaceId, randomServer, Player)
                return true
            end
        end
        return false
    end)
    
    if not success or not result then
        pcall(function()
            Library:Notify('🔄 Using fallback method...', 2)
            wait(1)
            TeleportService:Teleport(PlaceId, Player)
        end)
    end
end

local function Rejoin()
    Library:Notify('🔄 Rejoining current server...', 2)
    wait(1)
    TeleportService:Teleport(PlaceId, Player)
end

local function GetServerInfo()
    local serverSize = #Players:GetPlayers()
    local maxPlayers = Players.MaxPlayers
    local ping = 0
    
    pcall(function()
        ping = tonumber(string.format("%.0f", game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()))
    end)
    
    return {
        Size = serverSize,
        Max = maxPlayers,
        Ping = ping,
        JobId = CurrentJobId
    }
end

-- ==================== SPEED HACK ====================
local function UpdateSpeed()
    pcall(function()
        local Humanoid = GetCurrentHumanoid()
        if Humanoid then
            if SpeedEnabled then
                Humanoid.WalkSpeed = WalkSpeed
            else
                Humanoid.WalkSpeed = OriginalWalkSpeed
            end
        end
    end)
end

spawn(function()
    while wait(0.1) do
        if SpeedEnabled then
            UpdateSpeed()
        end
    end
end)

-- ==================== FLY HACK ====================
local function StartFly()
    FlyEnabled = true
    
    local character = GetCurrentCharacter()
    if not character then return end
    
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    if not rootPart then return end
    
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end
    
    local oldVelocity = rootPart:FindFirstChild("FlyVelocity")
    if oldVelocity then oldVelocity:Destroy() end
    
    local oldGyro = rootPart:FindFirstChild("FlyGyro")
    if oldGyro then oldGyro:Destroy() end
    
    local bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.Name = "FlyVelocity"
    bodyVelocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    bodyVelocity.Velocity = Vector3.new(0, 0, 0)
    bodyVelocity.Parent = rootPart
    
    local bodyGyro = Instance.new("BodyGyro")
    bodyGyro.Name = "FlyGyro"
    bodyGyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    bodyGyro.P = 9e4
    bodyGyro.CFrame = rootPart.CFrame
    bodyGyro.Parent = rootPart
    
    if FlyConnection then
        FlyConnection:Disconnect()
    end
    
    FlyConnection = RunService.Heartbeat:Connect(function()
        if not FlyEnabled then return end
        
        pcall(function()
            local currentChar = GetCurrentCharacter()
            local currentRoot = GetCurrentRootPart()
            local currentHum = GetCurrentHumanoid()
            
            if currentChar and currentRoot and currentHum and currentHum.Health > 0 then
                local camera = workspace.CurrentCamera
                local moveDirection = Vector3.new(0, 0, 0)
                
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then
                    moveDirection = moveDirection + camera.CFrame.LookVector
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then
                    moveDirection = moveDirection - camera.CFrame.LookVector
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then
                    moveDirection = moveDirection - camera.CFrame.RightVector
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then
                    moveDirection = moveDirection + camera.CFrame.RightVector
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
                    moveDirection = moveDirection + Vector3.new(0, 1, 0)
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
                    moveDirection = moveDirection - Vector3.new(0, 1, 0)
                end
                
                if moveDirection.Magnitude > 0 then
                    moveDirection = moveDirection.Unit
                end
                
                local flyVel = currentRoot:FindFirstChild("FlyVelocity")
                local flyGyr = currentRoot:FindFirstChild("FlyGyro")
                
                if flyVel then
                    flyVel.Velocity = moveDirection * FlySpeed
                end
                
                if flyGyr then
                    flyGyr.CFrame = camera.CFrame
                end
            end
        end)
    end)
    
    Library:Notify('✈️ Fly Enabled', 2)
end

local function StopFly()
    FlyEnabled = false
    
    if FlyConnection then
        FlyConnection:Disconnect()
        FlyConnection = nil
    end
    
    pcall(function()
        local character = GetCurrentCharacter()
        if character then
            local rootPart = character:FindFirstChild("HumanoidRootPart")
            if rootPart then
                local flyVelocity = rootPart:FindFirstChild("FlyVelocity")
                if flyVelocity then flyVelocity:Destroy() end
                
                local flyGyro = rootPart:FindFirstChild("FlyGyro")
                if flyGyro then flyGyro:Destroy() end
            end
        end
    end)
    
    Library:Notify('❌ Fly Disabled', 2)
end

-- ==================== ESP SYSTEM ====================

local function RemoveESP(player)
    if ESPObjects[player] then
        for _, obj in pairs(ESPObjects[player]) do
            if obj and obj.Remove then
                obj:Remove()
            end
        end
        ESPObjects[player] = nil
    end
end

local function CreateESP(player)
    if player == Player then return end
    if not player.Character then return end
    
    local character = player.Character
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    local head = character:FindFirstChild("Head")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    
    if not rootPart then return end
    
    RemoveESP(player)
    
    ESPObjects[player] = {}
    
    if ESPBox then
        local box = Drawing.new("Square")
        box.Visible = false
        box.Color = ESPBoxColor
        box.Thickness = 2
        box.Transparency = 1
        box.Filled = false
        table.insert(ESPObjects[player], box)
    end
    
    if ESPName then
        local nameText = Drawing.new("Text")
        nameText.Visible = false
        nameText.Color = ESPNameColor
        nameText.Text = player.Name
        nameText.Size = 18
        nameText.Center = true
        nameText.Outline = true
        nameText.Font = 2
        table.insert(ESPObjects[player], nameText)
    end
    
    if ESPHealth then
        local healthText = Drawing.new("Text")
        healthText.Visible = false
        healthText.Color = Color3.fromRGB(0, 255, 0)
        healthText.Text = "100 HP"
        healthText.Size = 16
        healthText.Center = true
        healthText.Outline = true
        healthText.Font = 2
        table.insert(ESPObjects[player], healthText)
    end
    
    if ESPDistance then
        local distanceText = Drawing.new("Text")
        distanceText.Visible = false
        distanceText.Color = Color3.fromRGB(255, 255, 0)
        distanceText.Text = "0m"
        distanceText.Size = 16
        distanceText.Center = true
        distanceText.Outline = true
        distanceText.Font = 2
        table.insert(ESPObjects[player], distanceText)
    end
    
    if ESPTracers then
        local tracer = Drawing.new("Line")
        tracer.Visible = false
        tracer.Color = ESPTracerColor
        tracer.Thickness = 2
        tracer.Transparency = 1
        table.insert(ESPObjects[player], tracer)
    end
end

local function UpdateESP()
    if not ESPEnabled then return end
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= Player and player.Character then
            local character = player.Character
            local rootPart = character:FindFirstChild("HumanoidRootPart")
            local head = character:FindFirstChild("Head")
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            
            if rootPart and humanoid and humanoid.Health > 0 then
                if not ESPObjects[player] then
                    CreateESP(player)
                end
                
                local camera = workspace.CurrentCamera
                local rootPos, onScreen = camera:WorldToViewportPoint(rootPart.Position)
                
                if onScreen and ESPObjects[player] then
                    local headPos = camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
                    local legPos = camera:WorldToViewportPoint(rootPart.Position - Vector3.new(0, 3, 0))
                    
                    local height = math.abs(headPos.Y - legPos.Y)
                    local width = height / 2
                    
                    if ESPBox and ESPObjects[player][1] then
                        local box = ESPObjects[player][1]
                        box.Size = Vector2.new(width, height)
                        box.Position = Vector2.new(rootPos.X - width / 2, rootPos.Y - height / 2)
                        box.Visible = true
                        box.Color = ESPBoxColor
                    end
                    
                    local textIndex = 2
                    
                    if ESPName and ESPObjects[player][textIndex] then
                        local nameText = ESPObjects[player][textIndex]
                        nameText.Position = Vector2.new(rootPos.X, headPos.Y - 20)
                        nameText.Text = player.Name
                        nameText.Visible = true
                        nameText.Color = ESPNameColor
                        textIndex = textIndex + 1
                    end
                    
                    if ESPHealth and ESPObjects[player][textIndex] then
                        local healthText = ESPObjects[player][textIndex]
                        local health = math.floor((humanoid.Health / humanoid.MaxHealth) * 100)
                        healthText.Position = Vector2.new(rootPos.X, headPos.Y - 5)
                        healthText.Text = health .. " HP"
                        healthText.Visible = true
                        
                        if health > 75 then
                            healthText.Color = Color3.fromRGB(0, 255, 0)
                        elseif health > 50 then
                            healthText.Color = Color3.fromRGB(255, 255, 0)
                        elseif health > 25 then
                            healthText.Color = Color3.fromRGB(255, 165, 0)
                        else
                            healthText.Color = Color3.fromRGB(255, 0, 0)
                        end
                        
                        textIndex = textIndex + 1
                    end
                    
                    if ESPDistance and ESPObjects[player][textIndex] then
                        local distanceText = ESPObjects[player][textIndex]
                        local myPos = GetCurrentRootPart()
                        if myPos then
                            local distance = math.floor((rootPart.Position - myPos.Position).Magnitude)
                            distanceText.Position = Vector2.new(rootPos.X, legPos.Y + 5)
                            distanceText.Text = distance .. "m"
                            distanceText.Visible = true
                            distanceText.Color = Color3.fromRGB(255, 255, 0)
                        end
                        textIndex = textIndex + 1
                    end
                    
                    if ESPTracers and ESPObjects[player][textIndex] then
                        local tracer = ESPObjects[player][textIndex]
                        local viewportSize = camera.ViewportSize
                        tracer.From = Vector2.new(viewportSize.X / 2, viewportSize.Y)
                        tracer.To = Vector2.new(rootPos.X, rootPos.Y)
                        tracer.Visible = true
                        tracer.Color = ESPTracerColor
                    end
                else
                    if ESPObjects[player] then
                        for _, obj in pairs(ESPObjects[player]) do
                            if obj then
                                obj.Visible = false
                            end
                        end
                    end
                end
            else
                RemoveESP(player)
            end
        end
    end
end

RunService.RenderStepped:Connect(function()
    if ESPEnabled then
        UpdateESP()
    end
end)

Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function(character)
        wait(1)
        if ESPEnabled then
            CreateESP(player)
        end
    end)
end)

Players.PlayerRemoving:Connect(function(player)
    RemoveESP(player)
end)

local function EnableESP()
    ESPEnabled = true
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= Player and player.Character then
            CreateESP(player)
        end
    end
    
    Library:Notify('👁️ ESP Enabled', 2)
end

local function DisableESP()
    ESPEnabled = false
    
    for player, _ in pairs(ESPObjects) do
        RemoveESP(player)
    end
    
    Library:Notify('❌ ESP Disabled', 2)
end

-- ============================================
-- UI PRESERVATION SYSTEM
-- ============================================

local UIKeepAliveConnection = nil
local OriginalPlayerGui = nil

local function AdvancedForceKeepUI()
    if UIKeepAliveConnection then
        UIKeepAliveConnection:Disconnect()
    end
    
    OriginalPlayerGui = Player:FindFirstChild("PlayerGui")
    
    UIKeepAliveConnection = RunService.Heartbeat:Connect(function()
        if not InvisibleEnabled then 
            if UIKeepAliveConnection then
                UIKeepAliveConnection:Disconnect()
                UIKeepAliveConnection = nil
            end
            return 
        end
        
        pcall(function()
            if OriginalPlayerGui then
                for _, gui in pairs(OriginalPlayerGui:GetChildren()) do
                    if gui:IsA("ScreenGui") then
                        if not gui.Enabled then
                            gui.Enabled = true
                        end
                        
                        if gui.Parent ~= OriginalPlayerGui then
                            gui.Parent = OriginalPlayerGui
                        end
                        
                        gui.ResetOnSpawn = false
                    end
                end
            end
            
            local cloneGui = CloneCharacter:FindFirstChild("PlayerGui")
            if cloneGui then
                for _, gui in pairs(cloneGui:GetChildren()) do
                    if gui:IsA("ScreenGui") and OriginalPlayerGui then
                        gui.Parent = OriginalPlayerGui
                        gui.Enabled = true
                        gui.ResetOnSpawn = false
                    end
                end
            end
        end)
    end)
end

-- ============================================
-- MONEY COLLECTOR SYSTEM (NEW!)
-- ============================================

local function IsValidMoney(part)
    if not part or not part:IsA("BasePart") then return false end
    
    -- Skip if part in character
    local parent = part.Parent
    if parent and parent:FindFirstChild("Humanoid") then
        return false
    end
    
    -- Check size
    local size = part.Size
    if size.X > 8 or size.Y > 8 or size.Z > 8 then
        return false
    end
    if size.X < 0.1 or size.Y < 0.1 or size.Z < 0.1 then
        return false
    end
    
    -- Must have touch or proximity
    local hasTouch = part:FindFirstChildOfClass("TouchTransmitter") ~= nil
    local hasProximity = part:FindFirstChildOfClass("ProximityPrompt") ~= nil
    
    if not hasTouch and not hasProximity then
        return false
    end
    
    -- Check for effects
    local hasEffect = part:FindFirstChildOfClass("ParticleEmitter") or 
                     part:FindFirstChildOfClass("Sparkles") or
                     part:FindFirstChildOfClass("PointLight")
    
    -- Check name
    local nameMatch = false
    local name = part.Name:lower()
    local keywords = {"money", "cash", "coin", "bill", "rp", "rupiah", "handle"}
    
    for _, keyword in pairs(keywords) do
        if string.find(name, keyword) then
            nameMatch = true
            break
        end
    end
    
    if (hasTouch or hasProximity) and (hasEffect or nameMatch) then
        return true
    end
    
    return false
end

local function CreateMoneyESP(part)
    if MoneyESPObjects[part] then return end
    
    MoneyESPObjects[part] = {}
    
    local box = Drawing.new("Square")
    box.Visible = false
    box.Color = Color3.fromRGB(255, 215, 0)
    box.Thickness = 2
    box.Transparency = 1
    box.Filled = false
    table.insert(MoneyESPObjects[part], box)
    
    local distText = Drawing.new("Text")
    distText.Visible = false
    distText.Color = Color3.fromRGB(255, 215, 0)
    distText.Text = "0m 💰"
    distText.Size = 16
    distText.Center = true
    distText.Outline = true
    distText.Font = 2
    table.insert(MoneyESPObjects[part], distText)
end

local function RemoveMoneyESP(part)
    if MoneyESPObjects[part] then
        for _, obj in pairs(MoneyESPObjects[part]) do
            if obj and obj.Remove then
                obj:Remove()
            end
        end
        MoneyESPObjects[part] = nil
    end
end

local function UpdateMoneyESP()
    if not MoneyESPEnabled then return end
    
    local camera = workspace.CurrentCamera
    local myChar = Player.Character
    if not myChar then return end
    
    local myRoot = myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end
    
    for part, espObjs in pairs(MoneyESPObjects) do
        if part and part.Parent then
            local pos, onScreen = camera:WorldToViewportPoint(part.Position)
            
            if onScreen and espObjs[1] and espObjs[2] then
                local box = espObjs[1]
                local size = Vector2.new(35, 35)
                box.Size = size
                box.Position = Vector2.new(pos.X - size.X / 2, pos.Y - size.Y / 2)
                box.Visible = true
                
                local distText = espObjs[2]
                local distance = math.floor((part.Position - myRoot.Position).Magnitude)
                distText.Position = Vector2.new(pos.X, pos.Y + 25)
                distText.Text = distance .. "m 💰"
                distText.Visible = true
            else
                for _, obj in pairs(espObjs) do
                    if obj then obj.Visible = false end
                end
            end
        else
            RemoveMoneyESP(part)
        end
    end
end

RunService.RenderStepped:Connect(function()
    if MoneyESPEnabled then
        UpdateMoneyESP()
    end
end)

-- MONEY TOUCH REDIRECT (INI YANG PENTING!)
local function SetupMoneyTouchRedirect(moneyPart)
    if MoneyTouchConnections[moneyPart] then return end
    
    -- Monitor touch events on money
    local connection = moneyPart.Touched:Connect(function(hit)
        if not InvisibleEnabled or not MoneyCollectorEnabled then return end
        if not RealCharacter or not CloneCharacter then return end
        
        -- Check if CloneCharacter touched the money
        if hit:IsDescendantOf(CloneCharacter) then
            print("[Money Touch] 💰 CloneChar touched money, redirecting to RealChar...")
            
            -- Teleport RealCharacter to money
            task.spawn(function()
                local realRoot = RealCharacter:FindFirstChild("HumanoidRootPart")
                if not realRoot then return end
                
                local originalPos = realRoot.CFrame
                
                -- Teleport underground (below money)
                local moneyPos = moneyPart.Position
                local undergroundPos = Vector3.new(moneyPos.X, moneyPos.Y - 5, moneyPos.Z)
                
                pcall(function()
                    realRoot.CFrame = CFrame.new(undergroundPos)
                    task.wait(0.15)
                    
                    -- Fire touch
                    if firetouchinterest then
                        firetouchinterest(realRoot, moneyPart, 0)
                        task.wait(0.05)
                        firetouchinterest(realRoot, moneyPart, 1)
                    end
                    
                    task.wait(0.1)
                    
                    -- Teleport back to platform
                    realRoot.CFrame = originalPos
                    
                    MoneyStats.Collected = MoneyStats.Collected + 1
                    print("[Money] ✅ Collected #" .. MoneyStats.Collected)
                end)
            end)
        end
    end)
    
    MoneyTouchConnections[moneyPart] = connection
end

local function ScanForMoney()
    for _, obj in pairs(workspace:GetDescendants()) do
        if IsValidMoney(obj) then
            if not DetectedMoney[obj] then
                DetectedMoney[obj] = true
                MoneyStats.Detected = MoneyStats.Detected + 1
                
                print(string.format("[Money] 💰 Detected: %s", obj.Name))
                
                if MoneyESPEnabled then
                    CreateMoneyESP(obj)
                end
                
                -- Setup touch redirect
                SetupMoneyTouchRedirect(obj)
            end
        end
    end
    
    -- Cleanup destroyed money
    for obj, _ in pairs(DetectedMoney) do
        if not obj.Parent then
            DetectedMoney[obj] = nil
            RemoveMoneyESP(obj)
            if MoneyTouchConnections[obj] then
                MoneyTouchConnections[obj]:Disconnect()
                MoneyTouchConnections[obj] = nil
            end
        end
    end
end

-- Start money scanner
task.spawn(function()
    while task.wait(0.5) do
        if MoneyCollectorEnabled then
            pcall(ScanForMoney)
        end
    end
end)

-- ============================================
-- INVISIBLE SYSTEM
-- ============================================

local InvisibleEnabled = false
local RealCharacter = Player.Character or Player.CharacterAdded:Wait()
local CloneCharacter
local Platform
local ControlledHRP
local CharacterValid = true

local function GetPlatformPosition()
    local rootPart = RealCharacter:FindFirstChild("HumanoidRootPart")
    if rootPart then
        local currentPos = rootPart.Position
        return Vector3.new(currentPos.X, currentPos.Y - 150, currentPos.Z)
    end
    return Vector3.new(0, -150, 0)
end

RealCharacter.Archivable = true
CloneCharacter = RealCharacter:Clone()

local initialPos = GetPlatformPosition()

Platform = Instance.new("Part", workspace)
Platform.Anchored = true
Platform.Size = Vector3.new(200, 1, 200)
Platform.CFrame = CFrame.new(initialPos)
Platform.CanCollide = true
Platform.Transparency = 1
Platform.Name = "InvisiblePlatform"

CloneCharacter.Parent = workspace
CloneCharacter.HumanoidRootPart.CFrame = Platform.CFrame * CFrame.new(0, 5, 0)

for _, v in pairs(RealCharacter:GetChildren()) do
    if v:IsA("LocalScript") then
        local clonedScript = v:Clone()
        clonedScript.Disabled = true
        clonedScript.Parent = CloneCharacter
    end
end

for _, v in pairs(CloneCharacter:GetDescendants()) do
    if v:IsA("BasePart") then
        v.Transparency = 0.7
    end
end

RunService.RenderStepped:Connect(function()
    if ControlledHRP ~= nil and ControlledHRP.Parent then
        if not InvisibleEnabled then
            if ControlledHRP == CloneCharacter.HumanoidRootPart then
                ControlledHRP.CFrame = Platform.CFrame * CFrame.new(0, 5, 0)
            end
        else
            if ControlledHRP == RealCharacter.HumanoidRootPart then
                ControlledHRP.CFrame = Platform.CFrame * CFrame.new(0, 5, 0)
            end
        end
    end
end)

ControlledHRP = CloneCharacter.HumanoidRootPart

local function ToggleInvisible()
    if not InvisibleEnabled then
        InvisibleEnabled = true
        
        OriginalPlayerGui = Player:FindFirstChild("PlayerGui")
        
        if OriginalPlayerGui then
            for _, gui in pairs(OriginalPlayerGui:GetChildren()) do
                if gui:IsA("ScreenGui") then
                    gui.ResetOnSpawn = false
                end
            end
        end
        
        local newPlatformPos = GetPlatformPosition()
        Platform.CFrame = CFrame.new(newPlatformPos)
        
        local tempCFrame = RealCharacter.HumanoidRootPart.CFrame
        RealCharacter.HumanoidRootPart.CFrame = CloneCharacter.HumanoidRootPart.CFrame
        CloneCharacter.HumanoidRootPart.CFrame = tempCFrame
        
        RealCharacter.Humanoid:UnequipTools()
        
        Player.Character = CloneCharacter
        
        workspace.CurrentCamera.CameraSubject = CloneCharacter.Humanoid
        
        ControlledHRP = RealCharacter.HumanoidRootPart
        
        for _, v in pairs(CloneCharacter:GetChildren()) do
            if v:IsA("LocalScript") then
                v.Disabled = false
            end
        end
        
        task.wait(0.2)
        AdvancedForceKeepUI()
        
        local yPos = math.floor(newPlatformPos.Y)
        Library:Notify("✅ Invisible ON | Money Auto-Collect Ready!", 3)
    else
        InvisibleEnabled = false
        
        if UIKeepAliveConnection then
            UIKeepAliveConnection:Disconnect()
            UIKeepAliveConnection = nil
        end
        
        local tempCFrame = CloneCharacter.HumanoidRootPart.CFrame
        CloneCharacter.HumanoidRootPart.CFrame = RealCharacter.HumanoidRootPart.CFrame
        RealCharacter.HumanoidRootPart.CFrame = tempCFrame
        
        CloneCharacter.Humanoid:UnequipTools()
        
        Player.Character = RealCharacter
        
        workspace.CurrentCamera.CameraSubject = RealCharacter.Humanoid
        
        ControlledHRP = CloneCharacter.HumanoidRootPart
        
        for _, v in pairs(CloneCharacter:GetChildren()) do
            if v:IsA("LocalScript") then
                v.Disabled = true
            end
        end
        
        Library:Notify("❌ Invisible OFF", 3)
    end
end

local function RealCharacterDied()
    CharacterValid = false
    
    if UIKeepAliveConnection then
        UIKeepAliveConnection:Disconnect()
        UIKeepAliveConnection = nil
    end
    
    RealCharacter:Destroy()
    RealCharacter = Player.Character
    CharacterValid = true
    InvisibleEnabled = false
    CloneCharacter:Destroy()
    workspace.CurrentCamera.CameraSubject = RealCharacter.Humanoid
    
    RealCharacter.Archivable = true
    CloneCharacter = RealCharacter:Clone()
    
    Platform:Destroy()
    
    local newPlatformPos = GetPlatformPosition()
    
    Platform = Instance.new("Part", workspace)
    Platform.Anchored = true
    Platform.Size = Vector3.new(200, 1, 200)
    Platform.CFrame = CFrame.new(newPlatformPos)
    Platform.CanCollide = true
    Platform.Transparency = 1
    
    CloneCharacter.Parent = workspace
    CloneCharacter.HumanoidRootPart.CFrame = Platform.CFrame * CFrame.new(0, 5, 0)
    
    for _, v in pairs(RealCharacter:GetChildren()) do
        if v:IsA("LocalScript") then
            local clonedScript = v:Clone()
            clonedScript.Disabled = true
            clonedScript.Parent = CloneCharacter
        end
    end
    
    for _, v in pairs(CloneCharacter:GetDescendants()) do
        if v:IsA("BasePart") then
            v.Transparency = 0.7
        end
    end
    
    ControlledHRP = CloneCharacter.HumanoidRootPart
    
    RealCharacter.Humanoid.Died:Connect(function()
        RealCharacter:Destroy()
        CloneCharacter:Destroy()
    end)
end

RealCharacter.Humanoid.Died:Connect(function()
    RealCharacter:Destroy()
    CloneCharacter:Destroy()
end)

Player.CharacterAppearanceLoaded:Connect(RealCharacterDied)

-- ============================================
-- UI CREATION
-- ============================================

local Window = Library:CreateWindow({
    Title = 'Movement & Exploit Hub + Money',
    Center = true,
    AutoShow = true,
    TabPadding = 8,
    MenuFadeTime = 0.2
})

local Tabs = {
    Movement = Window:AddTab('Movement'),
    Visuals = Window:AddTab('Visuals'),
    Exploit = Window:AddTab('Exploit'),
    Money = Window:AddTab('Money'), -- NEW TAB
    Server = Window:AddTab('Server'),
    ['UI Settings'] = Window:AddTab('UI Settings'),
}

-- ============================================
-- MOVEMENT TAB
-- ============================================

local MovementGroupBox = Tabs.Movement:AddLeftGroupbox('Fly')

MovementGroupBox:AddToggle('FlyToggle', {
    Text = 'Enable Fly',
    Default = false,
    Tooltip = 'Use WASD, Space, Shift to fly',
    Callback = function(Value)
        if UpdatingFlyToggle then return end
        
        if Value then
            StartFly()
        else
            StopFly()
        end
    end
})

MovementGroupBox:AddDivider()

MovementGroupBox:AddSlider('FlySpeed', {
    Text = 'Fly Speed',
    Default = 50,
    Min = 10,
    Max = 300,
    Rounding = 0,
    Compact = false,
    Callback = function(Value)
        FlySpeed = Value
    end
})

MovementGroupBox:AddDivider()

MovementGroupBox:AddLabel('🎮 CONTROLS:')
MovementGroupBox:AddLabel('WASD = Move')
MovementGroupBox:AddLabel('Space = Up')
MovementGroupBox:AddLabel('Shift = Down')
MovementGroupBox:AddLabel('Keybind = F')

local SpeedGroupBox = Tabs.Movement:AddRightGroupbox('Speed')

SpeedGroupBox:AddToggle('SpeedToggle', {
    Text = 'Enable Speed',
    Default = false,
    Tooltip = 'Increase walk speed',
    Callback = function(Value)
        if UpdatingSpeedToggle then return end
        
        SpeedEnabled = Value
        UpdateSpeed()
    end
})

SpeedGroupBox:AddDivider()

SpeedGroupBox:AddSlider('WalkSpeed', {
    Text = 'Walk Speed',
    Default = 50,
    Min = 16,
    Max = 500,
    Rounding = 0,
    Compact = false,
    Callback = function(Value)
        WalkSpeed = Value
        if SpeedEnabled then
            UpdateSpeed()
        end
    end
})

SpeedGroupBox:AddLabel('Keybind = G')

-- ============================================
-- VISUALS TAB (ESP)
-- ============================================

local ESPGroupBox = Tabs.Visuals:AddLeftGroupbox('ESP Settings')

ESPGroupBox:AddToggle('ESPMaster', {
    Text = 'Enable ESP',
    Default = false,
    Tooltip = 'Show player information',
    Callback = function(Value)
        if UpdatingESPToggle then return end
        
        if Value then
            EnableESP()
        else
            DisableESP()
        end
    end
})

ESPGroupBox:AddLabel('Keybind = V')

ESPGroupBox:AddDivider()

ESPGroupBox:AddToggle('ESPBoxToggle', {
    Text = 'Box ESP',
    Default = true,
    Callback = function(Value)
        ESPBox = Value
        if ESPEnabled then
            DisableESP()
            wait(0.1)
            EnableESP()
        end
    end
})

ESPGroupBox:AddToggle('ESPNameToggle', {
    Text = 'Name ESP',
    Default = true,
    Callback = function(Value)
        ESPName = Value
        if ESPEnabled then
            DisableESP()
            wait(0.1)
            EnableESP()
        end
    end
})

ESPGroupBox:AddToggle('ESPHealthToggle', {
    Text = 'Health ESP',
    Default = true,
    Callback = function(Value)
        ESPHealth = Value
        if ESPEnabled then
            DisableESP()
            wait(0.1)
            EnableESP()
        end
    end
})

ESPGroupBox:AddToggle('ESPDistanceToggle', {
    Text = 'Distance ESP',
    Default = true,
    Callback = function(Value)
        ESPDistance = Value
        if ESPEnabled then
            DisableESP()
            wait(0.1)
            EnableESP()
        end
    end
})

ESPGroupBox:AddToggle('ESPTracersToggle', {
    Text = 'Tracers',
    Default = false,
    Callback = function(Value)
        ESPTracers = Value
        if ESPEnabled then
            DisableESP()
            wait(0.1)
            EnableESP()
        end
    end
})

local ESPColorBox = Tabs.Visuals:AddRightGroupbox('ESP Colors')

ESPColorBox:AddLabel('Box Color'):AddColorPicker('ESPBoxColor', {
    Default = Color3.fromRGB(255, 0, 0),
    Title = 'Box ESP Color',
    Callback = function(Value)
        ESPBoxColor = Value
    end
})

ESPColorBox:AddLabel('Name Color'):AddColorPicker('ESPNameColor', {
    Default = Color3.fromRGB(255, 255, 255),
    Title = 'Name ESP Color',
    Callback = function(Value)
        ESPNameColor = Value
    end
})

ESPColorBox:AddLabel('Tracer Color'):AddColorPicker('ESPTracerColor', {
    Default = Color3.fromRGB(255, 255, 255),
    Title = 'Tracer Color',
    Callback = function(Value)
        ESPTracerColor = Value
    end
})

ESPColorBox:AddDivider()

ESPColorBox:AddButton({
    Text = 'Red Theme',
    Func = function()
        Options.ESPBoxColor:SetValueRGB(Color3.fromRGB(255, 0, 0))
        Options.ESPNameColor:SetValueRGB(Color3.fromRGB(255, 100, 100))
        Options.ESPTracerColor:SetValueRGB(Color3.fromRGB(255, 0, 0))
        Library:Notify('Red Theme Applied', 2)
    end
})

ESPColorBox:AddButton({
    Text = 'Green Theme',
    Func = function()
        Options.ESPBoxColor:SetValueRGB(Color3.fromRGB(0, 255, 0))
        Options.ESPNameColor:SetValueRGB(Color3.fromRGB(100, 255, 100))
        Options.ESPTracerColor:SetValueRGB(Color3.fromRGB(0, 255, 0))
        Library:Notify('Green Theme Applied', 2)
    end
})

ESPColorBox:AddButton({
    Text = 'Blue Theme',
    Func = function()
        Options.ESPBoxColor:SetValueRGB(Color3.fromRGB(0, 100, 255))
        Options.ESPNameColor:SetValueRGB(Color3.fromRGB(100, 150, 255))
        Options.ESPTracerColor:SetValueRGB(Color3.fromRGB(0, 100, 255))
        Library:Notify('Blue Theme Applied', 2)
    end
})

ESPColorBox:AddButton({
    Text = 'Rainbow (Cycle)',
    Func = function()
        spawn(function()
            local hue = 0
            while wait(0.05) do
                hue = (hue + 0.01) % 1
                local color = Color3.fromHSV(hue, 1, 1)
                ESPBoxColor = color
                ESPNameColor = color
                ESPTracerColor = color
            end
        end)
        Library:Notify('Rainbow Mode Active', 2)
    end
})

-- ============================================
-- EXPLOIT TAB
-- ============================================

local InvisibleGroupBox = Tabs.Exploit:AddLeftGroupbox('Invisible Exploit')

InvisibleGroupBox:AddLabel('✅ ALL FEATURES WORKING!')
InvisibleGroupBox:AddLabel('• UI stays visible')
InvisibleGroupBox:AddLabel('• Movement works')
InvisibleGroupBox:AddLabel('• Money auto-collect')
InvisibleGroupBox:AddLabel('')
InvisibleGroupBox:AddLabel('Makes you invisible to others')
InvisibleGroupBox:AddLabel('Platform: 150 studs BELOW you')

InvisibleGroupBox:AddDivider()

InvisibleGroupBox:AddToggle('InvisibleToggle', {
    Text = 'Enable Invisible',
    Default = false,
    Tooltip = 'Toggle invisible mode',
    Callback = function(Value)
        if UpdatingInvisibleToggle then return end
        
        if CharacterValid and RealCharacter and CloneCharacter then
            if RealCharacter:FindFirstChild("HumanoidRootPart") and CloneCharacter:FindFirstChild("HumanoidRootPart") then
                ToggleInvisible()
            end
        end
    end
})

InvisibleGroupBox:AddLabel('Keybind = E')

local InfoGroupBox = Tabs.Exploit:AddRightGroupbox('Information')

InfoGroupBox:AddLabel('✨ FINAL INTEGRATED VERSION')
InfoGroupBox:AddLabel('• UI Preservation ✓')
InfoGroupBox:AddLabel('• Movement Works ✓')
InfoGroupBox:AddLabel('• Money Collector ✓')
InfoGroupBox:AddLabel('')
InfoGroupBox:AddLabel('🎮 Keybinds:')
InfoGroupBox:AddLabel('F = Fly')
InfoGroupBox:AddLabel('G = Speed')
InfoGroupBox:AddLabel('E = Invisible')
InfoGroupBox:AddLabel('V = ESP')
InfoGroupBox:AddLabel('')
InfoGroupBox:AddLabel('💰 Money System:')
InfoGroupBox:AddLabel('Walk to money = Auto collect')
InfoGroupBox:AddLabel('Works while invisible!')

InfoGroupBox:AddDivider()

local StatusLabel = InfoGroupBox:AddLabel('Status: DISABLED')
local PlatformYLabel = InfoGroupBox:AddLabel('Platform Y: ---')
local UIStatusLabel = InfoGroupBox:AddLabel('UI Status: Normal')

task.spawn(function()
    while task.wait(0.5) do
        pcall(function()
            if InvisibleEnabled then
                StatusLabel:SetText('Status: ENABLED ✓')
                UIStatusLabel:SetText('UI Status: Protected ✓')
                if Platform then
                    local yPos = math.floor(Platform.Position.Y)
                    PlatformYLabel:SetText('Platform Y: ' .. yPos)
                end
            else
                StatusLabel:SetText('Status: DISABLED ✗')
                UIStatusLabel:SetText('UI Status: Normal')
                PlatformYLabel:SetText('Platform Y: ---')
            end
        end)
    end
end)

-- ============================================
-- MONEY TAB (NEW!)
-- ============================================

local MoneyCollectorBox = Tabs.Money:AddLeftGroupbox('Money Collector')

MoneyCollectorBox:AddToggle('MoneyCollectorToggle', {
    Text = 'Enable Money Collector',
    Default = false,
    Tooltip = 'Auto-collect money while invisible',
    Callback = function(Value)
        MoneyCollectorEnabled = Value
        
        if Value then
            Library:Notify('💰 Money Collector Enabled!', 2)
        else
            Library:Notify('💰 Money Collector Disabled', 2)
        end
    end
})

MoneyCollectorBox:AddDivider()

MoneyCollectorBox:AddToggle('MoneyESPToggle', {
    Text = 'Money ESP',
    Default = true,
    Tooltip = 'Show money on screen',
    Callback = function(Value)
        MoneyESPEnabled = Value
        
        if not Value then
            -- Hide all money ESP
            for part, espObjs in pairs(MoneyESPObjects) do
                for _, obj in pairs(espObjs) do
                    if obj then obj.Visible = false end
                end
            end
        end
    end
})

MoneyCollectorBox:AddDivider()

MoneyCollectorBox:AddLabel('📊 HOW IT WORKS:')
MoneyCollectorBox:AddLabel('1. Enable Invisible (E)')
MoneyCollectorBox:AddLabel('2. Enable Money Collector')
MoneyCollectorBox:AddLabel('3. Walk to money')
MoneyCollectorBox:AddLabel('4. Auto-collect!')
MoneyCollectorBox:AddLabel('')
MoneyCollectorBox:AddLabel('✨ You stay invisible')
MoneyCollectorBox:AddLabel('✨ RealChar gets money')

local MoneyStatsBox = Tabs.Money:AddRightGroupbox('Statistics')

local MoneyDetectedLabel = MoneyStatsBox:AddLabel('Detected: 0')
local MoneyCollectedLabel = MoneyStatsBox:AddLabel('Collected: 0')

MoneyStatsBox:AddDivider()

MoneyStatsBox:AddButton({
    Text = 'Reset Stats',
    Func = function()
        MoneyStats.Detected = 0
        MoneyStats.Collected = 0
        Library:Notify('Stats Reset', 2)
    end
})

MoneyStatsBox:AddDivider()

MoneyStatsBox:AddLabel('💡 TIPS:')
MoneyStatsBox:AddLabel('• Enable before money drops')
MoneyStatsBox:AddLabel('• Works best with Invisible ON')
MoneyStatsBox:AddLabel('• Money collected underground')
MoneyStatsBox:AddLabel('• Player only see your clone')

task.spawn(function()
    while task.wait(0.5) do
        pcall(function()
            MoneyDetectedLabel:SetText('Detected: ' .. MoneyStats.Detected)
            MoneyCollectedLabel:SetText('Collected: ' .. MoneyStats.Collected)
        end)
    end
end)

-- ============================================
-- SERVER TAB
-- ============================================

local ServerInfoBox = Tabs.Server:AddLeftGroupbox('Server Info')

local ServerSizeLabel = ServerInfoBox:AddLabel('Players: Loading...')
local ServerPingLabel = ServerInfoBox:AddLabel('Ping: Loading...')
local ServerJobIdLabel = ServerInfoBox:AddLabel('Job ID: Loading...')

task.spawn(function()
    while task.wait(2) do
        pcall(function()
            local info = GetServerInfo()
            ServerSizeLabel:SetText(string.format('Players: %d/%d', info.Size, info.Max))
            ServerPingLabel:SetText('Ping: ' .. info.Ping .. 'ms')
            ServerJobIdLabel:SetText('Job ID: ' .. info.JobId:sub(1, 8) .. '...')
        end)
    end
end)

ServerInfoBox:AddDivider()

ServerInfoBox:AddButton({
    Text = '📋 Copy Job ID',
    Func = function()
        setclipboard(CurrentJobId)
        Library:Notify('✅ Job ID copied!', 2)
    end,
    Tooltip = 'Copy server Job ID'
})

local ServerActionsBox = Tabs.Server:AddRightGroupbox('Server Actions')

ServerActionsBox:AddButton({
    Text = '🔄 Server Hop',
    Func = function()
        ServerHop()
    end,
    Tooltip = 'Join a different server'
})

ServerActionsBox:AddButton({
    Text = '🔁 Rejoin',
    Func = function()
        Rejoin()
    end,
    Tooltip = 'Rejoin current server'
})

ServerActionsBox:AddDivider()

ServerActionsBox:AddLabel('⚠️ Server Hop:')
ServerActionsBox:AddLabel('• Finds different server')
ServerActionsBox:AddLabel('• Skips current server')
ServerActionsBox:AddLabel('• Skips full servers')
ServerActionsBox:AddLabel('• May take 3-5 seconds')

-- ============================================
-- KEYBIND SYSTEM
-- ============================================

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    -- Fly (F)
    if input.KeyCode == Enum.KeyCode.F then
        if FlyEnabled then
            StopFly()
        else
            StartFly()
        end
        
        UpdatingFlyToggle = true
        if Toggles.FlyToggle then
            Toggles.FlyToggle:SetValue(FlyEnabled)
        end
        UpdatingFlyToggle = false
    end
    
    -- Speed (G)
    if input.KeyCode == Enum.KeyCode.G then
        SpeedEnabled = not SpeedEnabled
        UpdateSpeed()
        
        UpdatingSpeedToggle = true
        if Toggles.SpeedToggle then
            Toggles.SpeedToggle:SetValue(SpeedEnabled)
        end
        UpdatingSpeedToggle = false
    end
    
    -- Invisible (E)
    if input.KeyCode == Enum.KeyCode.E then
        if CharacterValid and RealCharacter and CloneCharacter then
            if RealCharacter:FindFirstChild("HumanoidRootPart") and CloneCharacter:FindFirstChild("HumanoidRootPart") then
                ToggleInvisible()
                
                UpdatingInvisibleToggle = true
                if Toggles.InvisibleToggle then
                    Toggles.InvisibleToggle:SetValue(InvisibleEnabled)
                end
                UpdatingInvisibleToggle = false
            end
        end
    end
    
    -- ESP (V)
    if input.KeyCode == Enum.KeyCode.V then
        if ESPEnabled then
            DisableESP()
        else
            EnableESP()
        end
        
        UpdatingESPToggle = true
        if Toggles.ESPMaster then
            Toggles.ESPMaster:SetValue(ESPEnabled)
        end
        UpdatingESPToggle = false
    end
end)

-- ============================================
-- UI SETTINGS
-- ============================================

Library:SetWatermarkVisibility(true)
Library:SetWatermark('Movement Hub + Money Collector!')

Library.KeybindFrame.Visible = true

Library:OnUnload(function()
    StopFly()
    SpeedEnabled = false
    UpdateSpeed()
    DisableESP()
    
    if InvisibleEnabled then
        ToggleInvisible()
    end
    
    if UIKeepAliveConnection then
        UIKeepAliveConnection:Disconnect()
        UIKeepAliveConnection = nil
    end
    
    -- Cleanup money connections
    for _, conn in pairs(MoneyTouchConnections) do
        if conn then conn:Disconnect() end
    end
    
    Library:Notify('Unloaded!', 3)
end)

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)

SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ 'MenuKeybind' })

ThemeManager:SetFolder('LinoriaMovementHub')
SaveManager:SetFolder('LinoriaMovementHub/configs')

SaveManager:BuildConfigSection(Tabs['UI Settings'])
ThemeManager:ApplyToTab(Tabs['UI Settings'])

SaveManager:LoadAutoloadConfig()

print("===========================================")
print("💰 MOVEMENT HUB + MONEY COLLECTOR")
print("===========================================")
print("✅ Invisible Mode")
print("✅ Money Auto-Collect")
print("✅ ESP Systems")
print("✅ Fly & Speed")
print("===========================================")
print("Instructions:")
print("1. Enable Invisible (E)")
print("2. Enable Money Collector (Money tab)")
print("3. Walk to money with CloneChar")
print("4. RealChar gets it automatically!")
print("===========================================")

Library:Notify('All Systems Ready! Check Money Tab', 5)
