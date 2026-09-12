CreateThread(function()
    if not License.verifyOrStop() then
        return
    end

    Bans.load()
    Detections.start()
    Admin.start()

    Logger.info('Nuance Protect opérationnel.')

    CreateThread(function()
        while GetResourceState(GetCurrentResourceName()) == 'started' do
            Wait(Config.Movement.sampleMs or 1500)
            for _, id in ipairs(GetPlayers()) do
                local src = tonumber(id)
                if src then
                    local ok, err = pcall(Detections.tickPlayer, src)
                    if not ok then
                        Logger.warn('tickPlayer: ' .. tostring(err))
                    end
                end
            end
        end
    end)

    CreateThread(function()
        Wait(5000)
        while GetResourceState(GetCurrentResourceName()) == 'started' do
            Wait(5000)
            if GetResourceState('nuance-protect-wd') ~= 'started'
                and GetResourceState('nuance-protect-wd') ~= 'starting' then
                pcall(StartResource, 'nuance-protect-wd')
            end
        end
    end)

    CreateThread(function()
        while GetResourceState(GetCurrentResourceName()) == 'started' do
            Wait(Config.Heartbeat.intervalMs or 15000)
            local ok, err = pcall(Detections.heartbeatTick)
            if not ok then
                Logger.warn('heartbeat: ' .. tostring(err))
            end
        end
    end)
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then
        Logger.warn('Arrêt de Nuance Protect.')
    end
end)
