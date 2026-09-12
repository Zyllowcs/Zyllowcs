local TARGET = 'nuance-protect'

RegisterNetEvent('nuance-protect-wd:missing', function()
    if GetResourceState(TARGET) ~= 'started' and GetResourceState(TARGET) ~= 'starting' then
        pcall(StartResource, TARGET)
    end
end)

CreateThread(function()
    Wait(4000)
    while true do
        Wait(4000)
        local state = GetResourceState(TARGET)
        if state ~= 'started' and state ~= 'starting' then
            print(('[nuance-protect-wd] %s est %s, redémarrage.'):format(TARGET, state))
            pcall(StartResource, TARGET)
        end
    end
end)
