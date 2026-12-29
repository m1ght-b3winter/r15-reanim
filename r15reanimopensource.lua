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
     },
    -- Set D: still life
    SetD = {
     Name = "still life",
     Idle = "rbxassetid://124358446652531",
     Walk = "rbxassetid://118059047897176",
     Run = "rbxassetid://134822327146161",
     Jump = "rbxassetid://125949353305543",
     Fall = "rbxassetid://140469172070729",
     Climb = "rbxassetid://122707078079091",
     Swim = "rbxassetid://130974891209778",
     SwimIdle = "rbxassetid://98289643403537"
     },

  -- Set E: hand
  SetE = {
   Name = "hand",
   Idle = "rbxassetid://108560111536275",
   Walk = "rbxassetid://105089779938763",
   Run = "rbxassetid://118717035822145",
   Jump = "rbxassetid://134129814103626",
   Fall = "rbxassetid://71316872059135",
   Climb = "rbxassetid://128933168911244",
   Swim = "rbxassetid://119043313319726",
   SwimIdle = "rbxassetid://81568866992170"
  },
    -- Set F: vr
    SetF = {
    Name = "vr",
    Idle = "rbxassetid://125531400805039",
    Walk = "rbxassetid://109745714153446",
    Run = "rbxassetid://119089725948909",
    Jump = "rbxassetid://73287567162277",
    Fall = "rbxassetid://102411513786569",
    Climb = "rbxassetid://89022908519086",
    Swim = "rbxassetid://119278738001941",
    SwimIdle = "rbxassetid://73260901130101"
  },

    -- Set G: snake
    SetG = {
    Name = "snake",
    Idle = "rbxassetid://115009480509710",
    Walk = "rbxassetid://95581507965958",
    Run = "rbxassetid://118536471438952",
    Jump = "rbxassetid://116006125721886",
    Fall = "rbxassetid://84931214617812",
    Climb = "rbxassetid://135342578729445",
    Swim = "rbxassetid://117091306545263",
    SwimIdle = "rbxassetid://78617336302852"
    },
    -- Set H: car
    SetH = {
    Name = "car",
    Idle = "rbxassetid://80915217384825",
    Walk = "rbxassetid://122623182520194",
    Run = "rbxassetid://81210193442816",
    Jump = "rbxassetid://120958118459065",
    Fall = "rbxassetid://04302533902177",
    Climb = "rbxassetid://95125178021486",
    Swim = "rbxassetid://106850128640765",
    SwimIdle = "rbxassetid://119643470710590"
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
    CONFIG.SetC,
    CONFIG.SetD,
    CONFIG.SetE,
    CONFIG.SetF,
    CONFIG.SetG,
    CONFIG.SetH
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
mainFrame.Size = UDim2.fromOffset(290, 500)
mainFrame.Position = UDim2.new(1, -310, 0.5, -250)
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
statusLabel.Position = UDim2.fromOffset(10, 45)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.GothamBold
statusLabel.TextSize = 13
statusLabel.Parent = mainFrame

-- SELECTED SET
selectedLabel = Instance.new("TextLabel")
selectedLabel.Size = UDim2.new(1, -20, 0, 30)
selectedLabel.Position = UDim2.fromOffset(10, 72)
selectedLabel.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
selectedLabel.TextColor3 = Color3.fromRGB(255, 230, 180)
selectedLabel.Font = Enum.Font.GothamBold
selectedLabel.TextSize = 13
selectedLabel.Parent = mainFrame

corner(selectedLabel, 5)

-- ANIMATION TOGGLE
toggleButton = createButton(
    mainFrame,
    "ANIMATIONS: ON",
    110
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
    150
)

refreshButton.Activated:Connect(function()
    loadSelectedSet()
    applyMovementSettings()
end)

-- ANIMATION SET BUTTONS
local setScroll = Instance.new("ScrollingFrame")
setScroll.Size = UDim2.new(1, -20, 0, 175)
setScroll.Position = UDim2.fromOffset(10, 192)
setScroll.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
setScroll.BorderSizePixel = 0
setScroll.ScrollBarThickness = 4
setScroll.CanvasSize = UDim2.new(0, 0, 0, #animationSets * 40)
setScroll.Parent = mainFrame

corner(setScroll, 6)

for i, set in ipairs(animationSets) do
    local selectButton = createButton(
        setScroll,
        "SELECT " .. set.Name,
        (i - 1) * 40 + 3
    )

    selectButton.Size = UDim2.new(1, -10, 0, 34)
    selectButton.Position = UDim2.fromOffset(5, (i - 1) * 40 + 3)

    selectButton.Activated:Connect(function()
        selectedSet = i
        loadSelectedSet()
        updateGUI()
    end)
end

-- MOVEMENT CONFIGURATION
local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.fromOffset(100, 25)
speedLabel.Position = UDim2.fromOffset(10, 375)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = "WALK SPEED"
speedLabel.TextColor3 = Color3.fromRGB(255, 230, 180)
speedLabel.Font = Enum.Font.GothamBold
speedLabel.TextSize = 12
speedLabel.Parent = mainFrame

local speedInput = Instance.new("TextBox")
speedInput.Size = UDim2.fromOffset(160, 28)
speedInput.Position = UDim2.fromOffset(115, 373)
speedInput.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
speedInput.TextColor3 = Color3.fromRGB(255, 255, 255)
speedInput.PlaceholderText = "WalkSpeed"
speedInput.Text = tostring(CONFIG.WalkSpeed)
speedInput.Font = Enum.Font.Gotham
speedInput.TextSize = 13
speedInput.ClearTextOnFocus = false
speedInput.Parent = mainFrame
corner(speedInput, 5)

local jumpLabel = Instance.new("TextLabel")
jumpLabel.Size = UDim2.fromOffset(100, 25)
jumpLabel.Position = UDim2.fromOffset(10, 410)
jumpLabel.BackgroundTransparency = 1
jumpLabel.Text = "JUMP POWER"
jumpLabel.TextColor3 = Color3.fromRGB(255, 230, 180)
jumpLabel.Font = Enum.Font.GothamBold
jumpLabel.TextSize = 12
jumpLabel.Parent = mainFrame

local jumpInput = Instance.new("TextBox")
jumpInput.Size = UDim2.fromOffset(160, 28)
jumpInput.Position = UDim2.fromOffset(115, 408)
jumpInput.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
jumpInput.TextColor3 = Color3.fromRGB(255, 255, 255)
jumpInput.PlaceholderText = "JumpPower"
jumpInput.Text = tostring(CONFIG.JumpPower)
jumpInput.Font = Enum.Font.Gotham
jumpInput.TextSize = 13
jumpInput.ClearTextOnFocus = false
jumpInput.Parent = mainFrame
corner(jumpInput, 5)

-- APPLY SETTINGS
local applyButton = createButton(
    mainFrame,
    "APPLY MOVEMENT SETTINGS",
    445
)

applyButton.Activated:Connect(function()
    local newSpeed = tonumber(speedInput.Text)
    local newJump = tonumber(jumpInput.Text)

    if not newSpeed or not newJump
        or newSpeed < 0 or newJump < 0 then

        warn("[Animation Control] Enter valid positive numbers.")
        return
    end

    CONFIG.WalkSpeed = newSpeed
    CONFIG.JumpPower = newJump

    applyMovementSettings()

    print("[Animation Control] Movement settings applied.")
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
print("[Animation Control] Set C: spider creature")
print("[Animation Control] Set D: still life")
print("[Animation Control] Set E: hand")
print("[Animation Control] Set F: vr")
print("[Animation Control] Set G: snake")
print("[Animation Control] Set H: car")
print("[Animation Control] Set G: snake")
