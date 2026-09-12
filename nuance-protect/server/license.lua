License = {}

local started = false
local bound = false
local fingerprint = ''

local function collectParts()
    local serverLicense = GetConvar('sv_licenseKey', '')
    local project = GetConvar('sv_projectName', GetConvar('sv_hostname', ''))
    return {
        serverLicense = serverLicense,
        project = project,
        secret = Config.License.secret or '',
    }
end

local function allowedLicense(serverLicense)
    local allowed = Config.License.allowedServerLicenseKeys or {}
    if #allowed == 0 then
        return true
    end
    for _, key in ipairs(allowed) do
        if key ~= '' and key == serverLicense then
            return true
        end
    end
    return false
end

local function allowedProject(project)
    local allowed = Config.License.allowedProjectNames or {}
    if #allowed == 0 then
        return true
    end
    local needle = (project or ''):lower()
    for _, name in ipairs(allowed) do
        if name ~= '' and name:lower() == needle then
            return true
        end
    end
    return false
end

function License.compute()
    local parts = collectParts()
    return Common.fingerprint({
        parts.serverLicense,
        parts.project,
        parts.secret,
    }), parts
end

function License.current()
    return fingerprint, bound
end

function License.verifyOrStop()
    if not Config.License.enabled then
        bound = true
        started = true
        Logger.info('Liaison serveur désactivée (Config.License.enabled = false).')
        return true
    end

    local computed, parts = License.compute()
    fingerprint = computed

    if not allowedLicense(parts.serverLicense) then
        Logger.alert('sv_licenseKey hors liste blanche.')
        if Config.License.enforce then
            StopResource(GetCurrentResourceName())
            return false
        end
    end

    if not allowedProject(parts.project) then
        Logger.alert('sv_projectName / hostname hors liste blanche.')
        if Config.License.enforce then
            StopResource(GetCurrentResourceName())
            return false
        end
    end

    local expected = Config.License.expectedFingerprint or ''
    if expected == '' then
        Logger.warn(L('license_setup'))
        print(('[%s] EMPREINTE A COLLER DANS config.lua -> Config.License.expectedFingerprint'):format(Config.ResourceBrand))
        print(('[%s] %s'):format(Config.ResourceBrand, computed))
        bound = false
        started = true
        return true
    end

    if expected ~= computed then
        Logger.alert(L('license_mismatch'))
        if Config.License.enforce then
            StopResource(GetCurrentResourceName())
            return false
        end
    end

    bound = expected == computed
    started = true
    Logger.info('Liaison serveur OK (' .. computed .. ').')
    return true
end

function License.isReady()
    return started
end
