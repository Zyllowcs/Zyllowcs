Config = {}

-- Langue des messages joueur / staff: 'fr' ou 'en'
Config.Locale = 'fr'

-- Nom interne utilisé dans les logs. Ne pas changer après mise en production.
Config.ResourceBrand = 'nuance-protect'

--[[
    LIAISON EXCLUSIVE AU SERVEUR
    1. Démarrez la ressource une première fois.
    2. La console affiche l'empreinte.
    3. Collez-la dans expectedFingerprint.
    4. Remplissez allowedServerLicenseKeys avec votre sv_licenseKey Cfx.
    Sans empreinte valide, la ressource s'arrête (hors mode setup).
]]
Config.License = {
    enabled = true,
    -- Secret long, unique, jamais partagé. Changez-le avant le premier bind.
    secret = 'CHANGE_ME_NUANCE_LONG_RANDOM_SECRET',
    expectedFingerprint = '',
    allowedServerLicenseKeys = {
        -- 'cfxk_xxxxxxxxxxxxxxxxxxxxxxxx',
    },
    allowedProjectNames = {
        -- 'Nuance',
    },
    -- true = refuse de démarrer si l'empreinte ne correspond pas
    enforce = true,
}

Config.Logging = {
    console = true,
    saveFile = true,
    discordWebhook = '', -- URL Discord, laisser vide pour désactiver
    screenshotResource = 'screenshot-basic', -- optionnel
}

Config.Storage = {
    -- 'json' toujours disponible. 'oxmysql' si oxmysql est started.
    backend = 'json',
    jsonFile = 'data/bans.json',
    logFile = 'data/logs.json',
}

Config.Permissions = {
    admin = 'zyllow.ac.admin',
    bypass = 'zyllow.ac.bypass',
}

-- Identifiants (license:, steam:, discord:, fivem:) jamais sanctionnés
Config.BypassIdentifiers = {
    -- 'license:xxxxxxxx',
}

Config.Heartbeat = {
    enabled = true,
    intervalMs = 15000,
    timeoutMs = 45000,
    -- kick seulement: un crash client ne doit pas ban
    punish = 'kick',
}

Config.Movement = {
    enabled = true,
    sampleMs = 1500,
    onFoot = 12.0,       -- m/s ~ 43 km/h, largement au-dessus du sprint
    inVehicle = 95.0,    -- voitures rapides + légère marge
    inAir = 180.0,       -- avions / hélicos
    falling = 85.0,
    maxTeleport = 85.0,
    graceMultiplier = 1.45,
    maxSampleMs = 5000,
}

Config.Combat = {
    enabled = true,
    maxHealth = 200,
    maxArmour = 100,
    godmodeSamples = 4,
    invisibleSamples = 4,
}

Config.Weapons = {
    enabled = true,
    -- Toute arme donnée d'un client vers un autre est annulée.
    cancelGiveWeapon = true,
    cancelRemoveWeapon = true,
    blacklisted = {
        'WEAPON_RAILGUN',
        'WEAPON_RAYPISTOL',
        'WEAPON_RAYCARBINE',
        'WEAPON_RAYMINIGUN',
        'WEAPON_MINIGUN',
        'WEAPON_RPG',
        'WEAPON_HOMINGLAUNCHER',
        'WEAPON_EMPLAUNCHER',
        'WEAPON_GRENADELAUNCHER',
        'WEAPON_COMPACTLAUNCHER',
        'WEAPON_FIREWORK',
        'WEAPON_MARKSMANPISTOL',
        'WEAPON_GRENADELAUNCHER_SMOKE',
    },
}

Config.Entities = {
    enabled = true,
    maxVehiclesPerWindow = 8,
    maxPedsPerWindow = 10,
    maxObjectsPerWindow = 14,
    windowMs = 8000,
    blacklistedModels = {
        'rhino', 'hydra', 'lazer', 'hunter', 'bombushka', 'cargoplane',
        'blimp', 'blimp2', 'blimp3', 'oppressor', 'oppressor2',
        'annihilator', 'annihilator2', 'valkyrie', 'valkyrie2',
        'khanjali', 'thruster', 'minitank', 'savage', 'akula',
        'vigilante', 'deluxo', 'scramjet', 'toreador', 'stromberg',
        'avenger', 'avenger2', 'volatol', 'alkonost', 'strikeforce',
        'starling', 'mogul', 'nokota', 'pyro', 'molotok', 'seabreeze',
        'tula', 'rogue', 'howard', 'microlight',
        'cutter', 'dump', 'handler', 'cerberus', 'cerberus2', 'cerberus3',
        'jet', 'titan', 'cargoplane2',
    },
}

Config.Explosions = {
    enabled = true,
    maxPerWindow = 4,
    windowMs = 6000,
    maxDamageScale = 1.5,
    invisibleDamageBan = 1.0,
    -- types GTA souvent abusés par les menus
    blockedTypes = {
        [1] = true,  -- Grenade
        [2] = true,  -- GrenadeLauncher
        [4] = true,  -- Rocket
        [5] = true,  -- TankShell
        [25] = true, -- PlaneRocket
        [29] = true, -- Barrel
        [32] = true, -- GasCanister
        [33] = true, -- Extinguisher
        [35] = true, -- Train
        [36] = true, -- Blimp
        [37] = true, -- FlameExplode
        [38] = true, -- Tanker
        [39] = true, -- PlaneRocket
        [40] = true, -- VehicleBullet
        [41] = true, -- GasTank
        [47] = true, -- ExplosiveAmmo
        [48] = true, -- APCShell
        [49] = true, -- BombCluster
        [50] = true, -- BombGas
        [51] = true, -- BombIncendiary
        [52] = true, -- BombStandard
        [53] = true, -- Torpedo
        [54] = true, -- TorpedoUnderwater
        [55] = true, -- BombushkaCannon
        [56] = true, -- BombClusterSecondary
        [57] = true, -- HunterBarrage
        [58] = true, -- HunterCannon
        [59] = true, -- RogueCannon
        [60] = true, -- UnderwaterMine
        [61] = true, -- OrbitalCannon
        [70] = true, -- ExplosiveAmmoShotgun
        [82] = true, -- Railgun
        [83] = true, -- Blimp2
    },
}

Config.Particles = {
    enabled = true,
    maxPerWindow = 8,
    windowMs = 5000,
}

Config.Projectiles = {
    enabled = true,
    maxPerWindow = 10,
    windowMs = 4000,
}

--[[
    Événements que le client ne doit JAMAIS déclencher.
    Ajoutez ici vos events Nuance sensibles (give item, give money, set job...).
    L'export SecureNetEvent est préférable pour les nouveaux events.
]]
Config.ProtectedEvents = {
    -- 'nuance:giveItem',
    -- 'nuance:giveMoney',
    -- 'nuance:setJob',
    -- 'nuance:revive',
}

-- Events de frameworks / menus tiers: un client qui les fire sur Nuance est suspect.
Config.BlacklistedEvents = {
    'esx:getSharedObject',
    'esx:giveInventoryItem',
    'esx:setJob',
    'esx_ambulancejob:revive',
    'esx_policejob:handcuff',
    'esx_society:withdrawFromSociety',
    'QBCore:Server:AddItem',
    'QBCore:ToggleDuty',
    'qb-admin:server:getplayers',
    'lscustoms:payGarage',
    'adminmenu:allowall',
    'HCheat:TempDisableDetection',
}

Config.Nuance = {
    resourceName = 'nuance',
    -- Si nuance n'est pas started, les hooks restent silencieux.
    requireRunning = false,
}

Config.Strikes = {
    speed = { warn = 2, kick = 4, ban = 6 },
    teleport = { warn = 1, kick = 3, ban = 5 },
    explosion = { warn = 1, kick = 2, ban = 3 },
    entity_spam = { warn = 1, kick = 2, ban = 3 },
    blacklisted_model = { warn = 0, kick = 1, ban = 1 },
    blacklisted_weapon = { warn = 0, kick = 1, ban = 2 },
    blacklisted_event = { warn = 0, kick = 0, ban = 1 },
    protected_event = { warn = 0, kick = 0, ban = 1 },
    heartbeat = { warn = 0, kick = 1, ban = 0 },
    godmode = { warn = 2, kick = 4, ban = 6 },
    invisible = { warn = 2, kick = 4, ban = 5 },
    weapon_give = { warn = 0, kick = 0, ban = 1 },
    particles = { warn = 1, kick = 3, ban = 5 },
    projectiles = { warn = 1, kick = 3, ban = 4 },
    health = { warn = 2, kick = 4, ban = 5 },
    staff_ban = { warn = 0, kick = 0, ban = 1 },
}

-- Durée de ban par défaut (heures). 0 = permanent.
Config.DefaultBanHours = 0
