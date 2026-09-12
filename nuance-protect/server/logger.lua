Logger = {}

local function locale()
    local pack = Locales[Config.Locale] or Locales.fr
    return pack
end

function L(key, ...)
    local pack = locale()
    local template = pack[key] or key
    if select('#', ...) > 0 then
        return template:format(...)
    end
    return template
end

local function appendJson(path, row)
    if not Config.Logging.saveFile then
        return
    end
    local raw = LoadResourceFile(GetCurrentResourceName(), path)
    local list = {}
    if raw and raw ~= '' then
        local ok, decoded = pcall(json.decode, raw)
        if ok and type(decoded) == 'table' then
            list = decoded
        end
    end
    list[#list + 1] = row
    if #list > 400 then
        local trimmed = {}
        for i = #list - 399, #list do
            trimmed[#trimmed + 1] = list[i]
        end
        list = trimmed
    end
    SaveResourceFile(GetCurrentResourceName(), path, json.encode(list), -1)
end

local function discord(title, description, color)
    local url = Config.Logging.discordWebhook
    if type(url) ~= 'string' or url == '' then
        return
    end
    PerformHttpRequest(url, function() end, 'POST', json.encode({
        username = 'Nuance Protect',
        embeds = {{
            title = title,
            description = description,
            color = color or 15158332,
            footer = { text = Config.ResourceBrand },
        }},
    }), { ['Content-Type'] = 'application/json' })
end

function Logger.line(level, message, extra)
    local payload = {
        t = os.date('!%Y-%m-%dT%H:%M:%SZ'),
        level = level,
        message = message,
        extra = extra or {},
    }
    if Config.Logging.console then
        print(('[%s] [%s] %s'):format(Config.ResourceBrand, level:upper(), message))
    end
    appendJson(Config.Storage.logFile, payload)
    return payload
end

function Logger.info(message, extra)
    return Logger.line('info', message, extra)
end

function Logger.warn(message, extra)
    return Logger.line('warn', message, extra)
end

function Logger.alert(message, extra)
    local row = Logger.line('alert', message, extra)
    local lines = { message }
    if extra then
        if extra.src then
            lines[#lines + 1] = ('id: %s'):format(extra.src)
        end
        if extra.name then
            lines[#lines + 1] = ('nom: %s'):format(extra.name)
        end
        if extra.reason then
            lines[#lines + 1] = ('raison: %s'):format(extra.reason)
        end
        if extra.detail then
            lines[#lines + 1] = ('detail: %s'):format(extra.detail)
        end
    end
    discord('Nuance Protect', table.concat(lines, '\n'), 15158332)
    return row
end
