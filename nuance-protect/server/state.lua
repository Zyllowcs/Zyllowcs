State = {
    players = {},
}

local function tokensOf(src)
    local list = {}
    for i = 0, 4 do
        local ok, token = pcall(GetPlayerToken, src, i)
        if ok and type(token) == 'string' and token ~= '' then
            list[#list + 1] = token
        end
    end
    return Common.normalizeList(list)
end

local function identifiersOf(src)
    local list = {}
    for _, id in ipairs(GetPlayerIdentifiers(src) or {}) do
        list[#list + 1] = id
    end
    return Common.normalizeList(list)
end

function State.ensure(src)
    local player = State.players[src]
    if player then
        return player
    end
    player = {
        src = src,
        name = GetPlayerName(src) or ('id:' .. tostring(src)),
        identifiers = identifiersOf(src),
        tokens = tokensOf(src),
        joinedAt = os.time(),
        lastPos = nil,
        lastPosAt = nil,
        justSpawnedUntil = os.time() + 20,
        strikes = {},
        windows = {},
        heartbeatNonce = nil,
        lastPingAt = 0,
        lastPongAt = GetGameTimer(),
        godmodeHits = 0,
        invisibleHits = 0,
        whitelisted = false,
    }
    State.players[src] = player
    return player
end

function State.drop(src)
    State.players[src] = nil
end

function State.hasBypass(src)
    local player = State.players[src]
    if not player then
        return false
    end
    if player.whitelisted then
        return true
    end
    if IsPlayerAceAllowed(src, Config.Permissions.bypass) then
        return true
    end
    local hit = Common.identifierOverlap(Config.BypassIdentifiers or {}, player.identifiers)
    return hit
end

function State.markSpawned(src)
    local player = State.ensure(src)
    player.justSpawnedUntil = os.time() + 15
    player.lastPos = nil
    player.lastPosAt = nil
end

function State.hitRate(src, key, windowMs, maxHits)
    local player = State.ensure(src)
    local now = GetGameTimer()
    local allowed, kept, count = Common.hitWindow(player.windows[key], now, windowMs, maxHits)
    player.windows[key] = kept
    return allowed, count
end

function State.addStrike(src, category)
    local player = State.ensure(src)
    player.strikes[category] = (player.strikes[category] or 0) + 1
    return player.strikes[category]
end
