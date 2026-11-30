
-- MA LOGO INFINITY X
-- ServerScriptService > MALogoInfinityServer

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local remote = ReplicatedStorage:FindFirstChild("MALogoRemote")
if not remote then
    remote = Instance.new("RemoteEvent")
    remote.Name = "MALogoRemote"
    remote.Parent = ReplicatedStorage
end

local ball = workspace:WaitForChild("Football")
local homeZone = workspace:WaitForChild("HomeEndZone")
local awayZone = workspace:WaitForChild("AwayEndZone")

local BALL_SPEED = 95
local CATCH_DISTANCE = 9
local SPEED_AMOUNT = 32
local BOOST_AMOUNT = 48

local ballSpawn = ball.CFrame
local lastAutoQB = {}
local lastBoost = {}
local touchdownDebounce = {}

local function getCharacter(player)
    return player.Character
end

local function getRoot(player)
    local character = getCharacter(player)
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function getHumanoid(player)
    local character = getCharacter(player)
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function isCarrier(player)
    return ball:GetAttribute("CarrierUserId") == player.UserId
end

local function releaseBall()
    local weld = ball:FindFirstChild("BallWeld")
    if weld then
        weld:Destroy()
    end

    ball:SetAttribute("CarrierUserId", 0)
    ball.Anchored = false
    ball.CanTouch = true
    ball.Massless = false
    ball:SetNetworkOwner(nil)
end

local function giveBall(player)
    local root = getRoot(player)
    if not root or not ball or isCarrier(player) then
        return
    end

    releaseBall()

    ball.AssemblyLinearVelocity = Vector3.zero
    ball.AssemblyAngularVelocity = Vector3.zero
    ball.CFrame = root.CFrame * CFrame.new(0, 0, -2)

    ball.Massless = true
    ball.CanTouch = false
    ball:SetAttribute("CarrierUserId", player.UserId)

    local weld = Instance.new("WeldConstraint")
    weld.Name = "BallWeld"
    weld.Part0 = ball
    weld.Part1 = root
    weld.Parent = ball
end

local function throwBall(player, targetPosition)
    if not isCarrier(player) then
        return
    end

    local root = getRoot(player)
    if not root then
        return
    end

    releaseBall()
    ball.CFrame = root.CFrame * CFrame.new(0, 1, -3)

    local direction = targetPosition - ball.Position
    if direction.Magnitude < 1 then
        direction = root.CFrame.LookVector
    end

    ball.AssemblyLinearVelocity =
        direction.Unit * BALL_SPEED + Vector3.new(0, 12, 0)
end

local function findTeammate(player)
    local root = getRoot(player)
    if not root or not player.Team then
        return nil
    end

    local closestPlayer = nil
    local closestDistance = math.huge

    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player and other.Team == player.Team then
            local otherRoot = getRoot(other)
            if otherRoot then
                local distance = (otherRoot.Position - root.Position).Magnitude
                if distance < closestDistance then
                    closestDistance = distance
                    closestPlayer = other
                end
            end
        end
    end

    return closestPlayer
end

local function setupPlayer(player)
    player:SetAttribute("AntiTackle", false)
    player:SetAttribute("AutoCatch", false)
    player:SetAttribute("AutoQB", false)
    player:SetAttribute("SuperSpeed", false)
    player:SetAttribute("AutoTouchdown", false)

    local leaderstats = player:FindFirstChild("leaderstats")
    if not leaderstats then
        leaderstats = Instance.new("Folder")
        leaderstats.Name = "leaderstats"
        leaderstats.Parent = player
    end

    if not leaderstats:FindFirstChild("Touchdowns") then
        local score = Instance.new("IntValue")
        score.Name = "Touchdowns"
        score.Value = 0
        score.Parent = leaderstats
    end

    local function applySpeed()
        local humanoid = getHumanoid(player)
        if humanoid then
            humanoid.WalkSpeed = player:GetAttribute("SuperSpeed")
                and SPEED_AMOUNT or 16
        end
    end

    player.CharacterAdded:Connect(function()
        task.wait(0.3)
        applySpeed()
    end)

    player:GetAttributeChangedSignal("SuperSpeed"):Connect(applySpeed)
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in ipairs(Players:GetPlayers()) do
    setupPlayer(player)
end

remote.OnServerEvent:Connect(function(player, action, name, value)
    if action == "Toggle" then
        local allowed = {
            AntiTackle = true,
            AutoCatch = true,
            AutoQB = true,
            SuperSpeed = true,
            AutoTouchdown = true
        }

        if allowed[name] and typeof(value) == "boolean" then
            player:SetAttribute(name, value)
        end

    elseif action == "Boost" then
        if not player:GetAttribute("StickyBoost") then
            return
        end

        local now = os.clock()
        if now - (lastBoost[player] or 0) < 1.2 then
            return
        end

        local root = getRoot(player)
        if not root then
            return
        end

        local nearOpponent = false
        for _, other in ipairs(Players:GetPlayers()) do
            if other ~= player then
                local otherRoot = getRoot(other)
                if otherRoot
                    and (otherRoot.Position - root.Position).Magnitude <= 7 then
                    nearOpponent = true
                    break
                end
            end
        end

        if nearOpponent then
            lastBoost[player] = now
            root.AssemblyLinearVelocity =
                Vector3.new(root.AssemblyLinearVelocity.X, BOOST_AMOUNT,
                    root.AssemblyLinearVelocity.Z)
        end
    end
end)

-- Catch a loose football only when it is moving toward an enabled player.
RunService.Heartbeat:Connect(function()
    if ball:GetAttribute("CarrierUserId") == 0 then
        local velocity = ball.AssemblyLinearVelocity

        if velocity.Magnitude > 8 then
            for _, player in ipairs(Players:GetPlayers()) do
                if player:GetAttribute("AutoCatch") then
                    local root = getRoot(player)
                    if root then
                        local offset = root.Position - ball.Position
                        local distance = offset.Magnitude

                        if distance <= CATCH_DISTANCE and distance > 0 then
                            local approaching =
                                velocity.Unit:Dot(offset.Unit) > 0.25

                            if approaching then
                                giveBall(player)
                                break
                            end
                        end
                    end
                end
            end
        end
    end

    -- Auto QB: throw to a teammate once a teammate is available.
    local carrierId = ball:GetAttribute("CarrierUserId")
    if carrierId and carrierId ~= 0 then
        local player = Players:GetPlayerByUserId(carrierId)

        if player and player:GetAttribute("AutoQB") then
            local now = os.clock()
            if now - (lastAutoQB[player] or 0) >= 1.5 then
                local teammate = findTeammate(player)
                local teammateRoot = teammate and getRoot(teammate)

                if teammateRoot then
                    lastAutoQB[player] = now
                    throwBall(player, teammateRoot.Position)
                end
            end
        end
    end
end)

-- Normal loose-ball pickup.
ball.Touched:Connect(function(hit)
    if ball:GetAttribute("CarrierUserId") ~= 0 then
        return
    end

    local character = hit:FindFirstAncestorOfClass("Model")
    local player = character and Players:GetPlayerFromCharacter(character)

    if player and player.Character == character then
        giveBall(player)
    end
end)

local function scoreTouchdown(zone, scoringTeamName)
    zone.Touched:Connect(function(hit)
        local character = hit:FindFirstAncestorOfClass("Model")
        local player = character and Players:GetPlayerFromCharacter(character)

        if not player or not isCarrier(player) then
            return
        end

        if not player:GetAttribute("AutoTouchdown") then
            return
        end

        if not player.Team or player.Team.Name ~= scoringTeamName then
            return
        end

        local now = os.clock()
        if now - (touchdownDebounce[player] or 0) < 3 then
            return
        end
        touchdownDebounce[player] = now

        local stats = player:FindFirstChild("leaderstats")
        local score = stats and stats:FindFirstChild("Touchdowns")
        if score then
            score.Value += 1
        end

        releaseBall()
        ball.CFrame = ballSpawn
        ball.AssemblyLinearVelocity = Vector3.zero
        ball.AssemblyAngularVelocity = Vector3.zero
    end)
end

scoreTouchdown(homeZone, "Home")
scoreTouchdown(awayZone, "Away")

Players.PlayerRemoving:Connect(function(player)
    if isCarrier(player) then
        releaseBall()
    end

    lastAutoQB[player] = nil
    lastBoost[player] = nil
    touchdownDebounce[player] = nil
end)

ball:SetAttribute("CarrierUserId", 0)
-- MA LOGO INFINITY X
-- StarterPlayer > StarterPlayerScripts > MALogoInfinityMenu

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("MALogoRemote")

local gui = Instance.new("ScreenGui")
gui.Name = "MALogoInfinityX"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.fromOffset(690, 155)
main.Position = UDim2.new(0.5, -345, 0.7, 0)
main.BackgroundColor3 = Color3.fromRGB(5, 8, 18)
main.BorderSizePixel = 0
main.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 14)
corner.Parent = main

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(0, 145, 255)
stroke.Thickness = 2
stroke.Parent = main

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, -90, 0, 38)
header.Position = UDim2.fromOffset(12, 3)
header.BackgroundTransparency = 1
header.Text = "⚡ MA LOGO INFINITY X ⚡"
header.TextColor3 = Color3.fromRGB(0, 190, 255)
header.Font = Enum.Font.GothamBlack
header.TextSize = 20
header.TextXAlignment = Enum.TextXAlignment.Left
header.Parent = main

local hide = Instance.new("TextButton")
hide.Size = UDim2.fromOffset(65, 28)
hide.Position = UDim2.new(1, -76, 0, 7)
hide.BackgroundColor3 = Color3.fromRGB(0, 95, 180)
hide.Text = "HIDE"
hide.TextColor3 = Color3.new(1, 1, 1)
hide.Font = Enum.Font.GothamBold
hide.TextSize = 13
hide.Parent = main

local hideCorner = Instance.new("UICorner")
hideCorner.CornerRadius = UDim.new(0, 8)
hideCorner.Parent = hide

local scroll = Instance.new("ScrollingFrame")
scroll.Position = UDim2.fromOffset(10, 47)
scroll.Size = UDim2.new(1, -20, 0, 96)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 5
scroll.ScrollingDirection = Enum.ScrollingDirection.X
scroll.CanvasSize = UDim2.fromOffset(0, 0)
scroll.Parent = main

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll

layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    scroll.CanvasSize = UDim2.fromOffset(
        layout.AbsoluteContentSize.X + 8, 0
    )
end)

local states = {
    ["ANTI TACKLE"] = false,
    ["AUTO CATCH"] = false,
    ["AUTO JUMP"] = false,
    ["STICKY BOOST"] = false,
    ["SUPER SPEED"] = false,
    ["AUTO QB"] = false,
    ["AUTO TD"] = false
}

local serverNames = {
    ["ANTI TACKLE"] = "AntiTackle",
    ["AUTO CATCH"] = "AutoCatch",
    ["STICKY BOOST"] = "StickyBoost",
    ["SUPER SPEED"] = "SuperSpeed",
    ["AUTO QB"] = "AutoQB",
    ["AUTO TD"] = "AutoTouchdown"
}

local buttons = {}

local function updateButton(name)
    local button = buttons[name]
    if not button then return end

    if states[name] then
        button.BackgroundColor3 = Color3.fromRGB(0, 125, 230)
        button.Text = name .. "\nON"
    else
        button.BackgroundColor3 = Color3.fromRGB(22, 29, 45)
        button.Text = name .. "\nOFF"
    end
end

for name in pairs(states) do
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.fromOffset(88, 76)
    button.BackgroundColor3 = Color3.fromRGB(22, 29, 45)
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 12
    button.TextWrapped = true
    button.Parent = scroll

    local buttonCorner = Instance.new("UICorner")
    buttonCorner.CornerRadius = UDim.new(0, 10)
    buttonCorner.Parent = button

    local buttonStroke = Instance.new("UIStroke")
    buttonStroke.Color = Color3.fromRGB(0, 120, 220)
    buttonStroke.Thickness = 1
    buttonStroke.Parent = button

    buttons[name] = button
    updateButton(name)

    button.Activated:Connect(function()
        states[name] = not states[name]
        updateButton(name)

        local serverName = serverNames[name]
        if serverName then
            remote:FireServer("Toggle", serverName, states[name])
        end
    end)
end

-- Auto Jump repeats while enabled.
task.spawn(function()
    while gui.Parent do
        task.wait(0.35)

        if states["AUTO JUMP"] then
            local character = player.Character
            local humanoid = character
                and character:FindFirstChildOfClass("Humanoid")

            if humanoid and humanoid.Health > 0 then
                humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end
    end
end)

-- Sticky Boost requests a boost while jumping near another player.
task.spawn(function()
    while gui.Parent do
        task.wait(0.3)

        if states["STICKY BOOST"] then
            local character = player.Character
            local humanoid = character
                and character:FindFirstChildOfClass("Humanoid")

            if humanoid
                and humanoid:GetState() == Enum.HumanoidStateType.Jumping then
                remote:FireServer("Boost")
            end
        end
    end
end)

-- Hide and show the menu.
local hidden = false
hide.Activated:Connect(function()
    hidden = not hidden
    scroll.Visible = not hidden
    header.Visible = not hidden
    main.Size = hidden
        and UDim2.fromOffset(110, 42)
        or UDim2.fromOffset(690, 155)
    hide.Text = hidden and "SHOW" or "HIDE"
    hide.Position = hidden
        and UDim2.new(1, -76, 0, 7)
        or UDim2.new(1, -76, 0, 7)
end)

-- Drag the menu using the header area.
local dragging = false
local dragStart
local startPosition

header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (
        input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
    ) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)
player:SetAttribute("StickyBoost", false)
StickyBoost = true,
