
-- MA LOGO INFINITY X ⚡
-- ONE LocalScript
-- StarterPlayer > StarterPlayerScripts

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("MALogoInfinityX")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "MALogoInfinityX"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(720, 155)
main.Position = UDim2.new(0.5, -360, 0.65, 0)
main.BackgroundColor3 = Color3.fromRGB(5, 8, 19)
main.BorderSizePixel = 0
main.Parent = gui

Instance.new("UICorner", main).CornerRadius = UDim.new(0, 15)

local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(0, 150, 255)
outline.Thickness = 2
outline.Parent = main

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, -85, 0, 42)
header.Position = UDim2.fromOffset(12, 0)
header.BackgroundTransparency = 1
header.Text = "⚡ MA LOGO INFINITY X ⚡"
header.TextColor3 = Color3.fromRGB(0, 190, 255)
header.TextSize = 21
header.Font = Enum.Font.GothamBlack
header.TextXAlignment = Enum.TextXAlignment.Left
header.Parent = main

local hide = Instance.new("TextButton")
hide.Size = UDim2.fromOffset(65, 28)
hide.Position = UDim2.new(1, -76, 0, 7)
hide.Text = "HIDE"
hide.TextColor3 = Color3.new(1,1,1)
hide.BackgroundColor3 = Color3.fromRGB(0, 100, 200)
hide.Font = Enum.Font.GothamBold
hide.Parent = main
Instance.new("UICorner", hide).CornerRadius = UDim.new(0, 8)

local scroll = Instance.new("ScrollingFrame")
scroll.Position = UDim2.fromOffset(10, 47)
scroll.Size = UDim2.new(1, -20, 0, 96)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.ScrollingDirection = Enum.ScrollingDirection.X
scroll.Parent = main

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.Padding = UDim.new(0, 8)
layout.Parent = scroll

layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    scroll.CanvasSize = UDim2.fromOffset(
        layout.AbsoluteContentSize.X + 10, 0
    )
end)

local names = {
    "ANTI TACKLE",
    "AUTO CATCH",
    "AUTO JUMP",
    "STICKY BOOST",
    "SUPER SPEED",
    "AUTO QB",
    "AUTO TD"
}

local enabled = {}
local buttons = {}

local function getCharacter()
    return player.Character
end

local function getHumanoid()
    local char = getCharacter()
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function updateButton(name)
    local button = buttons[name]
    if enabled[name] then
        button.Text = name .. "\nON"
        button.BackgroundColor3 = Color3.fromRGB(0, 125, 230)
    else
        button.Text = name .. "\nOFF"
        button.BackgroundColor3 = Color3.fromRGB(20, 28, 45)
    end
end

for _, name in ipairs(names) do
    enabled[name] = false

    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.fromOffset(90, 75)
    button.BackgroundColor3 = Color3.fromRGB(20, 28, 45)
    button.TextColor3 = Color3.new(1,1,1)
    button.TextSize = 12
    button.TextWrapped = true
    button.Font = Enum.Font.GothamBold
    button.Parent = scroll

    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 10)

    local edge = Instance.new("UIStroke")
    edge.Color = Color3.fromRGB(0, 130, 255)
    edge.Parent = button

    buttons[name] = button
    updateButton(name)

    button.Activated:Connect(function()
        enabled[name] = not enabled[name]
        updateButton(name)

        if name == "SUPER SPEED" then
            local hum = getHumanoid()
            if hum then
                hum.WalkSpeed = enabled[name] and 32 or 16
            end
        end
    end)
end

-- Auto Jump
task.spawn(function()
    while gui.Parent do
        task.wait(0.35)
        if enabled["AUTO JUMP"] then
            local hum = getHumanoid()
            if hum and hum.Health > 0 then
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end
    end
end)

-- Sticky Boost: controlled local jump boost
task.spawn(function()
    while gui.Parent do
        task.wait(0.3)
        if enabled["STICKY BOOST"] then
            local hum = getHumanoid()
            local char = getCharacter()
            local root = char and char:FindFirstChild("HumanoidRootPart")

            if hum and root
                and hum:GetState() == Enum.HumanoidStateType.Jumping then
                root.AssemblyLinearVelocity =
                    Vector3.new(
                        root.AssemblyLinearVelocity.X,
                        48,
                        root.AssemblyLinearVelocity.Z
                    )
                task.wait(1.2)
            end
        end
    end
end)

-- Reapply local speed after respawn
player.CharacterAdded:Connect(function(char)
    local hum = char:WaitForChild("Humanoid")
    task.wait(0.2)
    hum.WalkSpeed = enabled["SUPER SPEED"] and 32 or 16
end)

-- Hide / Show
local hidden = false
hide.Activated:Connect(function()
    hidden = not hidden
    scroll.Visible = not hidden
    header.Visible = not hidden
    main.Size = hidden
        and UDim2.fromOffset(110, 42)
        or UDim2.fromOffset(720, 155)
    hide.Text = hidden and "SHOW" or "HIDE"
end)

-- Drag menu on PC and mobile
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

UIS.InputChanged:Connect(function(input)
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

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

-- Blue lightning-style glow pulse
task.spawn(function()
    while gui.Parent do
        TweenService:Create(
            outline,
            TweenInfo.new(0.8),
            {Thickness = 4}
        ):Play()
        task.wait(0.8)
        TweenService:Create(
            outline,
            TweenInfo.new(0.8),
            {Thickness = 2}
        ):Play()
        task.wait(0.8)
    end
end)

print("MA LOGO INFINITY X loaded!")
