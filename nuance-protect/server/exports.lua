local function nuanceRunning()
    local name = Config.Nuance.resourceName or 'nuance'
    return GetResourceState(name) == 'started'
end

exports('IsReady', function()
    return License.isReady()
end)

exports('FlagPlayer', function(src, category, detail, action)
    if type(src) ~= 'number' or src <= 0 then
        return false
    end
    return Punish.apply(src, category or 'external', detail, action)
end)

exports('IsWhitelisted', function(src)
    if type(src) ~= 'number' then
        return false
    end
    return State.hasBypass(src)
end)

exports('MarkSpawned', function(src)
    if type(src) == 'number' then
        State.markSpawned(src)
    end
end)

exports('GetPlayerRecord', function(src)
    return State.players[src]
end)

-- Enregistre un event net avec quotas / interdiction client.
-- opts.serverOnly = true  -> un client qui fire l'event est sanctionné
-- opts.maxPerMinute = n
exports('SecureNetEvent', function(eventName, handler, opts)
    opts = opts or {}
    RegisterNetEvent(eventName, function(...)
        local src = source
        if type(src) == 'number' and src > 0 then
            if opts.serverOnly then
                CancelEvent()
                Punish.apply(src, 'protected_event', eventName)
                return
            end
            if opts.maxPerMinute then
                local allowed = State.hitRate(src, 'sec_' .. eventName, 60000, opts.maxPerMinute)
                if not allowed then
                    Punish.apply(src, 'protected_event', eventName .. ':rate')
                    return
                end
            end
        end
        handler(src, ...)
    end)
    return true
end)

CreateThread(function()
    Wait(1500)
    if Config.Nuance.requireRunning and not nuanceRunning() then
        Logger.warn(('Ressource %s absente: hooks Nuance inactifs.'):format(Config.Nuance.resourceName))
    elseif nuanceRunning() then
        Logger.info(('Hook Nuance actif (%s).'):format(Config.Nuance.resourceName))
        AddEventHandler('nuance:playerSpawned', function(src)
            if type(src) == 'number' then
                State.markSpawned(src)
            end
        end)
    end
end)
