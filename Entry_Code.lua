-- // Counselor Client Controller

task.wait(1)

local Counselor:Model = script.Parent.Parent

local Counselor_Hum:Humanoid = Counselor:WaitForChild("Humanoid")

local Counselor_Assets:Folder = Counselor:WaitForChild("Assets")

local Counselor_Manager:ModuleScript = require(script.Parent.Modules.Counselor_Manager)

local Connections:SharedTable = {}

local Game_Assets:Folder = game:GetService("ReplicatedStorage"):WaitForChild("Game_Assets")

local Main_Controller:ModuleScript = require(Game_Assets.Modules.Main_Controller)

local ClientScript_Table:SharedTable = {}

local Counselor_Stats:ModuleScript = require(Counselor.Stats)

local Current_Player:Player = Main_Controller.Services.Players.LocalPlayer

Main_Controller.Services.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) -- // Disabling roblox UI so it won't interfere with custom UI.

local Camera:Camera = workspace.CurrentCamera

local Tools_Accumulated:number = 0

local Can_DropTool:boolean = true

-- // States Variables

local Left_Control:boolean = false

local X_Bool:boolean = false

local FlashLight_ON:boolean = false

local CanChange_Camera:boolean = true

local MovementKeysHeld = {}

local Inventory_Keys:SharedTable = {
	
	[1] = Enum.KeyCode.One,
	
	[2] = Enum.KeyCode.Two,
	
	[3] = Enum.KeyCode.Three
	
}

local ToolsIn_Inventory:SharedTable = {}

--

local Player_Mouse:Mouse = Current_Player:GetMouse()

-- // Initializing the Script's workload [MAIN]

-- // Listening for Remotes

function ClientScript_Table.ListenForRemotes()
	
	-- // Checking for Client Inputs
	
	 -- // Remote Function
	
	Counselor_Assets.Remotes:WaitForChild("Counselor_RF").OnClientInvoke = function(action: string)
		
		if action == "GetMouseCF" then
			
			local MouseCFrame:CFrame = Player_Mouse.Hit.Position
			
			return MouseCFrame
			
		end
		
	end
	
	 --
	
	--
	
end

print(Inventory_Keys)

--

 -- // Initializing the Camera

function ClientScript_Table.InitCamera()

	-- // Declaring Variables

	local Sensitivity:number = 0.003

	local CamRotY:number = 0

	local CamRotX:number = 0

	Main_Controller.Services.UIS.MouseBehavior = Enum.MouseBehavior.LockCenter

	Main_Controller.Services.UIS.MouseIconEnabled = false

	local ShoulderOffset:Vector3 = Vector3.new(1.25,2.5,6)

	local Smoothness:number = 0.15

	Camera.CameraType = Enum.CameraType.Scriptable
	
	-- // Checking if the user has VR, if so, we enable mobile support and dont do stuff to the camera to not mess up their view.
	
	local VR_Service = game:GetService("VRService")
	
	if VR_Service.VREnabled then
		
		CanChange_Camera = false
		
		local MobileSupport_HUD:ScreenGui = Current_Player.PlayerGui:WaitForChild("Counselor_MSHUD", 15)
		
		if MobileSupport_HUD then
			
			MobileSupport_HUD.Enabled = true
			
		end
		
	end
	
	--

	-- // Checking whenever the mouse's movement changes to rotate the camera accordingly

	Connections["CameraInput"] = Main_Controller.Services.UIS.InputChanged:Connect(function(Input, GMP)

		if GMP then return end

		-- // Mouse

		if Input.UserInputType == Enum.UserInputType.MouseMovement then

			CamRotY -= Input.Delta.X * Sensitivity

			CamRotX = math.clamp(
				CamRotX - Input.Delta.Y * Sensitivity,
				-1.3,
				1.3
			)

			-- // Controller

		elseif Input.UserInputType == Enum.UserInputType.Gamepad1
			and Input.KeyCode == Enum.KeyCode.Thumbstick2 then

			CamRotY -= Input.Position.X * Sensitivity * 4

			CamRotX = math.clamp(
				CamRotX + Input.Position.Y * Sensitivity * 4,
				-1.3,
				1.3
			)

			-- // Mobile

		elseif Input.UserInputType == Enum.UserInputType.Touch then

			CamRotY -= Input.Delta.X * Sensitivity

			CamRotX = math.clamp(
				CamRotX - Input.Delta.Y * Sensitivity * 3,
				-1.3,
				1.3
			)

		end

	end)


	--

	-- // Updating the camera every frame

	Connections["CameraUpdate"] = Main_Controller.Services.RunService.RenderStepped:Connect(function(delta:number)
		
		if not Counselor:GetAttribute("Jumping") and CanChange_Camera and not workspace:GetAttribute("Killing_Jason") then
			
			if Counselor_Hum.Health <= 0 then Connections["CameraUpdate"]:Disconnect() return end

		local Counselor_Root:BasePart = Counselor.HumanoidRootPart

		local Camera_Rotation:CFrame = CFrame.new(Counselor_Root.Position) * CFrame.Angles(0, CamRotY, 0) * CFrame.Angles(CamRotX, 0, 0)

		local Camera_Position:Vector3 = Camera_Rotation.Position - Camera_Rotation.LookVector * ShoulderOffset.Z + Camera_Rotation.RightVector * ShoulderOffset.X + Vector3.new(0, ShoulderOffset.Y, 0)

		local Goal:CFrame = CFrame.new(Camera_Position, Camera_Rotation.Position + Camera_Rotation.LookVector)

		Camera.CFrame = Camera.CFrame:Lerp(Goal, Smoothness)

		local flatYawRotation = CFrame.Angles(0, CamRotY, 0)
		
			local flatForward = flatYawRotation.LookVector

		Counselor_Root.CFrame = CFrame.new(
			
			Counselor_Root.Position,
			
			Counselor_Root.Position + Vector3.new(flatForward.X, 0, flatForward.Z)
		)
		
		end


		end)
	
	

	--

end

 --

-- // UI Initializer

function ClientScript_Table.InitUI()
	
	-- // Initializing the Inventory-HUD & Minimap
	
	local Inventory_HUD:ScreenGui = Counselor_Assets.HUD.Inventory_HUD:Clone()
	
	Inventory_HUD.Parent = Current_Player.PlayerGui
	
	local Selected_Tool:number = 1
	
	local Inventory_Containers:Folder = Inventory_HUD.Holder.Inventory_Holder.Inventory_Containers
	
	local MiniMap_HUD:ScreenGui = Counselor_Assets.HUD.MiniMap_HUD:Clone()
	
	MiniMap_HUD.Parent = Current_Player.PlayerGui
	
	local MS_HUD:ScreenGui = Counselor_Assets.HUD.Counselor_MSHUD:Clone()
	
	MS_HUD.Parent = Current_Player.PlayerGui
	
	if Main_Controller.Services.UIS.GamepadEnabled then

		local CAS = game:GetService("ContextActionService")

		-- // Previous inventory

		CAS:BindAction("PreviousInventory", function(_, State)

			if State ~= Enum.UserInputState.Begin then return end

			Selected_Tool -= 1

			if Selected_Tool < 1 then
				
				Selected_Tool = Tools_Accumulated
				
			end

		end, false, Enum.KeyCode.ButtonL1)

		-- // Next inventory

		CAS:BindAction("NextInventory", function(_, State)

			if State ~= Enum.UserInputState.Begin then return end

			Selected_Tool += 1

			if Selected_Tool > Tools_Accumulated then
				
				Selected_Tool = 1
				
			end

		end, false, Enum.KeyCode.ButtonR1)

		-- // Equip / Unequip

		CAS:BindAction("EquipInventory", function(_, State)

			if State ~= Enum.UserInputState.Begin then return end

			local Tool = Current_Player.Backpack:GetChildren()[Selected_Tool]

			if not Tool then return end

			if Counselor:GetAttribute("State") == "Running" or Counselor:GetAttribute("Grabbed") then
				
				return
					
			end

			if not Counselor:FindFirstChild(Tool.Name) then

				Counselor_Assets.Remotes.Counselor_Remote:FireServer(
					
					"Equip_Tool",
					
					Tool,
					
					Current_Player.UserId
				)

			else

				Counselor_Assets.Remotes.Counselor_Remote:FireServer(
					
					"Unequip_Tool",
					
					Tool,
					
					Current_Player.UserId
				)

			end

		end, false, Enum.KeyCode.ButtonY)

	end
	
	 -- // Checking whenever the player gets a tool
	 
	Connections["Tool_Added"] = Current_Player.Backpack.ChildAdded:Connect(function(Child:Tool)
			
			if Child:GetAttribute("Destroyable") or table.find(ToolsIn_Inventory, Child.Name) or Tools_Accumulated >= 3 then return end -- // don't let this go thru if we are destroying the tool after use
			
			task.wait() -- // Waiting a frame
			
			print(Tools_Accumulated)
			
			local Weapon:Tool = Child
			
			table.insert(ToolsIn_Inventory, Child.Name)

		Tools_Accumulated += 1
			
			local Tool_Index:number = Tools_Accumulated
			
		local Locked_Keybind = Inventory_Keys[Tool_Index]
			
			local Container_Spawner:ViewportFrame = Inventory_Containers["Container_".. Tool_Index]
			
			local Camera_Frame:Camera = Instance.new("Camera", Container_Spawner)
			
			Container_Spawner.CurrentCamera = Camera_Frame
			
			Camera_Frame.FieldOfView = 35
			
			local Tool_Body:Model = Child.Body:Clone()
			
			Tool_Body.Parent = Container_Spawner.WorldModel
			
			local Tool_CF, Tool_Size = Tool_Body:GetBoundingBox()
			
		local Largest = math.max(Tool_Size.X, Tool_Size.Y, Tool_Size.Z)
		
		local CameraPos:Vector3 = Tool_CF.Position + (Tool_CF.RightVector * (Largest * 1.65) + Vector3.new(0, Tool_Size.Y * 0.5, 0))
			
			Camera_Frame.CFrame = CFrame.new(CameraPos, Tool_CF.Position)
			
		warn("Added: ".. Weapon.Name)
		
		-- // Checking if the client is a mobile user

		if Main_Controller.Services.UIS.TouchEnabled then

			local MobileSupport_HUD:ScreenGui = Current_Player.PlayerGui:WaitForChild("Counselor_MSHUD")
			
			local Button = MobileSupport_HUD.Holder.Buttons["Inv_K"..Tool_Index]

			Connections["MobileInventory"..Tool_Index] = Button.MouseButton1Click:Connect(function()

				if Counselor:GetAttribute("State") == "Running" or Counselor:GetAttribute("Grabbed") then return end

				if not Counselor:FindFirstChild(Child.Name) then

					Counselor_Assets.Remotes.Counselor_Remote:FireServer("Equip_Tool",Child,Current_Player.UserId)

				else

					Counselor_Assets.Remotes.Counselor_Remote:FireServer("Unequip_Tool",Child,Current_Player.UserId)

				end

			end)

			
		end
		
		--
			
			 -- // Checking whenever the user equips the weapon
					
					warn("Printing")
			 
			Connections["InventoryInput".. Tool_Index] = Main_Controller.Services.UIS.InputBegan:Connect(function(input, gmp)
				
				if input.KeyCode == Locked_Keybind and not (Counselor:GetAttribute("State") == "Running") and not Counselor:GetAttribute("Grabbed") then
					
				print("Equipping tool from key:", Locked_Keybind, "GMP:", gmp)
					
					if not Counselor:FindFirstChild(Child.Name) then
						
						print("Wow")
					
					Counselor_Assets.Remotes.Counselor_Remote:FireServer("Equip_Tool", Child, Current_Player.UserId)
					
					else
						
						Counselor_Assets.Remotes.Counselor_Remote:FireServer("Unequip_Tool", Child, Current_Player.UserId)
				
				end
					
				end
			
			end)
			 
			 --
			 
			  -- // Checking whenever the tool is removed
			  
		Connections["ToolRemoved".. Weapon.Name] = Child.Destroying:Connect(function()
			
			local index = table.find(ToolsIn_Inventory, Child.Name)
					
			table.remove(ToolsIn_Inventory, index)
			
			Tools_Accumulated -= 1
			
			-- // Disconnecting Remains
			
			Connections["InventoryInput".. Tool_Index]:Disconnect()
			
			Connections["ToolRemoved".. Weapon.Name]:Disconnect()
			
			if Connections["MobileInventory"..Tool_Index] then
			
				Connections["MobileInventory"..Tool_Index]:Disconnect()
				
				end
			
			--
					
				Camera_Frame:Destroy()
				
				Container_Spawner.WorldModel:ClearAllChildren()
					
			  end)
			  
			  --
			
	 end)
	 
	 --
	
	--
	
end

--

local function ReturnToState(ReturnedBool:boolean)
	
	if Counselor:GetAttribute("Stamina") <= 0 then
		
		ReturnedBool = false
		
		if Counselor_Hum.MoveDirection.Magnitude <= 0 then

			Counselor_Assets.Remotes.Counselor_Remote:FireServer("Change_State", "Idle", Current_Player.UserId)

		else

			Counselor_Assets.Remotes.Counselor_Remote:FireServer("Change_State", "Walking", Current_Player.UserId)	

		end
		
		return
		
	end
	
end

-- // Input Initializer

local function Handle_States(State: string)
	
	-- // Running State
	
	if State == "Start_Running" then
	
	Counselor_Assets.Remotes.Counselor_Remote:FireServer("Change_State", "Running", Current_Player.UserId)

		task.spawn(ReturnToState, Left_Control)
		
	elseif State == "Stop_Running" then
		
		if Counselor_Hum.MoveDirection.Magnitude <= 0 then

			Counselor_Assets.Remotes.Counselor_Remote:FireServer("Change_State", "Idle", Current_Player.UserId)

		else

			Counselor_Assets.Remotes.Counselor_Remote:FireServer("Change_State", "Walking", Current_Player.UserId)	

		end
		
	end
	
	--
	
	-- // Jogging State
	
	if State == "Start_Jogging" then
		
		Counselor_Assets.Remotes.Counselor_Remote:FireServer("Change_State", "Jogging", Current_Player.UserId)

		task.spawn(ReturnToState, X_Bool)
		 
	elseif State == "Stop_Jogging" then
		
		if Counselor_Hum.MoveDirection.Magnitude <= 0 then

			Counselor_Assets.Remotes.Counselor_Remote:FireServer("Change_State", "Idle", Current_Player.UserId)

		else

			Counselor_Assets.Remotes.Counselor_Remote:FireServer("Change_State", "Walking", Current_Player.UserId)	

		end
		
	end
	
	--
	
	-- // Walking State
	
	if State == "Start_Walking" then
		
		Counselor_Assets.Remotes.Counselor_Remote:FireServer("Change_State", "Walking", Current_Player.UserId)
		
	elseif State == "Stop_Walking" then
		
		local anyHeld = false

		for _, key in pairs({Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D}) do

			if MovementKeysHeld[key] then

				anyHeld = true

				break

			end

		end

		if not anyHeld and not Left_Control and not X_Bool then

			Counselor_Assets.Remotes.Counselor_Remote:FireServer("Change_State", "Idle", Current_Player.UserId)

		end
		
	end
	
	--
	
end

function ClientScript_Table.ListenForInputs()
	
	-- // Listening for Flash-light Inputs
	
	Connections["Flashlight_Listener"] = Main_Controller.Services.UIS.InputBegan:Connect(function(input, gmp)
		
		if input.KeyCode == Enum.KeyCode.F and not FlashLight_ON then
			
			FlashLight_ON = true
			
			Counselor_Assets.Remotes.Counselor_Remote:FireServer("Enable_Flashlight", true, Current_Player.UserId)
			
		elseif input.KeyCode == Enum.KeyCode.F and FlashLight_ON then
			
			FlashLight_ON = false

			Counselor_Assets.Remotes.Counselor_Remote:FireServer("Enable_Flashlight", false, Current_Player.UserId)
			
		end
		
	end)
	
	--
	
	-- // Listening for Running/Jogging Inputs
	
	Connections["MovementListener"] = Main_Controller.Services.UIS.InputBegan:Connect(function(input, gmp)
		
		if Counselor:GetAttribute("Frozen") then return end -- // The counselor can't do input actions
		
		-- // Dropping Tools
		
		if input.KeyCode == Enum.KeyCode.Z and Counselor:FindFirstChildWhichIsA("Tool") and Can_DropTool then
			
			Can_DropTool = false
			
			Counselor_Assets.Remotes.Counselor_Remote:FireServer("Drop_Weapon", Counselor:FindFirstChildWhichIsA("Tool").Name, Current_Player.UserId)
			
			Can_DropTool = true
			
		end
		
		--
		
		-- // Running Code
		
		if input.KeyCode == Enum.KeyCode.LeftShift and not Left_Control and not X_Bool and Counselor:GetAttribute("Stamina") > 0 and Counselor_Hum.Health >= 50 then
			
			Left_Control = true
			
			task.spawn(Handle_States, "Start_Running")
			
		end
		
		--
		
		 -- // Walking Code
		 
		if table.find({Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D}, input.KeyCode) and not Left_Control and not X_Bool then
				
			MovementKeysHeld[input.KeyCode] = true
			
			task.spawn(Handle_States, "Start_Walking")
				
		 end
		 
		 --
		
		 -- // Jogging Code
		 
		if input.KeyCode == Enum.KeyCode.X and not X_Bool and not Left_Control and Counselor:GetAttribute("Stamina") > 0 and Counselor_Hum.MoveDirection.Magnitude > 0  and Counselor_Hum.Health >= 50 then
				
				X_Bool = true
				
			task.spawn(Handle_States, "Start_Jogging")
			
		elseif input.KeyCode == Enum.KeyCode.X and X_Bool and not Left_Control then
				
			X_Bool = false
			
			Handle_States("Stop_Jogging")
				
		 end
		 
		 --
		
	end)
	
	Connections["MovementDisconnect"] = Main_Controller.Services.UIS.InputEnded:Connect(function(input, gmp)
		
		if input.KeyCode == Enum.KeyCode.LeftShift and Left_Control and not X_Bool then

			Left_Control = false
			
			Handle_States("Stop_Running")

		end
		
		if table.find({Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D}, input.KeyCode) and not Left_Control and not X_Bool then
			
			MovementKeysHeld[input.KeyCode] = nil
			
			task.spawn(Handle_States, "Stop_Walking")
			
		end
		
	end)
	
	--
	
end

--

-- // Initializing the Counselor's client side

function ClientScript_Table.InitClient()

	task.spawn(ClientScript_Table.InitUI)
	
	task.spawn(ClientScript_Table.ListenForInputs)
	
	task.spawn(ClientScript_Table.InitCamera)
	
	task.spawn(ClientScript_Table.ListenForRemotes)
	
	-- // Checking if the client is a console user

		if Main_Controller.Services.UIS.GamepadEnabled and not Main_Controller.Services.UIS.TouchEnabled then

			local CAS = game:GetService("ContextActionService")

		warn("Detected console user!")
		
		-- // Walking

		CAS:BindAction("Walk", function(_, State)

			if State == Enum.UserInputState.Begin then

				task.spawn(Handle_States, "Start_Walking")

				warn("User Started Walking")

			elseif State == Enum.UserInputState.End then

				Handle_States("Stop_Walking")

			end

		end, false, Enum.KeyCode.ButtonL1)
		
		--

			-- // Run

			CAS:BindAction("Run", function(_, State)

				if State == Enum.UserInputState.Begin then

					Left_Control = true

					task.spawn(Handle_States, "Start_Running")

					task.spawn(ReturnToState, Left_Control)

					warn("User Started Running")

				elseif State == Enum.UserInputState.End then

					Left_Control = false

					Handle_States("Stop_Running")

				end

			end, false, Enum.KeyCode.ButtonL2)

			-- // Jog

			CAS:BindAction("Jog", function(_, State)

				if State == Enum.UserInputState.Begin then

					X_Bool = true

					task.spawn(Handle_States, "Start_Jogging")

					task.spawn(ReturnToState, X_Bool)

					warn("User Started Jogging")

				elseif State == Enum.UserInputState.End then

					X_Bool = false

					Handle_States("Stop_Jogging")

				end

			end, false, Enum.KeyCode.ButtonX)

	end
	
	--
	
	-- // Checking if the client is a mobile user
	
	if Main_Controller.Services.UIS.TouchEnabled then
		
		local MobileSupport_HUD:ScreenGui = Current_Player.PlayerGui:WaitForChild("Counselor_MSHUD")
		
		warn("Detected mobile user!")
		
		MobileSupport_HUD.Enabled = true
		
		local Mobile_Connections:SharedTable = {}
		
		local Is_Walking:boolean = false
		
		-- // Checking whenever the user moves
		
		Mobile_Connections["Walking"] = Counselor_Hum:GetPropertyChangedSignal("MoveDirection"):Connect(function()
			
			if Counselor_Hum.MoveDirection.Magnitude > 0 and not Is_Walking then
				
				Is_Walking = true
				
				task.spawn(Handle_States, "Start_Walking")
				
			elseif Counselor_Hum.MoveDirection.Magnitude <= 0 and Is_Walking then
				
				Is_Walking = false

				task.spawn(Handle_States, "Stop_Walking")
				
			end
			
		end)
		
		--
		
		-- // Looping thru each button in the folder
		
		for buttonkey, button in MobileSupport_HUD.Holder.Buttons:GetChildren() do
			
			-- // Checking for movement-based buttons
			
			if button:GetAttribute("Hold") then
				
				local Is_Holding:boolean = false
				
				warn("Went thru")
				
				-- // Checking the state
				
				if button.Name == "Run" then
				
				Mobile_Connections[buttonkey.. "Pressing"] = button.MouseButton1Down:Connect(function()
					
					if not Is_Holding then
						
							Is_Holding = true
							
							Left_Control = true
						
							task.spawn(Handle_States, "Start_Running")
							
							task.spawn(ReturnToState, Left_Control)
							
							warn("User Started Running")
						
					end
				
				end)
				
				
				Mobile_Connections[buttonkey.. "Releasing"] = button.MouseButton1Up:Connect(function()
					
						if Is_Holding then
							
							Is_Holding = false
							
							Left_Control = false
						
						Handle_States("Stop_Running")
						
					end
					
					end)
					
				end
					
				if button.Name == "Jog" then
					
					Mobile_Connections[buttonkey.. "Pressing"] = button.MouseButton1Down:Connect(function()

						if not Is_Holding then

							Is_Holding = true
							
							X_Bool = true

							task.spawn(Handle_States, "Start_Jogging")
							
							task.spawn(ReturnToState, X_Bool)
							
							warn("User Started Jogging")

						end

					end)


					Mobile_Connections[buttonkey.. "Releasing"] = button.MouseButton1Up:Connect(function()

						if Is_Holding then

							Is_Holding = false
							
							X_Bool = false

							Handle_States("Stop_Jogging")

						end

					end)
					
				end
				
				--
				
			end
			
			--
			
		end
		
		--
		
	end
	
	--
	
end

--

--

ClientScript_Table.InitClient()

 -- // A loop in the background for stamina
 
 task.spawn(function()
		
		-- // Adding Stamina
		
		task.spawn(function()
		
		while Counselor_Hum.Health > 0 do
			
			task.wait(1)
			
			if not X_Bool and not Left_Control and Counselor:GetAttribute("Stamina") < 100 then
				
				print("Adding Stamina")
				
			Counselor:SetAttribute("Stamina", Counselor:GetAttribute("Stamina") + 1)
				
			end
			
		end
		
		end)
		
		--
		
		 -- // Decrementing Stamina
		 
	while Counselor_Hum.Health > 0 do
		
		if (X_Bool or Left_Control) and Counselor:GetAttribute("Stamina") > 0 then
			
			print("Decrementing Stamina")

			Counselor:SetAttribute("Stamina", Counselor:GetAttribute("Stamina") - 1)
			
		end
		
		task.wait(Counselor_Stats.Stamina_CD)
		
		-- // If the user's stamina ran out
		
		if Counselor:GetAttribute("Stamina") <= 0 then
			
			X_Bool = false
			
			Left_Control = false
			
			if Counselor_Hum.MoveDirection.Magnitude <= 0 then

				Counselor_Assets.Remotes.Counselor_Remote:FireServer("Change_State", "Idle", Current_Player.UserId)

			else

				Counselor_Assets.Remotes.Counselor_Remote:FireServer("Change_State", "Walking", Current_Player.UserId)	

			end
			
		end
		
		--
		
	end
		 
		 --
		
 end)
 
 --
