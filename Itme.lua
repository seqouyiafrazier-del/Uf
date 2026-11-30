
-- MA LOGO INFINITY X
-- Horizontal mobile/PC menu

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("MALogoRemote")

local gui = Instance.new("ScreenGui")
gui.Name = "MALogoMenu"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 620, 0, 155)
main.Position = UDim2.new(0.5, -310, 0.75, -75)
main.BackgroundColor3 = Color3.fromRGB(5, 10, 22)
main.BorderSizePixel = 0
main.Active = true
main.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = main

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(0, 145, 255)
stroke.Thickness = 2
stroke.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 38)
title.BackgroundTransparency = 1
title.Text = "⚡ MA LOGO INFINITY X ⚡"
title.TextColor3 = Color3.fromRGB(45, 165, 255)
title.TextSize = 22
title.Font = Enum.Font.GothamBlack
title.Parent = main

local buttons = {
    "AutoCatch",
    "AntiTackle",
    "AutoJump",
    "StickyBoost",
    "SuperSpeed",
    "AutoQB",
    "AutoTouchdown"
}

local states = {}
local width = 80
local gap = 6

for index, name in ipairs(buttons) do
    states[name] = false

    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.new(0, width, 0, 68)
    button.Position = UDim2.new(0, 7 + (index - 1) * (width + gap), 0, 55)
    button.BackgroundColor3 = Color3.fromRGB(15, 40, 70)
    button.TextColor3 = Color3.new(1, 1, 1)
    button.TextSize = 11
    button.TextWrapped = true
    button.Font = Enum.Font.GothamBold
    button.Text = name .. "\nOFF"
    button.Parent = main

    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(0, 8)
    bc.Parent = button

    button.Activated:Connect(function()
        states[name] = not states[name]

        button.Text = name .. (states[name] and "\nON" or "\nOFF")
        button.BackgroundColor3 = states[name]
            and Color3.fromRGB(0, 115, 220)
            or Color3.fromRGB(15, 40, 70)

        if name == "AutoJump" then
            if states[name] then
                task.spawn(function()
                    while states[name] do
                        local character = player.Character
                        local humanoid = character and
                            character:FindFirstChildOfClass("Humanoid")

                        if humanoid and humanoid.Health > 0 then
                            humanoid.Jump = true
                        end
                        task.wait(0.35)
                    end
                end)
            end

        elseif name == "StickyBoost" then
            if states[name] then
                remote:FireServer("Boost")
            end

        elseif name == "AutoTouchdown" then
            -- Automatic touchdown is handled by the server end zones.
            button.Text = "AUTO TD\nSERVER"
        else
            remote:FireServer("Toggle", states[name])
        end
    end)
end

-- Hide/show button
local hide = Instance.new("TextButton")
hide.Size = UDim2.new(0, 65, 0, 28)
hide.Position = UDim2.new(1, -72, 1, -32)
hide.BackgroundColor3 = Color3.fromRGB(0, 90, 180)
hide.Text = "HIDE"
hide.TextColor3 = Color3.new(1, 1, 1)
hide.Parent = main

hide.Activated:Connect(function()
    main.Visible = false
end)

local show = Instance.new("TextButton")
show.Size = UDim2.new(0, 90, 0, 35)
show.Position = UDim2.new(0, 10, 0.5, 0)
show.Text = "⚡ MA LOGO"
show.BackgroundColor3 = Color3.fromRGB(0, 75, 160)
show.TextColor3 = Color3.new(1, 1, 1)
show.Visible = false
show.Parent = gui

hide.Activated:Connect(function()
    show.Visible = true
end)

show.Activated:Connect(function()
    main.Visible = true
    show.Visible = false
end)

-- Drag the menu
local dragging = false
local dragStart, startPosition

title.InputBegan:Connect(function(input)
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

print("MA LOGO menu loaded")
