-- 宝探しのサーバー側: 埋まっている場所を人ごとに覚え、掘ったときに距離と間隔を確かめてから、中身を渡す
local targets = {}   -- src -> { x, y, map = true/nil, at = 置いた時刻 }
local lastDig = {}   -- src -> os.time()
local mapHunt = {}   -- src -> MapSpots の番号(宝の地図を使ったあと、掘るまで)

local FINDS, PRICE = {}, {}
for _, f in ipairs(Config.Finds) do FINDS[f.item] = f PRICE[f.item] = f.price end

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS vvil_treasure (
        citizenid VARCHAR(50) NOT NULL PRIMARY KEY, name VARCHAR(100) NULL,
        finds INT NOT NULL DEFAULT 0, relics INT NOT NULL DEFAULT 0, chests INT NOT NULL DEFAULT 0,
        earned BIGINT NOT NULL DEFAULT 0)]])
end)

local function playerOf(src)
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return end
    local c = p.PlayerData.charinfo or {}
    return p, p.PlayerData.citizenid, ((c.firstname or '') .. ' ' .. (c.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '')
end

local function stat(cid, name, col, add)
    MySQL.insert(('INSERT INTO vvil_treasure (citizenid, name, %s) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE %s = %s + VALUES(%s), name = VALUES(name)')
        :format(col, col, col, col), { cid, name, add })
end

local function holdsDetector(src)
    local ped = GetPlayerPed(src)
    return ped ~= 0 and GetSelectedPedWeapon(ped) == joaat(Config.Detector.item) and GetVehiclePedIsIn(ped, false) == 0
end

local function dist2d(src, x, y)
    local c = GetEntityCoords(GetPlayerPed(src))
    return math.sqrt((c.x - x) ^ 2 + (c.y - y) ^ 2)
end

-- クライアントが選んだ「掘れる地面」の点を、埋めた場所として受け付ける。
-- 宝の地図の地域にいるときは、その地域の中の点だけ受け付けて、宝箱にする
lib.callback.register('vvil_treasure:place', function(src, x, y)
    if type(x) ~= 'number' or type(y) ~= 'number' or not holdsDetector(src) then return false end
    local spot = mapHunt[src] and Config.MapSpots[mapHunt[src]]
    if spot then
        local inArea = math.sqrt((spot.coords.x - x) ^ 2 + (spot.coords.y - y) ^ 2) <= Config.MapRadius + 5
        if inArea and dist2d(src, spot.coords.x, spot.coords.y) <= Config.MapRadius + 30 then
            targets[src] = { x = x, y = y, map = true, at = os.time() }
            return true, true
        end
    end
    local d = dist2d(src, x, y)
    if d < Config.MinDist - 1 or d > Config.MaxDist + 2 then return false end
    targets[src] = { x = x, y = y, at = os.time() }
    return true, false
end)

local function roll()
    if math.random() * 100 < Config.Map.chance then return Config.Map.item end
    local r, acc = math.random() * 100, 0
    for _, f in ipairs(Config.Finds) do
        acc = acc + f.chance
        if r < acc then return f.item end
    end
    return Config.Finds[1].item
end

-- 掘る。戻り値: 成功か、知らせる文
lib.callback.register('vvil_treasure:dig', function(src)
    local t = targets[src]
    local p, cid, name = playerOf(src)
    if not t or not p then return false, '何も埋まっていないようです。' end
    if not holdsDetector(src) then return false, '金属探知機を持っていません。' end
    if (lastDig[src] or 0) + Config.Cooldown > os.time() then return false, '少し休んでから掘りましょう。' end
    if dist2d(src, t.x, t.y) > Config.DigRange + 1.0 then return false, 'もう少し反応の強い所を探しましょう。' end
    -- 掘る時間ぶん待ったことを確かめる(置いてすぐは掘れない)
    if os.time() - t.at < Config.DigSeconds then return false, '掘るのが早すぎます。' end
    lastDig[src] = os.time()
    targets[src] = nil

    if t.map then
        mapHunt[src] = nil
        local cash = math.random(Config.Map.cash.min, Config.Map.cash.max)
        local bonus = Config.Map.bonus[math.random(#Config.Map.bonus)]
        p.Functions.AddMoney('cash', cash, 'vvil_treasure')
        if exports.ox_inventory:CanCarryItem(src, bonus, 1) then exports.ox_inventory:AddItem(src, bonus, 1) end
        stat(cid, name, 'chests', 1)
        stat(cid, name, 'earned', cash)
        return true, ('宝箱を掘り当てました！ $%d と %s が入っていました。'):format(cash, FINDS[bonus] and FINDS[bonus].label or bonus), 'chest'
    end

    local item = roll()
    if not exports.ox_inventory:CanCarryItem(src, item, 1) then return false, '荷物がいっぱいで、持ち帰れませんでした。' end
    exports.ox_inventory:AddItem(src, item, 1)
    stat(cid, name, 'finds', 1)
    if item == 'vvil_find_relic' then stat(cid, name, 'relics', 1) end
    if item == Config.Map.item then return true, '古びた宝の地図を見つけました！ 使うと、宝箱の場所が分かります。', 'map' end
    local f = FINDS[item]
    return true, ('%s を見つけました（買取 $%d）。'):format(f.label, f.price), f.price >= 350 and 'rare' or 'find'
end)

-- 宝の地図を使う: 地域を1つ選び、地図アイテムを1つ使う
exports('useMap', function(event, item, inventory, slot)
    if event ~= 'usingItem' then return end
    local src = inventory.id
    if mapHunt[src] then
        local s = Config.MapSpots[mapHunt[src]]
        TriggerClientEvent('vvil_treasure:mapArea', src, mapHunt[src])
        TriggerClientEvent('ox_lib:notify', src, { type = 'inform', description = ('もう地図を広げています。宝箱は %s のあたりです。'):format(s.label) })
        return false
    end
    local i = math.random(#Config.MapSpots)
    mapHunt[src] = i
    TriggerClientEvent('vvil_treasure:mapArea', src, i)
    TriggerClientEvent('ox_lib:notify', src, { type = 'success', duration = 10000,
        description = ('地図に印があります。宝箱は %s のあたりに埋まっています。金属探知機で探しましょう。'):format(Config.MapSpots[i].label) })
    return true
end)

-- 買取所
lib.callback.register('vvil_treasure:shopInfo', function(src)
    local p, cid = playerOf(src)
    if not p then return end
    local items = {}
    for _, f in ipairs(Config.Finds) do
        local n = exports.ox_inventory:Search(src, 'count', f.item) or 0
        if n > 0 then items[#items + 1] = { label = f.label, count = n, price = f.price } end
    end
    local me = MySQL.single.await('SELECT finds, relics, chests, earned FROM vvil_treasure WHERE citizenid = ?', { cid })
    local top = MySQL.query.await('SELECT name, earned, finds FROM vvil_treasure ORDER BY earned DESC LIMIT 5') or {}
    return { items = items, me = me, top = top, detector = Config.Detector.price }
end)

lib.callback.register('vvil_treasure:sellAll', function(src)
    local p, cid, name = playerOf(src)
    if not p then return false end
    local ped = GetPlayerPed(src)
    if #(GetEntityCoords(ped) - GlobalState.vvil_treasure_shop.xyz) > 6.0 then return false, '買取人から離れています。' end
    local total, count = 0, 0
    for _, f in ipairs(Config.Finds) do
        local n = exports.ox_inventory:Search(src, 'count', f.item) or 0
        if n > 0 and exports.ox_inventory:RemoveItem(src, f.item, n) then
            total = total + n * f.price
            count = count + n
        end
    end
    if total <= 0 then return false, '売れる物を持っていません。' end
    p.Functions.AddMoney('cash', total, 'vvil_treasure')
    stat(cid, name, 'earned', total)
    return true, ('%d個を $%d で買い取りました。'):format(count, total)
end)

lib.callback.register('vvil_treasure:buyDetector', function(src)
    local p = playerOf(src)
    if not p then return false end
    if #(GetEntityCoords(GetPlayerPed(src)) - GlobalState.vvil_treasure_shop.xyz) > 6.0 then return false, '買取人から離れています。' end
    if (exports.ox_inventory:Search(src, 'count', Config.Detector.item) or 0) > 0 then return false, 'もう金属探知機を持っています。' end
    if not exports.ox_inventory:CanCarryItem(src, Config.Detector.item, 1) then return false, '荷物がいっぱいです。' end
    if not p.Functions.RemoveMoney('cash', Config.Detector.price, 'vvil_treasure') then return false, ('現金が $%d 必要です。'):format(Config.Detector.price) end
    exports.ox_inventory:AddItem(src, Config.Detector.item, 1)
    return true, '金属探知機を買いました。手に持って、砂浜や野原を歩いてみましょう。'
end)

-- 買取人の場所(管理者が /treasureshop で動かせる)
local function loadShop()
    local ok, s = pcall(json.decode, GetResourceKvpString('shop') or '')
    local c = Config.Shop.coords
    GlobalState.vvil_treasure_shop = ok and type(s) == 'table' and vec4(s.x, s.y, s.z, s.w) or c
end
loadShop()

lib.addCommand('treasureshop', {
    help = '宝探しの買取人を、自分の立っている場所に置く(reset で初期の場所)',
    params = { { name = 'reset', type = 'string', optional = true } },
    restricted = 'group.admin',
}, function(src, args)
    if args.reset == 'reset' then
        DeleteResourceKvp('shop')
    else
        local ped = GetPlayerPed(src)
        local c = GetEntityCoords(ped)
        SetResourceKvp('shop', json.encode({ x = c.x, y = c.y, z = c.z - 1.0, w = GetEntityHeading(ped) }))
    end
    loadShop()
    TriggerClientEvent('ox_lib:notify', src, { type = 'success', description = '買取人の場所を変えました。' })
end)

AddEventHandler('playerDropped', function()
    targets[source], lastDig[source], mapHunt[source] = nil, nil, nil
end)
