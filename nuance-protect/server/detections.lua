Detections = {}

local hashedWeapons = {}
local hashedModels = {}

local function hashList(names)
    local out = {}
    for _, name in ipairs(names or {}) do
        local hashed = GetHashKey(name)
        out[hashed] = name
        local ok, extra = pcall(joaat, name)
        if ok and extra then
            out[extra] = name
        end
    end
    return out
end

local function modelLabel(hash)
    return hashedModels[hash] or tostring(hash)
end

local function weaponLabel(hash)
    return hashedWeapons[hash] or tostring(hash)
end

local function ownerSource(entity)
    local ok, owner = pcall(NetworkGetFirstEntityOwner, entity)
    if ok and type(owner) == 'number' and owner > 0 then
        return owner
    end
    ok, owner = pcall(NetworkGetEntityOwner, entity)
    if ok and type(owner) == 'number' and owner > 0 then
        return owner
    end
    return nil
end

local function currentPedSnapshot(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return nil
    end
    local coords = GetEntityCoords(ped)
    local veh = GetVehiclePedIsIn(ped, false)
    local inVeh = veh and veh ~= 0
    local vehClass = 0
    if inVeh then
        vehClass = GetVehicleClass(veh)
    end
    local falling = false
    pcall(function()
        falling = IsPedFalling(ped)
    end)
    return {
        x = coords.x,
        y = coords.y,
        z = coords.z,
        bucket = GetPlayerRoutingBucket(src),
        inVeh = inVeh,
        vehClass = vehClass,
        falling = falling,
        justSpawned = false,
        health = GetEntityHealth(ped),
        armour = GetPedArmour(ped),
        visible = true,
        invincible = false,
        weapon = GetSelectedPedWeapon(ped),
    }
end

function Detections.refreshHashes()
    hashedWeapons = hashList(Config.Weapons.blacklisted)
    hashedModels = hashList(Config.Entities.blacklistedModels)
end

local function registerBlockedEvents(list, category)
    for _, eventName in ipairs(list or {}) do
        RegisterNetEvent(eventName, function()
            local src = source
            if type(src) ~= 'number' or src <= 0 then
                return
            end
            CancelEvent()
            Punish.apply(src, category, eventName)
        end)
    end
end

function Detections.start()
    Detections.refreshHashes()
    registerBlockedEvents(Config.BlacklistedEvents, 'blacklisted_event')
    registerBlockedEvents(Config.ProtectedEvents, 'protected_event')

    if Config.Explosions.enabled then
        AddEventHandler('explosionEvent', function(sender, ev)
            if type(sender) ~= 'number' or sender <= 0 then
                return
            end
            local denied, reason = Common.explosionDenied({
                type = ev.explosionType or ev.explosionType,
                damageScale = ev.damageScale,
                isInvisible = ev.isInvisible,
            }, {
                invisibleDamageBan = Config.Explosions.invisibleDamageBan,
                maxDamageScale = Config.Explosions.maxDamageScale,
                blockedTypes = Config.Explosions.blockedTypes,
            })
            if denied then
                CancelEvent()
                Punish.apply(sender, 'explosion', reason)
                return
            end
            local allowed = State.hitRate(sender, 'explosion', Config.Explosions.windowMs, Config.Explosions.maxPerWindow)
            if not allowed then
                CancelEvent()
                Punish.apply(sender, 'explosion', 'spam')
            end
        end)
    end

    if Config.Entities.enabled then
        AddEventHandler('entityCreating', function(entity)
            local src = ownerSource(entity)
            if not src then
                return
            end
            local model = GetEntityModel(entity)
            if hashedModels[model] then
                CancelEvent()
                Punish.apply(src, 'blacklisted_model', modelLabel(model))
                return
            end
            local typ = GetEntityType(entity)
            local key, maxHits = 'objects', Config.Entities.maxObjectsPerWindow
            if typ == 1 then
                key, maxHits = 'peds', Config.Entities.maxPedsPerWindow
            elseif typ == 2 then
                key, maxHits = 'vehicles', Config.Entities.maxVehiclesPerWindow
            end
            local allowed = State.hitRate(src, 'ent_' .. key, Config.Entities.windowMs, maxHits)
            if not allowed then
                CancelEvent()
                Punish.apply(src, 'entity_spam', key)
            end
        end)
    end

    if Config.Weapons.enabled then
        AddEventHandler('giveWeaponEvent', function(sender)
            if Config.Weapons.cancelGiveWeapon and type(sender) == 'number' and sender > 0 then
                CancelEvent()
                Punish.apply(sender, 'weapon_give', 'giveWeaponEvent')
            end
        end)
        AddEventHandler('removeWeaponEvent', function(sender)
            if Config.Weapons.cancelRemoveWeapon and type(sender) == 'number' and sender > 0 then
                CancelEvent()
                Punish.apply(sender, 'weapon_give', 'removeWeaponEvent')
            end
        end)
        AddEventHandler('removeAllWeaponsEvent', function(sender)
            if Config.Weapons.cancelRemoveWeapon and type(sender) == 'number' and sender > 0 then
                CancelEvent()
                Punish.apply(sender, 'weapon_give', 'removeAllWeaponsEvent')
            end
        end)
    end

    if Config.Particles.enabled then
        AddEventHandler('ptFxEvent', function(sender)
            if type(sender) ~= 'number' or sender <= 0 then
                return
            end
            local allowed = State.hitRate(sender, 'ptfx', Config.Particles.windowMs, Config.Particles.maxPerWindow)
            if not allowed then
                CancelEvent()
                Punish.apply(sender, 'particles', 'spam')
            end
        end)
    end

    if Config.Projectiles.enabled then
        AddEventHandler('startProjectileEvent', function(sender)
            if type(sender) ~= 'number' or sender <= 0 then
                return
            end
            local allowed = State.hitRate(sender, 'proj', Config.Projectiles.windowMs, Config.Projectiles.maxPerWindow)
            if not allowed then
                CancelEvent()
                Punish.apply(sender, 'projectiles', 'spam')
            end
        end)
    end

    AddEventHandler('clearPedTasksEvent', function(sender)
        if type(sender) == 'number' and sender > 0 then
            CancelEvent()
        end
    end)

    AddEventHandler('playerConnecting', function(name, _setKickReason, deferrals)
        local src = source
        deferrals.defer()
        Wait(0)
        deferrals.update('Nuance Protect...')
        local identifiers = {}
        for _, id in ipairs(GetPlayerIdentifiers(src) or {}) do
            identifiers[#identifiers + 1] = id
        end
        local tokens = {}
        for i = 0, 4 do
            local ok, token = pcall(GetPlayerToken, src, i)
            if ok and token and token ~= '' then
                tokens[#tokens + 1] = token
            end
        end
        local ban = Bans.find(identifiers, tokens)
        if ban then
            Logger.alert(('Connexion bloquée %s (%s)'):format(name, ban.reason))
            deferrals.done(L('banned_generic', ban.reason))
            return
        end
        deferrals.done()
    end)

    AddEventHandler('playerJoining', function()
        State.ensure(source)
    end)

    AddEventHandler('playerDropped', function()
        State.drop(source)
    end)

    RegisterNetEvent('nuance-protect:pong', function(nonce)
        local src = source
        local player = State.ensure(src)
        if type(nonce) ~= 'string' or nonce == '' then
            return
        end
        if player.heartbeatNonce and nonce == player.heartbeatNonce then
            player.lastPongAt = GetGameTimer()
            player.heartbeatNonce = nil
        end
    end)

    RegisterNetEvent('nuance-protect:clientSignal', function(kind, detail)
        local src = source
        if type(kind) ~= 'string' then
            return
        end
        -- Les signaux client ne bannissent jamais seuls: confirmation serveur uniquement.
        if kind == 'spawned' then
            State.markSpawned(src)
            return
        end
        if kind == 'resource_stop' then
            Punish.apply(src, 'heartbeat', detail or 'resource_stop', 'kick')
        end
    end)
end

function Detections.tickPlayer(src)
    local player = State.ensure(src)
    if State.hasBypass(src) then
        return
    end

    local snap = currentPedSnapshot(src)
    if not snap then
        return
    end

    if os.time() < (player.justSpawnedUntil or 0) then
        snap.justSpawned = true
    end

    if Config.Weapons.enabled and hashedWeapons[snap.weapon] then
        RemoveWeaponFromPed(GetPlayerPed(src), snap.weapon)
        Punish.apply(src, 'blacklisted_weapon', weaponLabel(snap.weapon))
    end

    if Config.Combat.enabled then
        if snap.health > Config.Combat.maxHealth + 5 then
            Punish.apply(src, 'health', tostring(snap.health))
        end
        if snap.armour > Config.Combat.maxArmour + 2 then
            Punish.apply(src, 'health', 'armour:' .. tostring(snap.armour))
        end

        local invincible = false
        pcall(function()
            invincible = GetPlayerInvincible(src)
        end)
        if invincible then
            player.godmodeHits = player.godmodeHits + 1
            if player.godmodeHits >= Config.Combat.godmodeSamples then
                Punish.apply(src, 'godmode', 'invincible')
                player.godmodeHits = 0
            end
        else
            player.godmodeHits = 0
        end

        local visible = true
        pcall(function()
            visible = IsEntityVisible(GetPlayerPed(src))
        end)
        if not visible then
            player.invisibleHits = player.invisibleHits + 1
            if player.invisibleHits >= Config.Combat.invisibleSamples then
                Punish.apply(src, 'invisible', 'entity_hidden')
                player.invisibleHits = 0
            end
        else
            player.invisibleHits = 0
        end
    end

    if Config.Movement.enabled then
        local now = GetGameTimer()
        if player.lastPos and player.lastPosAt then
            local ok, reason = Common.validateMove(player.lastPos, snap, now - player.lastPosAt, Config.Movement)
            if not ok then
                Punish.apply(src, reason, ('%.1fm'):format(Common.distance3(player.lastPos, snap)))
            end
        end
        player.lastPos = snap
        player.lastPosAt = now
    end
end

function Detections.heartbeatTick()
    if not Config.Heartbeat.enabled then
        return
    end
    local now = GetGameTimer()
    for _, id in ipairs(GetPlayers()) do
        local src = tonumber(id)
        if src then
            local player = State.ensure(src)
            if not State.hasBypass(src) then
                if player.lastPingAt > 0 and (now - player.lastPongAt) > Config.Heartbeat.timeoutMs then
                    Punish.apply(src, 'heartbeat', 'timeout', Config.Heartbeat.punish)
                else
                    local nonce = Common.fingerprint({
                        tostring(src),
                        tostring(now),
                        tostring(math.random(100000, 999999)),
                    })
                    player.heartbeatNonce = nonce
                    player.lastPingAt = now
                    TriggerClientEvent('nuance-protect:ping', src, nonce)
                end
            end
        end
    end
end
