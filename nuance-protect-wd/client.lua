CreateThread(function()
    while true do
        Wait(8000)
        if GetResourceState('nuance-protect') ~= 'started' then
            TriggerServerEvent('nuance-protect-wd:missing')
        end
    end
end)
