ESX              = nil
local taxi = nil
local driver = nil
local inTransit = false

Citizen.CreateThread(function()
	while ESX == nil do
		TriggerEvent('esx:getSharedObject', function(obj) ESX = obj end)
		Citizen.Wait(250)
	end
end)

-- Chat Suggestion
Citizen.CreateThread(function()
	TriggerEvent('chat:addSuggestion', '/chauffeur', 'Call chauffeur')
end)

-- Check for arrival
Citizen.CreateThread(function()
	while true do
		Citizen.Wait(1)
		-- Get Coords
		local blip = GetFirstBlipInfoId(8)
		if (blip ~= 0) then
        	-- DO NOTHING
		else
			if inTransit then
				local playerPed = PlayerPedId()
				TaskVehicleTempAction(driver, taxi, 1, -1)
				ESX.ShowNotification('You have arrived', "success", 3000)
				TaskLeaveVehicle(playerPed, taxi, 0)
				Citizen.Wait(5000)
				TaskVehicleDriveWander(driver, taxi, 20.0, 786603)
				Citizen.Wait(15000)
				DeleteEntity(driver)
				DeleteEntity(taxi)
				inTransit = false
			end
		end
	end
end)

-- Commands
RegisterCommand("cancel-chauffeur", function()
	if DoesEntityExist(driver) then
		DeleteEntity(driver)
		print('Driver Deleted')
	end
	if DoesEntityExist(taxi) then
		DeleteEntity(taxi)
		print('Vehicle Deleted')
	end
	inTransit = false
	ESX.ShowNotification('Chauffeur was canceled', "info", 3000)
end)

RegisterCommand("chauffeur", function(source, args)
	-- Get Coords
	local blip = GetFirstBlipInfoId(8)
	local targetX = 0.0
	local targetY = 0.0
	local targetZ = 0.0
	if (blip ~= 0) then
        local coord = GetBlipCoords(blip)
        targetX = coord.x
        targetY = coord.y
		targetZ = coord.z

		--Request Vehicle Model
		RequestModel(Config.Vehicle)

		-- Wait for vehicle model to load
		while not HasModelLoaded(Config.Vehicle) do
			Wait(500)
		end

		-- Request Driver Model
		RequestModel(Config.Driver)

		-- Wait for driver model to load
		while not HasModelLoaded(Config.Driver) do
			Wait(500)
		end
		local driverHash = GetHashKey(Config.Driver)

		-- Get the player's position
		local playerPed = PlayerPedId()
		local playerCoords = GetEntityCoords(playerPed)

		-- Fade Screen Out
		DoScreenFadeOut(1000)
    	Citizen.Wait(2000)

		if IsScreenFadedOut then
			-- Create the vehicle
			taxi = CreateVehicle(Config.Vehicle, playerCoords.x, playerCoords.y, playerCoords.z, GetEntityHeading(playerPed), true, false)

			-- Create Driver
			driver = CreatePed(4, driverHash, playerCoords.x, playerCoords.y, playerCoords.z, GetEntityHeading(playerPed), true, true)

			-- Set the driver into the vehicle
			TaskWarpPedIntoVehicle(driver, taxi, -1)

			-- Wait to ensure the driver is in the vehicle
			Citizen.Wait(500)

			-- Set the player ped into the vehicle's driver seat
			SetPedIntoVehicle(playerPed, taxi, 0)

			-- Set Transit to true
			inTransit = true

			-- Give the vehicle back to the game
			SetEntityAsNoLongerNeeded(taxi)
			
			-- Fade Screen In
			Citizen.Wait(4000)
			DoScreenFadeIn(5000)

			-- Take Money
			TriggerServerEvent('Chauffeur:TakeMoney', Config.Price)

			-- Make the driver drive
			SetDriveTaskDrivingStyle(driver, 786603)
			TaskVehicleDriveToCoordLongrange(driver, taxi, targetX, targetY, targetZ, 20.0, 786603, 20.0)
		end
	else
		ESX.ShowNotification("You must set a waypoint before calling a chauffeur.", "error", 3000)
	end
end, false)