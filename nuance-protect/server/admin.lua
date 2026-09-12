Admin = {}

local function isAdmin(src)
    if src == 0 then
        return true
    end
    return IsPlayerAceAllowed(src, Config.Permissions.admin)
end

local function reply(src, message)
    if src == 0 then
        print(('[%s] %s'):format(Config.ResourceBrand, message))
        return
    end
    TriggerClientEvent('nuance-protect:notify', src, message)
end

local function resolveTarget(id)
    local src = tonumber(id)
    if not src then
        return nil
    end
    if GetPlayerName(src) then
        return src
    end
    return nil
end

function Admin.start()
    RegisterCommand('acban', function(src, args)
        if not isAdmin(src) then
            return reply(src, L('no_permission'))
        end
        local target = resolveTarget(args[1])
        if not target then
            return reply(src, L('player_not_found'))
        end
        local reason = table.concat(args, ' ', 2)
        if reason == '' then
            reason = 'ban staff'
        end
        Punish.apply(target, 'staff_ban', reason, 'ban')
        reply(src, L('banned_ok'))
    end, false)

    RegisterCommand('acunban', function(src, args)
        if not isAdmin(src) then
            return reply(src, L('no_permission'))
        end
        local identifier = args[1]
        if not identifier then
            return reply(src, L('player_not_found'))
        end
        if Bans.revoke(identifier) then
            reply(src, L('unbanned_ok'))
        else
            reply(src, L('already_unbanned'))
        end
    end, false)

    RegisterCommand('acwhitelist', function(src, args)
        if not isAdmin(src) then
            return reply(src, L('no_permission'))
        end
        local target = resolveTarget(args[1])
        if not target then
            return reply(src, L('player_not_found'))
        end
        local player = State.ensure(target)
        player.whitelisted = not player.whitelisted
        reply(src, player.whitelisted and L('whitelist_on') or L('whitelist_off'))
    end, false)

    RegisterCommand('acinfo', function(src, args)
        if not isAdmin(src) then
            return reply(src, L('no_permission'))
        end
        local target = resolveTarget(args[1] or src)
        if not target then
            return reply(src, L('player_not_found'))
        end
        local player = State.ensure(target)
        local lines = {
            ('joueur: %s [%s]'):format(player.name, target),
            ('ids: %s'):format(table.concat(player.identifiers, ', ')),
            ('strikes: %s'):format(json.encode(player.strikes)),
            ('whitelist: %s'):format(tostring(player.whitelisted)),
        }
        reply(src, table.concat(lines, ' | '))
    end, false)

    RegisterCommand('acbind', function(src)
        if src ~= 0 and not isAdmin(src) then
            return reply(src, L('no_permission'))
        end
        local computed = License.compute()
        print(('[%s] EMPREINTE: %s'):format(Config.ResourceBrand, computed))
        reply(src, L('bind_printed'))
    end, false)
end
