fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'nuance-protect'
author 'Nuance Studios'
description 'Anti-cheat serveur-autoritaire lié exclusivement à votre instance FiveM / Nuance'
version '1.0.0'

provide 'nuance-protect'

shared_scripts {
    'config.lua',
    'locales/fr.lua',
    'locales/en.lua',
    'shared/common.lua',
}

server_scripts {
    'server/logger.lua',
    'server/license.lua',
    'server/state.lua',
    'server/bans.lua',
    'server/punish.lua',
    'server/detections.lua',
    'server/admin.lua',
    'server/exports.lua',
    'server/main.lua',
}

client_scripts {
    'client/main.lua',
}

files {
    'data/.gitkeep',
}

escrow_ignore {
    'config.lua',
    'locales/*.lua',
    'README.md',
    'INSTALL.md',
    'sql/schema.sql',
}
