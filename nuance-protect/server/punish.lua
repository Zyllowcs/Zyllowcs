Punish = {}

local function formatBanDuration(hours)
    if not hours or hours <= 0 then
        return nil
    end
    if hours < 24 then
        return tostring(hours) .. 'h'
    end
    return tostring(math.floor(hours / 24)) .. 'j'
end

local function screenshot(src)
    local res = Config.Logging.screenshotResource
    if not res or GetResourceState(res) ~= 'started' then
        return
    end
    pcall(function()
        exports[res]:requestClientScreenshot(src, {
            encoding = 'jpg',
            quality = 0.7,
        }, function() end)
    end)
end

local function dropWith(src, message)
    DropPlayer(src, message)
end

function Punish.apply(src, category, detail, forcedAction)
    local player = State.ensure(src)
    if State.hasBypass(src) then
        Logger.info(('Bypass staff src=%s cat=%s detail=%s'):format(src, category, tostring(detail)))
        return 'bypass'
    end

    local count = State.addStrike(src, category)
    local policy = Config.Strikes[category] or { warn = 1, kick = 2, ban = 3 }
    local action = forcedAction or Common.nextStrikeAction(count, policy)

    Logger.alert(('Détection %s (%s) action=%s'):format(category, tostring(detail), action), {
        src = src,
        name = player.name,
        reason = category,
        detail = detail,
        strikes = count,
    })

    if action == 'log' then
        return action
    end

    if action == 'warn' then
        TriggerClientEvent('nuance-protect:notify', src, L('warn_player', category))
        return action
    end

    screenshot(src)

    if action == 'kick' then
        dropWith(src, L('kicked_generic', category))
        return action
    end

    if action == 'ban' then
        local hours = Config.DefaultBanHours or 0
        local expiresAt = 0
        if hours > 0 then
            expiresAt = os.time() + (hours * 3600)
        end
        Bans.add({
            identifiers = player.identifiers,
            tokens = player.tokens,
            reason = category .. ': ' .. tostring(detail),
            staff = Config.ResourceBrand,
            expiresAt = expiresAt,
        })
        local duration = formatBanDuration(hours)
        if duration then
            dropWith(src, L('banned_temp', duration, category))
        else
            dropWith(src, L('banned_generic', category))
        end
        return action
    end

    return action
end
