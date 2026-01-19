local ESX = exports["es_extended"]:getSharedObject()

local pending = {} -- requestId -> data
local requestCounter = 0

-- DB Wrapper: oxmysql oder mysql-async
local function dbExecute(query, params, cb)
    if GetResourceState('oxmysql') == 'started' then
        exports.oxmysql:execute(query, params, cb)
    else
        MySQL.Async.execute(query, params, cb)
    end
end

local function dbFetchScalar(query, params, cb)
    if GetResourceState('oxmysql') == 'started' then
        exports.oxmysql:scalar(query, params, cb)
    else
        MySQL.Async.fetchScalar(query, params, cb)
    end
end

local function isAllowed(xPlayer)
    if not xPlayer then return false end
    local group = xPlayer.getGroup()
    return Config.AllowedGroups[group] == true
end

local function notify(src, msg)
    TriggerClientEvent('esx:showNotification', src, msg)
end

local function randomPlate(len)
    local charset = {}
    for i = 48, 57 do table.insert(charset, string.char(i)) end -- 0-9
    for i = 65, 90 do table.insert(charset, string.char(i)) end -- A-Z

    math.randomseed(GetGameTimer() + math.random(1, 999999))

    local plate = ""
    for i = 1, len do
        plate = plate .. charset[math.random(1, #charset)]
    end
    return plate
end

local function generateUniquePlate(cb)
    local function attempt()
        local plate = randomPlate(Config.PlateLength or 8)
        dbFetchScalar('SELECT plate FROM owned_vehicles WHERE plate = ?', { plate }, function(result)
            if result then
                attempt()
            else
                cb(plate)
            end
        end)
    end
    attempt()
end

RegisterCommand('givecar', function(source, args)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not isAllowed(xPlayer) then
        notify(src, 'Du hast keine Berechtigung für /givecar.')
        return
    end

    local targetId = tonumber(args[1])
    local spawnName = tostring(args[2] or '')

    if not targetId or spawnName == '' then
        notify(src, 'Benutzung: /givecar [SpielerID] [Spawnname]')
        return
    end

    local tPlayer = ESX.GetPlayerFromId(targetId)
    if not tPlayer then
        notify(src, 'Spieler nicht online.')
        return
    end

    requestCounter = requestCounter + 1
    local requestId = ('%s_%s_%s'):format(src, targetId, requestCounter)

    pending[requestId] = {
        adminSrc = src,
        targetSrc = targetId,
        targetIdentifier = tPlayer.getIdentifier(),
        spawnName = spawnName
    }

    TriggerClientEvent('ccp_givecar:client:buildVehicleProps', src, spawnName, requestId, Config.SpawnHiddenForProps == true)
    notify(src, ('Erstelle Fahrzeugdaten für %s...'):format(spawnName))
end, false)

RegisterNetEvent('ccp_givecar:server:propsResult', function(requestId, ok, data)
    local src = source
    local req = pending[requestId]
    if not req then return end

    -- Nur der Admin, der es ausgelöst hat, darf antworten
    if src ~= req.adminSrc then return end

    if not ok then
        notify(req.adminSrc, ('Fehler: %s'):format(tostring(data)))
        pending[requestId] = nil
        return
    end

    local props = data
    if type(props) ~= 'table' then
        notify(req.adminSrc, 'Fehler: Fahrzeug-Properties ungültig.')
        pending[requestId] = nil
        return
    end

    generateUniquePlate(function(plate)
        props.plate = plate

        local owner = req.targetIdentifier
        local vehicleJson = json.encode(props)

        -- Standard ESX owned_vehicles Insert
        -- Falls deine Tabelle andere Spalten hat: unten anpassen!
        local insertQuery = [[
            INSERT INTO owned_vehicles (owner, plate, vehicle, type, job, stored)
            VALUES (?, ?, ?, ?, ?, ?)
        ]]

        local params = { owner, plate, vehicleJson, 'car', nil, 1 }

        dbExecute(insertQuery, params, function(rowsChanged)
            notify(req.adminSrc, ('Fahrzeug %s mit Kennzeichen %s wurde an Spieler %d vergeben (in Garage).'):format(req.spawnName, plate, req.targetSrc))
            notify(req.targetSrc, ('Du hast ein Fahrzeug erhalten: %s (%s). Es ist in deiner Garage.'):format(req.spawnName, plate))
            pending[requestId] = nil
        end)
    end)
end)
