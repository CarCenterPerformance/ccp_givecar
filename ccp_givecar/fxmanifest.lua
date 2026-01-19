fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'CCP Development'
description 'GiveCar'
version '1.0.0'

shared_scripts {
    'config.lua'
}

client_scripts {
    '@es_extended/imports.lua',
    'client.lua'
}

server_scripts {
    '@es_extended/imports.lua',
    'server.lua'
}


