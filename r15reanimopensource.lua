
-- reanim/custom anims

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer

-- config

local CONFIG = {
    SpeedEnabled = true,
    JumpEnabled = true,

    WalkSpeed = 25,
    JumpPower = 60,
    JumpHeight = 6.5,

    RunThreshold = 20,

    -- Set A: weird creature thing
    SetA = {
        Name = "weird creature",

        Idle = "rbxassetid://87574253549013",
        Walk = "rbxassetid://128769966446762"
    },

    -- Set B: retroslop
    SetB = {
        Name = "retroslop",

        PackId = "279144464977523",

        Idle = "rbxassetid://78525748601744",
        Walk = "rbxassetid://136350789740275",
        Run = "rbxassetid://85508943990242",

        Jump = "rbxassetid://140264514064234",
        Fall = "rbxassetid://96955767213743",

        Climb = "rbxassetid://99938091048004",

        Swim = "rbxassetid://89454360164151",
        SwimIdle = "rbxassetid://79807873453945"
    },

    -- Set C: spider creature
    SetC = {
     Name = "spider creature",

     Idle = "rbxassetid://96260113078167",
     AltIdle = "rbxassetid://120824636544367",

     Walk = "rbxassetid://72102307331327",
     Run = "rbxassetid://94022107884070",

     Jump = "rbxassetid://114196622254375",
     Fall = "rbxassetid://115485815877502",

     Climb = "rbxassetid://107884627581974",

     Swim = "rbxassetid://99249846418931",
     SwimIdle = "rbxassetid://123325633532827"
     }
}

-- cleanup last execution

local env = getgenv and getgenv() or _G

if env.AnimationControlCleanup then
    pcall(env.AnimationControlCleanup)
end

-- variables

local character
local humanoid
local animator
local rootPart
local animateScript

local originalAnimateDisabled = false

local selectedSet = 1
local animationsEnabled = true

local tracks = {}
local currentAnimation = nil

local movementConnection
local speedConnection
local jumpConnection

local connections = {}

local screenGui
local mainFrame

local animationSets = {
    CONFIG.SetA,
    CONFIG.SetB,
    CONFIG.SetC
}

-- connection management

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end

-- gui helpers

local function corner(object, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = object
end

local function stroke(object)
    local s = Instance.new("UIStroke")
    s.Color = Color3.fromRGB(120, 100, 60)
    s.Thickness = 1.5
    s.Parent = object
end

local function createButton(parent, text, y)
    local button = Instance.new("TextButton")

    button.Size = UDim2.new(1, -20, 0, 35)
    button.Position = UDim2.new(0, 10, 0, y)

    button.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    button.TextColor3 = Color3.fromRGB(255, 230, 180)

    button.Text = text
    button.Font = Enum.Font.GothamBold
    button.TextSize = 13

    button.AutoButtonColor = true
    button.Parent = parent

    corner(button, 6)
    stroke(button)

    return button
end

-- animation track management

local function stopAllTracks()
    for _, track in pairs(tracks) do
        pcall(function()
            track:Stop(0.15)
            track:Destroy()
        end)
    end

    tracks = {}
    currentAnimation = nil
end

local function loadTrack(name, id, priority, looped)
    if not id or id == "" then
        return nil
    end

    local animation = Instance.new("Animation")
    animation.AnimationId = id

    local success, track = pcall(function()
        return animator:LoadAnimation(animation)
    end)

    animation:Destroy()

    if not success then
        warn("[Animation Control] Failed to load:", name)
        return nil
    end

    track.Priority = priority
    track.Looped = looped

    tracks[name] = track

    return track
end

local function playAnimation(name)
    local track = tracks[name]

    if not track then
        return
    end

    if currentAnimation == name then
        return
    end

    for otherName, otherTrack in pairs(tracks) do
        if otherName ~= name and otherTrack.IsPlaying then
            otherTrack:Stop(0.2)
        end
    end

    currentAnimation = name

    if not track.IsPlaying then
        track:Play(0.2)
    end
end

-- gui status

local statusLabel
local selectedLabel
local toggleButton

local function updateGUI()
    if not screenGui then
        return
    end

    statusLabel.Text = animationsEnabled
        and "STATUS: ANIMATIONS ON"
        or "STATUS: ANIMATIONS OFF"

    statusLabel.TextColor3 = animationsEnabled
        and Color3.fromRGB(100, 230, 130)
        or Color3.fromRGB(240, 100, 100)

    selectedLabel.Text =
        "SELECTED: " .. animationSets[selectedSet].Name

    toggleButton.Text = animationsEnabled
        and "ANIMATIONS: ON"
        or "ANIMATIONS: OFF"
end

-- animation loading

local function loadSelectedSet()
    stopAllTracks()

    if not character or not humanoid then
        return
    end

    animator = humanoid:FindFirstChildOfClass("Animator")

    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = humanoid
    end

    local set = animationSets[selectedSet]

    -- Restore default Roblox animations when custom animations are off
    if not animationsEnabled then
        if animateScript then
            animateScript.Disabled = originalAnimateDisabled
        end

        updateGUI()
        return
    end

    -- IDLE
    loadTrack(
        "Idle",
        set.Idle,
        Enum.AnimationPriority.Idle,
        true
    )
    -- ALT IDLE
    loadTrack(
     "AltIdle",
     set.AltIdle,
     Enum.AnimationPriority.Idle,
     true
    )
    -- WALK
    loadTrack(
        "Walk",
        set.Walk,
        Enum.AnimationPriority.Movement,
        true
    )

    -- RUN
    loadTrack(
        "Run",
        set.Run,
        Enum.AnimationPriority.Movement,
        true
    )

    -- JUMP
    loadTrack(
        "Jump",
        set.Jump,
        Enum.AnimationPriority.Action,
        false
    )

    -- FALL
    loadTrack(
        "Fall",
        set.Fall,
        Enum.AnimationPriority.Movement,
        true
    )

    -- CLIMB
    loadTrack(
        "Climb",
        set.Climb,
        Enum.AnimationPriority.Movement,
        true
    )

    -- SWIM
    loadTrack(
        "Swim",
        set.Swim,
        Enum.AnimationPriority.Movement,
        true
    )

    -- SWIM IDLE
    loadTrack(
        "SwimIdle",
        set.SwimIdle,
        Enum.AnimationPriority.Idle,
        true
    )

    local hasBasicAnimations =
        tracks.Idle ~= nil or tracks.Walk ~= nil

    if hasBasicAnimations then
        if animateScript then
            animateScript.Disabled = true
        end
    else
        if animateScript then
            animateScript.Disabled = originalAnimateDisabled
        end

        warn("[Animation Control] No basic animations loaded.")
    end

    currentAnimation = nil

    if tracks.Idle then
        playAnimation("Idle")
    end

    updateGUI()
end

-- movement state controller

local function getMovementAnimation()
    if not humanoid then
        return "Idle"
    end

    local state = humanoid:GetState()

    -- Swimming
    if state == Enum.HumanoidStateType.Swimming then
        if humanoid.MoveDirection.Magnitude > 0.05 then
            return "Swim"
        else
            return "SwimIdle"
        end
    end

    -- Climbing
    if state == Enum.HumanoidStateType.Climbing then
        return "Climb"
    end

    -- Jumping
    if state == Enum.HumanoidStateType.Jumping then
        return "Jump"
    end

    -- Falling
    if state == Enum.HumanoidStateType.Freefall then
        return "Fall"
    end

    -- Seated
    if state == Enum.HumanoidStateType.Seated then
        return "Idle"
    end

    -- Ground movement
    local moving =
        humanoid.MoveDirection.Magnitude > 0.05

    if moving then
        local velocity = rootPart
            and rootPart.AssemblyLinearVelocity
            or Vector3.zero

        local horizontalSpeed = Vector3.new(
            velocity.X,
            0,
            velocity.Z
        ).Magnitude

        if selectedSet == 2
            and horizontalSpeed >= CONFIG.RunThreshold
            and tracks.Run then

            return "Run"
        end

        return "Walk"
    end

    return "Idle"
end

-- movement update

local function updateMovement()
    if not humanoid or not humanoid.Parent then
        return
    end

    if not animationsEnabled then
        return
    end

    local animation = getMovementAnimation()

    -- Fall back if an animation is unavailable
    if not tracks[animation] then
        if animation == "Run" then
            animation = "Walk"

        elseif animation == "Swim" then
            animation = "SwimIdle"

        elseif animation == "SwimIdle"
            or animation == "Climb"
            or animation == "Jump"
            or animation == "Fall" then

            animation = "Idle"
        end
    end

    if tracks[animation] then
        playAnimation(animation)
    end
end

-- speed and jump

local function applyMovementSettings()
    if speedConnection then
        speedConnection:Disconnect()
        speedConnection = nil
    end

    if jumpConnection then
        jumpConnection:Disconnect()
        jumpConnection = nil
    end

    if not humanoid then
        return
    end

    if CONFIG.SpeedEnabled then
        humanoid.WalkSpeed = CONFIG.WalkSpeed

        speedConnection =
            humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()

                if humanoid and humanoid.Parent
                    and humanoid.WalkSpeed ~= CONFIG.WalkSpeed then

                    humanoid.WalkSpeed = CONFIG.WalkSpeed
                end
            end)
    end

    if CONFIG.JumpEnabled then
        humanoid.UseJumpPower = true
        humanoid.JumpPower = CONFIG.JumpPower
        humanoid.JumpHeight = CONFIG.JumpHeight

        jumpConnection = RunService.Heartbeat:Connect(function()
            if humanoid and humanoid.Parent then
                if not humanoid.UseJumpPower then
                    humanoid.UseJumpPower = true
                end

                if humanoid.JumpPower ~= CONFIG.JumpPower then
                    humanoid.JumpPower = CONFIG.JumpPower
                end

                if humanoid.JumpHeight ~= CONFIG.JumpHeight then
                    humanoid.JumpHeight = CONFIG.JumpHeight
                end
            end
        end)
    end
end

-- gui

local function initializeGUI()
    screenGui = Instance.new("ScreenGui")
    screenGui.Name = "AnimationControlExecutor"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local success = pcall(function()
        screenGui.Parent = CoreGui
    end)

    if not success or not screenGui.Parent then
        screenGui.Parent = player:WaitForChild("PlayerGui")
    end

    mainFrame = Instance.new("Frame")
    mainFrame.Size = UDim2.fromOffset(270, 260)
    mainFrame.Position = UDim2.new(1, -290, 0.5, -130)
    mainFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    mainFrame.Active = true
    mainFrame.Parent = screenGui

    corner(mainFrame, 10)
    stroke(mainFrame)

    -- HEADER
    local header = Instance.new("TextLabel")
    header.Size = UDim2.new(1, 0, 0, 40)
    header.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
    header.Text = "ANIMATION CONTROL"
    header.TextColor3 = Color3.fromRGB(255, 230, 180)
    header.Font = Enum.Font.GothamBold
    header.TextSize = 16
    header.Parent = mainFrame

    corner(header, 8)

    -- DRAGGING
    local dragging = false
    local dragStart
    local startPosition

    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true
            dragStart = input.Position
            startPosition = mainFrame.Position
        end
    end)

    connect(UIS.InputChanged, function(input)
        if dragging and (
            input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        ) then

            local delta = input.Position - dragStart

            mainFrame.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end)

    connect(UIS.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            dragging = false
        end
    end)

    -- STATUS
    statusLabel = Instance.new("TextLabel")
    statusLabel.Size = UDim2.new(1, -20, 0, 25)
    statusLabel.Position = UDim2.fromOffset(10, 48)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Font = Enum.Font.GothamBold
    statusLabel.TextSize = 13
    statusLabel.Parent = mainFrame

    -- SELECTED SET
    selectedLabel = Instance.new("TextLabel")
    selectedLabel.Size = UDim2.new(1, -20, 0, 30)
    selectedLabel.Position = UDim2.fromOffset(10, 75)
    selectedLabel.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    selectedLabel.TextColor3 = Color3.fromRGB(255, 230, 180)
    selectedLabel.Font = Enum.Font.GothamBold
    selectedLabel.TextSize = 13
    selectedLabel.Parent = mainFrame

    corner(selectedLabel, 5)

    -- TOGGLE
    toggleButton = createButton(
        mainFrame,
        "ANIMATIONS: ON",
        115
    )

    toggleButton.Activated:Connect(function()
        animationsEnabled = not animationsEnabled

        loadSelectedSet()
        updateGUI()
    end)

    -- REFRESH
    local refreshButton = createButton(
        mainFrame,
        "REFRESH ANIMATION",
        155
    )

    refreshButton.Activated:Connect(function()
        loadSelectedSet()
        applyMovementSettings()

        print("[Animation Control] Refreshed.")
    end)

    -- SELECTOR
    local selector = createButton(
        mainFrame,
        "CHANGE ANIMATION SET",
        195
    )

    selector.Activated:Connect(function()
        selectedSet += 1

        if selectedSet > #animationSets then
            selectedSet = 1
        end

        loadSelectedSet()
    end)

    updateGUI()
end

-- character setup

local function setupCharacter(newCharacter)
    if movementConnection then
        movementConnection:Disconnect()
        movementConnection = nil
    end

    stopAllTracks()

    character = newCharacter

    humanoid = character:WaitForChild("Humanoid")
    rootPart = character:WaitForChild("HumanoidRootPart")

    animateScript = character:FindFirstChild("Animate")

    if animateScript then
        originalAnimateDisabled = animateScript.Disabled
    end

    applyMovementSettings()
    loadSelectedSet()

    movementConnection = RunService.Heartbeat:Connect(
        updateMovement
    )

    print("[Animation Control] Character initialized.")
end

-- cleanup

local function cleanup()
    if movementConnection then
        movementConnection:Disconnect()
        movementConnection = nil
    end

    if speedConnection then
        speedConnection:Disconnect()
        speedConnection = nil
    end

    if jumpConnection then
        jumpConnection:Disconnect()
        jumpConnection = nil
    end

    stopAllTracks()

    for _, connection in ipairs(connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end

    if animateScript and animateScript.Parent then
        animateScript.Disabled = originalAnimateDisabled
    end

    if screenGui then
        screenGui:Destroy()
        screenGui = nil
    end

    print("[Animation Control] Cleaned up.")
end

env.AnimationControlCleanup = cleanup

-- startup

initializeGUI()

if player.Character then
    setupCharacter(player.Character)
end

connect(player.CharacterAdded, setupCharacter)

print("[Animation Control] Reanim loader started.")
print("[Animation Control] Set A: weird creature")
print("[Animation Control] Set B: retroslop")
