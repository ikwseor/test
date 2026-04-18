local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local OldNamecall
OldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    if method == "FireServer" and self == ReplicatedStorage.Remotes.GameServices.ToServer.AutoclickerDetected then
        return
    end
    return OldNamecall(self, ...)
end))

local ok1, AbilityClient = pcall(require, LocalPlayer.PlayerScripts.ClientServices.AbilityClient)
local ok2, ClientDebounce = pcall(require, LocalPlayer.PlayerScripts.ModuleScripts.ClientDebounce)

if not ok1 or not ok2 then return end

local AbilityActivated = ReplicatedStorage.Remotes.AbilityService.ToServer.AbilityActivated____
local FireServer = AbilityActivated.FireServer
local kill = ClientDebounce.kill
local getEquippedAbility = AbilityClient.getEquippedAbility

local spamando = false
local cachedTarget = nil
local cachedAbility = nil
local connections = {}

StarterGui:SetCore("SendNotification", {
    Title = "Mas que pronta",
    Text = "AutoclickDetection desativado!",
    Duration = 3
})

local function getTarget()
    local myChar = LocalPlayer.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myHrp then return nil end

    local myPos = myHrp.Position
    local target = nil
    local dist = math.huge

    for _, player in next, Players:GetPlayers() do
        if player ~= LocalPlayer then
            local char = player.Character
            if char then
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local d = (hrp.Position - myPos).Magnitude
                    if d < dist then
                        dist = d
                        target = char
                    end
                end
            end
        end
    end
    return target
end

local function clearConnections()
    for _, c in next, connections do
        c:Disconnect()
    end
    connections = {}
    cachedTarget = nil
    cachedAbility = nil
end

local function addConn(event, fn, count)
    for i = 1, count do
        connections[#connections+1] = event:Connect(fn)
    end
end

local function startSpam()
    connections[#connections+1] = RunService.RenderStepped:Connect(function()
        cachedTarget = getTarget()
        local s, result = pcall(getEquippedAbility)
        cachedAbility = s and result or nil
    end)

    local abilityFn = function()
        local ability = cachedAbility
        local target = cachedTarget
        if ability and target then
            pcall(kill, ability, true)
            pcall(FireServer, AbilityActivated, target)
        end
    end

    local clickFn = function()
        pcall(function()
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
        end)
    end

    addConn(RunService.RenderStepped, abilityFn, 50)
    addConn(RunService.Heartbeat, abilityFn, 50)
    addConn(RunService.Stepped, abilityFn, 50)

    addConn(RunService.RenderStepped, clickFn, 50)
    addConn(RunService.Heartbeat, clickFn, 50)
    addConn(RunService.Stepped, clickFn, 50)

    task.spawn(function()
        while spamando do
            local ability = cachedAbility
            local target = cachedTarget
            if ability and target then
                pcall(kill, ability, true)
                pcall(FireServer, AbilityActivated, target)
            end
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
                VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
            end)
        end
    end)
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.R then
        spamando = not spamando
        if spamando then
            startSpam()
            StarterGui:SetCore("SendNotification", {
                Title = "Spam",
                Text = "Ativado!",
                Duration = 2
            })
        else
            clearConnections()
            StarterGui:SetCore("SendNotification", {
                Title = "Spam",
                Text = "Desativado!",
                Duration = 2
            })
        end
    end
end)
