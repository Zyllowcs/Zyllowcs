-- Algorithmes purs partagés (serveur + tests).
-- Garder le comportement aligné avec tests/test_protect.py.

Common = Common or {}

local FNV_OFFSET = 2166136261
local FNV_PRIME = 16777619

function Common.fnv1a32(str)
    local hash = FNV_OFFSET
    for i = 1, #str do
        hash = (hash ~ str:byte(i)) & 0xFFFFFFFF
        hash = (hash * FNV_PRIME) & 0xFFFFFFFF
    end
    return hash
end

function Common.toHex8(n)
    return string.format('%08x', n)
end

function Common.fingerprint(parts)
    local joined = table.concat(parts, '|')
    local a = Common.fnv1a32(joined)
    local b = Common.fnv1a32(joined .. '|nuance-protect')
    return Common.toHex8(a) .. Common.toHex8(b)
end

function Common.normalizeIdentifier(id)
    if type(id) ~= 'string' then
        return nil
    end
    local trimmed = id:match('^%s*(.-)%s*$')
    if not trimmed or trimmed == '' then
        return nil
    end
    return trimmed:lower()
end

function Common.normalizeList(list)
    local out = {}
    local seen = {}
    for _, id in ipairs(list or {}) do
        local n = Common.normalizeIdentifier(id)
        if n and not seen[n] then
            seen[n] = true
            out[#out + 1] = n
        end
    end
    return out
end

function Common.identifierOverlap(left, right)
    local set = {}
    for _, id in ipairs(Common.normalizeList(left)) do
        set[id] = true
    end
    for _, id in ipairs(Common.normalizeList(right)) do
        if set[id] then
            return true, id
        end
    end
    return false, nil
end

function Common.hitWindow(timestamps, nowMs, windowMs, maxHits)
    local cutoff = nowMs - windowMs
    local kept = {}
    for _, ts in ipairs(timestamps or {}) do
        if ts > cutoff then
            kept[#kept + 1] = ts
        end
    end
    if #kept >= maxHits then
        return false, kept, #kept
    end
    kept[#kept + 1] = nowMs
    return true, kept, #kept
end

function Common.distance3(a, b)
    local dx = a.x - b.x
    local dy = a.y - b.y
    local dz = a.z - b.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

function Common.validateMove(prev, curr, dtMs, rules)
    if not prev or not curr then
        return true, 'warmup'
    end
    if not dtMs or dtMs <= 0 or dtMs > (rules.maxSampleMs or 5000) then
        return true, 'warmup'
    end
    if prev.bucket ~= curr.bucket then
        return true, 'bucket'
    end
    if curr.justSpawned or prev.justSpawned then
        return true, 'spawn'
    end

    local dist = Common.distance3(prev, curr)
    local speed = dist / (dtMs / 1000.0)
    local maxSpeed = rules.onFoot

    if curr.inVeh then
        maxSpeed = rules.inVehicle
        if curr.vehClass == 15 or curr.vehClass == 16 then
            maxSpeed = rules.inAir
        end
    elseif curr.falling then
        maxSpeed = math.max(maxSpeed, rules.falling or maxSpeed)
    end

    local grace = rules.graceMultiplier or 1.35
    if dist >= (rules.maxTeleport or 80.0) and speed > maxSpeed * grace then
        return false, 'teleport'
    end
    if speed > maxSpeed * grace then
        return false, 'speed'
    end
    return true, nil, speed, dist
end

function Common.explosionDenied(ev, cfg)
    if ev.isInvisible and (ev.damageScale or 0) >= (cfg.invisibleDamageBan or 1.0) then
        return true, 'invisible_nuke'
    end
    if cfg.blockedTypes and cfg.blockedTypes[ev.type] then
        return true, 'blocked_type'
    end
    if (ev.damageScale or 0) > (cfg.maxDamageScale or 2.0) then
        return true, 'damage_scale'
    end
    return false, nil
end

function Common.nextStrikeAction(count, policy)
    policy = policy or {}
    if policy.ban and count >= policy.ban then
        return 'ban'
    end
    if policy.kick and count >= policy.kick then
        return 'kick'
    end
    if policy.warn and count >= policy.warn then
        return 'warn'
    end
    return 'log'
end

function Common.banIsActive(ban, now)
    if not ban or ban.active == false then
        return false
    end
    if ban.expiresAt == nil or ban.expiresAt == 0 then
        return true
    end
    return now < ban.expiresAt
end

function Common.playerMatchesBan(ban, identifiers, tokens, now)
    now = now or (os.time and os.time() or 0)
    if not Common.banIsActive(ban, now) then
        return false, nil
    end
    local hit, which = Common.identifierOverlap(ban.identifiers or {}, identifiers or {})
    if hit then
        return true, which
    end
    hit, which = Common.identifierOverlap(ban.tokens or {}, tokens or {})
    if hit then
        return true, which
    end
    return false, nil
end
