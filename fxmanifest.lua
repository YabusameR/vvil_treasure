fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'vvil_treasure'
author 'vvil'
version '1.0.0'
description '宝探し: 金属探知機を持って砂浜や野原を歩き、反応の強い所を掘る。掘り出し物は浜辺の買取人へ。まれに宝の地図が出る'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_script 'client.lua'
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
files { 'html/img/*.svg' }
dependencies { 'qbx_core', 'ox_lib', 'ox_inventory', 'oxmysql' }
