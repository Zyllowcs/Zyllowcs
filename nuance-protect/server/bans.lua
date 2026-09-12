Bans = {
    list = {},
}

local function persist()
    SaveResourceFile(GetCurrentResourceName(), Config.Storage.jsonFile, json.encode(Bans.list), -1)
end

local function loadJson()
    local raw = LoadResourceFile(GetCurrentResourceName(), Config.Storage.jsonFile)
    if not raw or raw == '' then
        Bans.list = {}
        return
    end
    local ok, decoded = pcall(json.decode, raw)
    if ok and type(decoded) == 'table' then
        Bans.list = decoded
    else
        Bans.list = {}
    end
end

local function hasOxmysql()
    return Config.Storage.backend == 'oxmysql' and GetResourceState('oxmysql') == 'started'
end

function Bans.load()
    if hasOxmysql() then
        local rows = MySQL.query.await([[
            SELECT id, identifiers, tokens, reason, staff, UNIX_TIMESTAMP(created_at) AS createdAt,
                   UNIX_TIMESTAMP(expires_at) AS expiresAt, active
            FROM nuance_protect_bans
            WHERE active = 1
        ]]) or {}
        Bans.list = {}
        for _, row in ipairs(rows) do
            Bans.list[#Bans.list + 1] = {
                id = row.id,
                identifiers = json.decode(row.identifiers or '[]'),
                tokens = json.decode(row.tokens or '[]'),
                reason = row.reason,
                staff = row.staff,
                createdAt = row.createdAt,
                expiresAt = row.expiresAt or 0,
                active = row.active == 1 or row.active == true,
            }
        end
        Logger.info(('Bans MySQL chargés: %s'):format(#Bans.list))
        return
    end
    loadJson()
    Logger.info(('Bans JSON chargés: %s'):format(#Bans.list))
end

function Bans.find(identifiers, tokens)
    local now = os.time()
    for _, ban in ipairs(Bans.list) do
        local hit, which = Common.playerMatchesBan(ban, identifiers, tokens, now)
        if hit then
            return ban, which
        end
    end
    return nil, nil
end

function Bans.add(payload)
    local ban = {
        id = payload.id or ('local-' .. tostring(os.time()) .. '-' .. tostring(math.random(1000, 9999))),
        identifiers = Common.normalizeList(payload.identifiers or {}),
        tokens = Common.normalizeList(payload.tokens or {}),
        reason = payload.reason or 'Nuance Protect',
        staff = payload.staff or 'console',
        createdAt = os.time(),
        expiresAt = payload.expiresAt or 0,
        active = true,
    }

    if hasOxmysql() then
        local insertId = MySQL.insert.await([[
            INSERT INTO nuance_protect_bans (identifiers, tokens, reason, staff, expires_at, active)
            VALUES (?, ?, ?, ?, IF(? = 0, NULL, FROM_UNIXTIME(?)), 1)
        ]], {
            json.encode(ban.identifiers),
            json.encode(ban.tokens),
            ban.reason,
            ban.staff,
            ban.expiresAt,
            ban.expiresAt,
        })
        ban.id = insertId or ban.id
    end

    Bans.list[#Bans.list + 1] = ban
    if not hasOxmysql() then
        persist()
    end
    return ban
end

function Bans.revoke(identifier)
    local needle = Common.normalizeIdentifier(identifier)
    if not needle then
        return false
    end
    local changed = false
    for _, ban in ipairs(Bans.list) do
        local hit = Common.identifierOverlap(ban.identifiers, { needle })
            or Common.identifierOverlap(ban.tokens, { needle })
        if hit and ban.active ~= false then
            ban.active = false
            changed = true
            if hasOxmysql() and type(ban.id) == 'number' then
                MySQL.update.await('UPDATE nuance_protect_bans SET active = 0 WHERE id = ?', { ban.id })
            end
        end
    end
    if changed and not hasOxmysql() then
        persist()
    end
    return changed
end
