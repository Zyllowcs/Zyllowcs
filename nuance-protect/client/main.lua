local resourceName = GetCurrentResourceName()

RegisterNetEvent('nuance-protect:ping', function(nonce)
    if type(nonce) == 'string' then
        TriggerServerEvent('nuance-protect:pong', nonce)
    end
end)

RegisterNetEvent('nuance-protect:notify', function(message)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(tostring(message or ''))
    EndTextCommandThefeedPostTicker(false, false)
end)

AddEventHandler('playerSpawned', function()
    TriggerServerEvent('nuance-protect:clientSignal', 'spawned')
end)

AddEventHandler('onClientResourceStop', function(res)
    if res == resourceName then
        TriggerServerEvent('nuance-protect:clientSignal', 'resource_stop', res)
    end
end)

CreateThread(function()
    Wait(2500)
    TriggerServerEvent('nuance-protect:clientSignal', 'spawned')
end)
