local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Caio23sv/Fc/refs/heads/main/F"))()
local Janela = Library:CreateWindow("Cai Hub V2")

-- --- SERVIÇOS DO ROBLOX ---
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

-- --- VARIÁVEIS DE ESTADO ---
local velocidadeAtivo, noclipAtivo = false, false
local flyState, espAtivo, espVidaAtivo = false, false, false
local flingAtivo, antiFlingAtivo = false, false
local xrayAtivo = false
local velocidadeGlobal = 16
local autoInteragirAtivo = false
local flyCarAtivo = false

-- Variáveis do Infinite Jump Avançado
local infiniteJumpEnabled = false
local caiJumpModule = nil

-- Constantes para limites do pulo
local MAX_JUMP_POWER = 100  -- Valor máximo para altura do pulo
local JUMP_SCALE_FACTOR = 0.7  -- Fator de escala para converter velocidade em força de pulo

-- Tabelas de Suporte
local originalTransparencies = {}
local conexaoXrayDescendant
local FlyTrack, FlyLV, FlyAV, FlyAtt
local conexaoFling, conexaoAntiFling
local conexaoAutoInteragir

-- VARIÁVEIS AUTO INTERAGIR
local promptsInteragidos = {}
local COOLDOWN_INTERACAO = 0.3
local DISTANCIA_MAXIMA = 100
local FORCAR_DISTANCIA = true

-- --- SISTEMA INFINITE JUMP AVANÇADO ---
local function InitializeAdvancedJump()
    -- ================= CONFIG =================
    local defaultJumpPower = 50
    local customJumpPower = math.min(velocidadeGlobal, MAX_JUMP_POWER)
    local jumpCooldown = false
    local protectionLevel = 0
    local connections = {}
    
    -- Função para calcular força do pulo baseada no slider
    local function CalculateJumpPower(sliderValue)
        -- Limita o valor máximo e aplica fator de escala
        local power = math.min(sliderValue, MAX_JUMP_POWER)
        return power
    end
    
    -- ================= BYPASS METHODS =================
    -- Método 1: JumpPower direto (sem proteção)
    local function Method1()
        local char = LocalPlayer.Character
        if not char then return end
        
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        
        if hum:FindFirstChild("JumpPower") then
            hum.JumpPower = customJumpPower
        elseif hum:FindFirstChild("JumpHeight") then
            hum.JumpHeight = customJumpPower
        end
    end

    -- Método 2: Impulso vertical via Velocity (proteção média)
    local function Method2()
        local char = LocalPlayer.Character
        if not char or jumpCooldown then return end
        
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        
        jumpCooldown = true
        local jumpForce = customJumpPower * JUMP_SCALE_FACTOR
        hrp.Velocity = Vector3.new(
            hrp.Velocity.X,
            jumpForce,
            hrp.Velocity.Z
        )
        
        task.wait(0.1)
        jumpCooldown = false
    end

    -- Método 3: Impulso via AssemblyLinearVelocity (proteção forte)
    local function Method3()
        local char = LocalPlayer.Character
        if not char or jumpCooldown then return end
        
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        
        jumpCooldown = true
        local jumpForce = customJumpPower * JUMP_SCALE_FACTOR
        hrp.AssemblyLinearVelocity = Vector3.new(
            hrp.AssemblyLinearVelocity.X,
            jumpForce,
            hrp.AssemblyLinearVelocity.Z
        )
        
        task.wait(0.1)
        jumpCooldown = false
    end

    -- Método 4: CFrame teleport para cima (proteção muito forte)
    local function Method4()
        local char = LocalPlayer.Character
        if not char or jumpCooldown then return end
        
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        
        jumpCooldown = true
        local jumpHeight = (customJumpPower * JUMP_SCALE_FACTOR) / 50  -- Reduzido para não ir muito alto
        hrp.CFrame = hrp.CFrame + Vector3.new(0, jumpHeight, 0)
        
        -- Adiciona velocidade para simular pulo natural
        hrp.Velocity = Vector3.new(
            hrp.Velocity.X,
            customJumpPower * JUMP_SCALE_FACTOR,
            hrp.Velocity.Z
        )
        
        task.wait(0.15)
        jumpCooldown = false
    end

    -- ================= DETECÇÃO DE PROTEÇÃO =================
    local function DetectProtection()
        local char = LocalPlayer.Character
        if not char then return end
        
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        
        if hum:FindFirstChild("JumpPower") then
            local originalJump = hum.JumpPower
            local testJump = 100
            
            hum.JumpPower = testJump
            task.wait(0.1)
            
            if hum.JumpPower == testJump then
                protectionLevel = 0
                print("[CAI JUMP] 🟢 Sem proteção - Método Direto")
            elseif hum.JumpPower ~= testJump and hum.JumpPower ~= originalJump then
                protectionLevel = 1
                print("[CAI JUMP] 🟡 Proteção média - Método Velocity")
            else
                protectionLevel = 2
                print("[CAI JUMP] 🔴 Proteção forte - Método Híbrido")
            end
            
            hum.JumpPower = originalJump
        else
            protectionLevel = 2
            print("[CAI JUMP] 🔴 Usando método avançado (JumpHeight)")
        end
    end

    -- ================= INFINITE JUMP =================
    local function OnJumpRequest()
        if not infiniteJumpEnabled then return end
        
        -- Atualiza valor customizado (limitado)
        customJumpPower = CalculateJumpPower(velocidadeGlobal)
        
        -- Aplica método baseado na proteção
        pcall(function()
            if protectionLevel == 0 then
                Method1()
            elseif protectionLevel == 1 then
                Method2()
            elseif protectionLevel == 2 then
                Method3()
            else
                Method4()
            end
        end)
    end

    -- ================= LOOP PRINCIPAL =================
    local function StartInfiniteJump()
        DetectProtection()
        
        -- Loop para manter JumpPower constantemente
        connections.jumpLoop = RunService.Heartbeat:Connect(function()
            if not infiniteJumpEnabled then return end
            
            -- Atualiza valor do pulo
            customJumpPower = CalculateJumpPower(velocidadeGlobal)
            
            -- Mantém JumpPower se método direto estiver ativo
            if protectionLevel == 0 then
                Method1()
            end
        end)
        
        -- Detecta espaço pressionado para pular infinitamente
        connections.jumpInput = UIS.JumpRequest:Connect(OnJumpRequest)
        
        -- Monitora mudanças de personagem
        connections.charAdded = LocalPlayer.CharacterAdded:Connect(function(newChar)
            task.wait(0.5)
            DetectProtection()
        end)
        
        print("[CAI JUMP] ✅ Infinite Jump ativado! Poder:", customJumpPower)
    end

    -- ================= DISABLE FUNCTION =================
    local function DisableInfiniteJump()
        infiniteJumpEnabled = false
        
        for _, conn in pairs(connections) do
            if conn then
                conn:Disconnect()
            end
        end
        
        connections = {}
        
        local char = LocalPlayer.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then
                if hum:FindFirstChild("JumpPower") then
                    hum.JumpPower = defaultJumpPower
                elseif hum:FindFirstChild("JumpHeight") then
                    hum.JumpHeight = 7.2
                end
            end
        end
        
        print("[CAI JUMP] ❌ Infinite Jump desativado")
    end

    -- Inicializa
    StartInfiniteJump()
    
    -- Retorna controle
    return {
        Disable = DisableInfiniteJump,
        UpdatePower = function(power)
            customJumpPower = CalculateJumpPower(power)
        end,
        GetCurrentPower = function()
            return customJumpPower
        end
    }
end

-- --- FUNÇÃO FLY CAR ---
local function GetVehicle()
    local char = LocalPlayer.Character
    if not char then return nil end
    
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    
    local seat = hum.SeatPart
    if seat and seat:IsA("VehicleSeat") then
        return seat.Parent
    end
    
    return nil
end

-- --- FUNÇÕES AUXILIARES ---
local function LimparTudo()
    for _, p in pairs(Players:GetPlayers()) do
        if p.Character then
            local h = p.Character:FindFirstChild("ESPHighlight")
            if h then h:Destroy() end
            if p.Character:FindFirstChild("Head") and p.Character.Head:FindFirstChild("VidaBBG") then
                p.Character.Head.VidaBBG:Destroy()
            end
        end
    end
end

local function applyXRay(part)
    if not part:IsA("BasePart") or part:IsA("Terrain") then return end
    if part.Name == "Baseplate" or part.Name == "Base" then return end
    
    -- Ignora personagens
    for _, player in pairs(Players:GetPlayers()) do
        if player.Character and part:IsDescendantOf(player.Character) then return end
    end

    if not originalTransparencies[part] then
        originalTransparencies[part] = part.Transparency
    end
    part.Transparency = 0.7
end

-- --- CATEGORIA: MOVIMENTAÇÃO ---
Janela:CreateLabel("--- MOVIMENTAÇÃO ---")

-- Slider de velocidade (até 1000)
Janela:CreateSlider("Velocidade Geral", 16, 1000, 16, function(v)
    velocidadeGlobal = v
    
    -- Atualiza imediatamente se estiver ativo
    if velocidadeAtivo and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        LocalPlayer.Character.Humanoid.WalkSpeed = v
    end
    
    -- Atualiza força do pulo no módulo avançado (limitado)
    if infiniteJumpEnabled and caiJumpModule then
        caiJumpModule.UpdatePower(v)
        print("[CAI HUB] 🦘 Força do Pulo: " .. caiJumpModule.GetCurrentPower())
    end
end)

Janela:CreateToggle("Ativar Velocidade", false, function(state)
    velocidadeAtivo = state
    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        LocalPlayer.Character.Humanoid.WalkSpeed = state and velocidadeGlobal or 16
    end
end)

Janela:CreateToggle("Pulo Infinito (Avancado)", false, function(state)
    infiniteJumpEnabled = state
    
    if state then
        -- Ativa o sistema avançado
        if caiJumpModule then
            caiJumpModule.Disable()
        end
        caiJumpModule = InitializeAdvancedJump()
        print("[CAI HUB] ✅ Pulo Infinito Avançado Ativado")
        print("[CAI HUB] 📊 Força do Pulo: " .. math.min(velocidadeGlobal, MAX_JUMP_POWER))
    else
        -- Desativa o sistema avançado
        if caiJumpModule then
            caiJumpModule.Disable()
            caiJumpModule = nil
        end
        print("[CAI HUB] ❌ Pulo Infinito Desativado")
    end
end)

Janela:CreateToggle("Voar (Fly)", false, function(state)
    flyState = state
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("Humanoid") then
        local hum = char.Humanoid
        if state then
            if FlyTrack then FlyTrack:Stop() end
            local anim = Instance.new("Animation")
            anim.AnimationId = "rbxassetid://" .. (hum.RigType == Enum.HumanoidRigType.R6 and 130025294780390 or 121812367375506)
            FlyTrack = hum:LoadAnimation(anim)
            FlyTrack.Priority = Enum.AnimationPriority.Action4
            FlyTrack:Play()
        else
            if FlyTrack then FlyTrack:Stop() end
            hum.PlatformStand = false
        end
    end
end)

Janela:CreateToggle("Voar com Carro (Fly Car)", false, function(state)
    flyCarAtivo = state
    if not state then
        local char = LocalPlayer.Character
        if char then
            local root = char:FindFirstChild("HumanoidRootPart")
            if root then
                if root:FindFirstChild("StableBV") then root.StableBV:Destroy() end
                if root:FindFirstChild("StableBG") then root.StableBG:Destroy() end
            end
            
            local vehicle = GetVehicle()
            if vehicle then
                for _, part in pairs(vehicle:GetDescendants()) do
                    if part:IsA("BasePart") then
                        if part:FindFirstChild("StableBV") then part.StableBV:Destroy() end
                        if part:FindFirstChild("StableBG") then part.StableBG:Destroy() end
                    end
                end
            end
        end
    end
end)

Janela:CreateToggle("Atravessar Paredes (Noclip)", false, function(state)
    noclipAtivo = state
    if not state and LocalPlayer.Character then
        for _, part in pairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = true end
        end
    end
end)

-- --- CATEGORIA: VISUAL ---
Janela:CreateLabel("--- VISUAL ---")

Janela:CreateToggle("ESP Personagens", false, function(state)
    espAtivo = state
    if not state then LimparTudo() end
end)

Janela:CreateToggle("ESP Vida (%)", false, function(state)
    espVidaAtivo = state
    if not state then LimparTudo() end
end)

Janela:CreateToggle("Raio X (Transparência)", false, function(state)
    xrayAtivo = state
    
    if state then
        -- Ativar Raio-X
        for _, obj in pairs(Workspace:GetDescendants()) do
            applyXRay(obj)
        end
        
        conexaoXrayDescendant = Workspace.DescendantAdded:Connect(function(desc)
            task.wait(0.1)
            if xrayAtivo then applyXRay(desc) end
        end)
    else
        -- Desativar e Restaurar
        if conexaoXrayDescendant then conexaoXrayDescendant:Disconnect() end
        for part, originalValue in pairs(originalTransparencies) do
            pcall(function()
                if part and part.Parent then
                    part.Transparency = originalValue
                end
            end)
        end
        originalTransparencies = {}
    end
end)

-- --- CATEGORIA: OUTROS ---
Janela:CreateLabel("--- OUTROS ---")

Janela:CreateToggle("Fling (Encostar)", false, function(state)
    flingAtivo = state
    local movel = 0.1
    if state then
        conexaoFling = RunService.Heartbeat:Connect(function()
            if not flingAtivo then return end
            pcall(function()
                local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if not hrp then return end
                local near = false
                for _, p in pairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                        if (hrp.Position - p.Character.HumanoidRootPart.Position).Magnitude <= 10 then
                            near = true; break
                        end
                    end
                end
                if near then
                    local v = hrp.Velocity
                    hrp.Velocity = Vector3.new(v.X * 20000, 5, v.Z * 20000)
                    RunService.RenderStepped:Wait()
                    hrp.Velocity = v
                    RunService.Stepped:Wait()
                    hrp.Velocity = v + Vector3.new(0, movel, 0)
                    movel = -movel
                end
            end)
        end)
    elseif conexaoFling then
        conexaoFling:Disconnect()
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
            LocalPlayer.Character.HumanoidRootPart.Velocity = Vector3.zero
        end
    end
end)

Janela:CreateToggle("Anti Fling (Proteção)", false, function(state)
    antiFlingAtivo = state
    if state then
        conexaoAntiFling = RunService.Stepped:Connect(function()
            if not antiFlingAtivo or not LocalPlayer.Character then return end
            for _, p in pairs(LocalPlayer.Character:GetChildren()) do
                if p:IsA("BasePart") and (p.Velocity.Magnitude > 70 or p.RotVelocity.Magnitude > 70) then
                    p.Velocity, p.RotVelocity = Vector3.zero, Vector3.zero
                end
            end
        end)
    elseif conexaoAntiFling then conexaoAntiFling:Disconnect() end
end)

-- AUTO INTERAGIR OTIMIZADO
Janela:CreateToggle("Auto Interagir (100 Studs)", false, function(state)
    autoInteragirAtivo = state
    
    if state then
        if conexaoAutoInteragir then conexaoAutoInteragir:Disconnect() end
        promptsInteragidos = {}
        
        local function encontrarProximityPrompts()
            local char = LocalPlayer.Character
            if not char then return {} end
            
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if not hrp then return {} end
            
            local promptsProximos = {}
            
            for _, obj in pairs(Workspace:GetDescendants()) do
                if obj:IsA("ProximityPrompt") and obj.Enabled then
                    local parent = obj.Parent
                    if parent and parent:IsA("BasePart") then
                        local distancia = (hrp.Position - parent.Position).Magnitude
                        
                        if distancia <= DISTANCIA_MAXIMA then
                            table.insert(promptsProximos, {
                                prompt = obj,
                                distancia = distancia
                            })
                        end
                    end
                end
            end
            
            table.sort(promptsProximos, function(a, b)
                return a.distancia < b.distancia
            end)
            
            return promptsProximos
        end
        
        local function limparHistorico()
            for prompt, _ in pairs(promptsInteragidos) do
                if not prompt or not prompt.Parent then
                    promptsInteragidos[prompt] = nil
                end
            end
        end
        
        conexaoAutoInteragir = RunService.Heartbeat:Connect(function()
            if not autoInteragirAtivo then return end
            
            local tempoAtual = tick()
            local promptsProximos = encontrarProximityPrompts()
            
            if math.random(1, 100) == 1 then
                limparHistorico()
            end
            
            for _, info in ipairs(promptsProximos) do
                local prompt = info.prompt
                local ultimaVez = promptsInteragidos[prompt] or 0
                
                if tempoAtual - ultimaVez >= COOLDOWN_INTERACAO then
                    pcall(function()
                        if FORCAR_DISTANCIA then
                            local distOriginal = prompt.MaxActivationDistance
                            prompt.MaxActivationDistance = DISTANCIA_MAXIMA
                            task.wait(0.01)
                            fireproximityprompt(prompt)
                            task.wait(0.01)
                            prompt.MaxActivationDistance = distOriginal
                        else
                            fireproximityprompt(prompt)
                        end
                        
                        promptsInteragidos[prompt] = tempoAtual
                        print("[AUTO INTERAGIR] ✓", prompt.Parent.Name, "| Dist:", math.floor(info.distancia))
                    end)
                    
                    task.wait(0.05)
                end
            end
        end)
        
        print("[AUTO INTERAGIR] ✓ ATIVADO (100 studs)")
    else
        if conexaoAutoInteragir then
            conexaoAutoInteragir:Disconnect()
            conexaoAutoInteragir = nil
        end
        promptsInteragidos = {}
        print("[AUTO INTERAGIR] ✓ DESATIVADO")
    end
end)

Janela:CreateButton("Limpar Lag (FPS)", function()
    for _, v in pairs(game:GetDescendants()) do
        if v:IsA("BasePart") then v.Material = Enum.Material.SmoothPlastic end
        if v:IsA("Decal") then v:Destroy() end
    end
end)

-- --- LOOPS TÉCNICOS ---

-- Loop FLY CAR
RunService.RenderStepped:Connect(function()
    if flyCarAtivo then
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local vehicle = GetVehicle()

        if vehicle and hum and hum.SeatPart then
            local seat = hum.SeatPart
            local target = vehicle.PrimaryPart or seat
            
            if not target or not target:IsA("BasePart") then
                target = seat
            end
            
            local cam = workspace.CurrentCamera

            local bv = target:FindFirstChild("StableBV") or Instance.new("BodyVelocity")
            if not bv.Parent then
                bv.Name = "StableBV"
                bv.Parent = target
            end
            bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)

            local bg = target:FindFirstChild("StableBG") or Instance.new("BodyGyro")
            if not bg.Parent then
                bg.Name = "StableBG"
                bg.Parent = target
            end
            bg.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
            bg.P = 9e4
            bg.D = 500

            local look = cam.CFrame.LookVector
            bg.CFrame = CFrame.new(target.Position, target.Position + Vector3.new(look.X, 0, look.Z))

            if hum.MoveDirection.Magnitude > 0 then
                bv.Velocity = cam.CFrame.LookVector * velocidadeGlobal
            else
                bv.Velocity = Vector3.new(0, 0, 0)
            end

            for _, part in pairs(vehicle:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                    part.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.3, 0.5)
                end
            end
            
            hum.Sit = true
            
        elseif not vehicle and flyCarAtivo then
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if root and hum then
                local cam = workspace.CurrentCamera
                
                local bv = root:FindFirstChild("StableBV") or Instance.new("BodyVelocity")
                if not bv.Parent then
                    bv.Name = "StableBV"
                    bv.Parent = root
                end
                bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                
                local bg = root:FindFirstChild("StableBG") or Instance.new("BodyGyro")
                if not bg.Parent then
                    bg.Name = "StableBG"
                    bg.Parent = root
                end
                bg.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
                bg.P = 9e4
                
                local look = cam.CFrame.LookVector
                bg.CFrame = CFrame.new(root.Position, root.Position + Vector3.new(look.X, 0, look.Z))
                
                if hum.MoveDirection.Magnitude > 0 then
                    bv.Velocity = cam.CFrame.LookVector * velocidadeGlobal
                else
                    bv.Velocity = Vector3.new(0, 0, 0)
                end
                
                root.CanCollide = true
            end
        end
    end
end)

-- Loop de Física (Fly / Noclip)
RunService.Stepped:Connect(function()
    local char = LocalPlayer.Character
    if not char then return end
    
    -- Bypass de velocidade em tempo real
    local hum = char:FindFirstChild("Humanoid")
    if velocidadeAtivo and hum then
        if hum.WalkSpeed ~= velocidadeGlobal then
            hum.WalkSpeed = velocidadeGlobal
        end
    end
    
    if noclipAtivo then
        for _, p in pairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end

    local hrp = char:FindFirstChild("HumanoidRootPart")
    if flyState and hrp and hum then
        hum.PlatformStand = true
        if not hrp:FindFirstChild("FlyLV") then
            FlyAtt = Instance.new("Attachment", hrp); FlyAtt.Name = "FlyAtt"
            FlyLV = Instance.new("LinearVelocity", hrp); FlyLV.Name = "FlyLV"; FlyLV.Attachment0 = FlyAtt; FlyLV.MaxForce = math.huge
            FlyAV = Instance.new("AngularVelocity", hrp); FlyAV.Name = "FlyAV"; FlyAV.Attachment0 = FlyAtt; FlyAV.MaxTorque = math.huge
        end
        local move = hum.MoveDirection
        local cam = workspace.CurrentCamera
        if move.Magnitude > 0 then
            local moveVec = move
            if math.abs(cam.CFrame.LookVector.Y) > 0.1 then
                moveVec = (move + Vector3.new(0, cam.CFrame.LookVector.Y * 1.5, 0)).Unit
            end
            FlyLV.VectorVelocity = moveVec * velocidadeGlobal
        else
            FlyLV.VectorVelocity = Vector3.zero
        end
        FlyAV.AngularVelocity = Vector3.zero
        hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + cam.CFrame.LookVector)
    else
        if hrp and hrp:FindFirstChild("FlyLV") then
            hrp.FlyLV:Destroy(); hrp.FlyAV:Destroy(); hrp.FlyAtt:Destroy()
        end
    end
end)

-- Loop de Visuais (ESP)
RunService.Heartbeat:Connect(function()
    if espAtivo or espVidaAtivo then
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                if espAtivo and not p.Character:FindFirstChild("ESPHighlight") then
                    local h = Instance.new("Highlight", p.Character)
                    h.Name = "ESPHighlight"; h.FillColor = Color3.fromRGB(140, 60, 255)
                end
                if espVidaAtivo and p.Character:FindFirstChild("Head") then
                    local head = p.Character.Head
                    local bbg = head:FindFirstChild("VidaBBG") or Instance.new("BillboardGui", head)
                    if bbg.Name ~= "VidaBBG" then
                        bbg.Name = "VidaBBG"; bbg.AlwaysOnTop = true; bbg.Size = UDim2.new(0, 50, 0, 20); bbg.StudsOffset = Vector3.new(0, 3, 0)
                        local t = Instance.new("TextLabel", bbg); t.Name = "Label"; t.BackgroundTransparency = 1; t.Size = UDim2.new(1,0,1,0); t.Font = Enum.Font.GothamBold; t.TextSize = 10
                    end
                    local hum = p.Character:FindFirstChild("Humanoid")
                    if hum then
                        bbg.Label.Text = math.floor(hum.Health) .. "%"
                        bbg.Label.TextColor3 = hum.Health > 50 and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
                    end
                end
            end
        end
    end
end)

-- Bypass Reaplicado COMPLETO
LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    
    local hum = char:WaitForChild("Humanoid")
    
    -- Reaplica velocidade se estiver ativa
    if velocidadeAtivo then
        hum.WalkSpeed = velocidadeGlobal
    end
    
    -- Bypass TRIPLO para velocidade
    hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if velocidadeAtivo then
            task.wait()
            hum.WalkSpeed = velocidadeGlobal
        end
    end)
    
    hum.Changed:Connect(function(property)
        if property == "WalkSpeed" and velocidadeAtivo then
            task.wait()
            hum.WalkSpeed = velocidadeGlobal
        end
    end)
    
    -- Loop de segurança
    task.spawn(function()
        while char and char.Parent do
            if velocidadeAtivo and hum and hum.Parent then
                if hum.WalkSpeed ~= velocidadeGlobal then
                    hum.WalkSpeed = velocidadeGlobal
                end
            end
            task.wait(0.1)
        end
    end)
    
    print("[CAI HUB] ✓ Personagem respawnado - Funções reativadas!")
end)

Janela:CreateLabel("Cai Hub - Atualizado 2026")