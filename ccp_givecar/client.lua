local ESX = exports["es_extended"]:getSharedObject()

RegisterNetEvent('ccp_givecar:client:buildVehicleProps', function(spawnName, requestId, hidden)
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    local model = joaat(spawnName)
    if not IsModelInCdimage(model) or not IsModelAVehicle(model) then
        TriggerServerEvent('ccp_givecar:server:propsResult', requestId, false, 'Ungültiger Fahrzeug-Spawnname.')
        return
    end

    RequestModel(model)
    while not HasModelLoaded(model) do
        Wait(0)
    end

    -- Spawn etwas vor dem Spieler
    local fwd = GetEntityForwardVector(ped)
    local spawnPos = vector3(coords.x + fwd.x * 3.0, coords.y + fwd.y * 3.0, coords.z)

    local veh = CreateVehicle(model, spawnPos.x, spawnPos.y, spawnPos.z, heading, true, false)

    if not DoesEntityExist(veh) then
        SetModelAsNoLongerNeeded(model)
        TriggerServerEvent('ccp_givecar:server:propsResult', requestId, false, 'Fahrzeug konnte nicht erstellt werden.')
        return
    end

    SetEntityAsMissionEntity(veh, true, true)
    SetVehicleOnGroundProperly(veh)

    if hidden then
        SetEntityVisible(veh, false, 0)
        SetEntityCollision(veh, false, false)
        FreezeEntityPosition(veh, true)
        SetVehicleDoorsLocked(veh, 2)
    end

    -- Wichtig: kurz warten, damit Props sauber sind
    Wait(200)

    local props = ESX.Game.GetVehicleProperties(veh)

    -- Cleanup
    DeleteEntity(veh)
    SetModelAsNoLongerNeeded(model)

    TriggerServerEvent('ccp_givecar:server:propsResult', requestId, true, props)
end)
