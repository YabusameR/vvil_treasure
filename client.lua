-- 宝探しのクライアント側: 探知機を持っているあいだ、埋まった物との距離で音と表示を変える。掘るのは [E]
local DETECTOR = joaat(Config.Detector.item)
local target = nil         -- { x, y, map }
local mapArea = nil        -- MapSpots の番号
local mapBlip, mapRadius = nil, nil
local digging, shownText = false, nil

-- 足元(または指定の点)の地面の種類。掘れない地面なら nil
local function groundAt(x, y, z, ignore)
    local ray = StartExpensiveSynchronousShapeTestLosProbe(x, y, z + 2.0, x, y, z - 6.0, 1, ignore or 0, 7)
    local _, hit, pos, _, material = GetShapeTestResultIncludingMaterial(ray)
    if hit ~= 1 then return nil end
    return Config.Ground[material], pos
end

local function holding()
    local ped = cache.ped
    return GetSelectedPedWeapon(ped) == DETECTOR and not cache.vehicle and not IsPedSwimming(ped) and not IsEntityInWater(ped)
end

local function setText(t)
    if t == shownText then return end
    shownText = t
    if t then lib.showTextUI(t, { position = 'right-center' }) else lib.hideTextUI() end
end

-- 近くの「掘れる地面」の点を探して、サーバーに埋めてもらう
local function placeTarget()
    local c = GetEntityCoords(cache.ped)
    local spot = mapArea and Config.MapSpots[mapArea]
    local inMap = spot and #(vec2(c.x, c.y) - vec2(spot.coords.x, spot.coords.y)) <= Config.MapRadius + 25
    for _ = 1, 12 do
        local x, y
        if inMap then
            local a, r = math.random() * math.pi * 2, math.sqrt(math.random()) * Config.MapRadius
            x, y = spot.coords.x + math.cos(a) * r, spot.coords.y + math.sin(a) * r
        else
            local a, r = math.random() * math.pi * 2, Config.MinDist + math.random() * (Config.MaxDist - Config.MinDist)
            x, y = c.x + math.cos(a) * r, c.y + math.sin(a) * r
        end
        local found, groundZ = GetGroundZFor_3dCoord(x, y, c.z + 30.0, false)
        -- 宝の地図の地域では、地面の種類を問わない(海面より高い地面ならよい)
        local ok = found and math.abs(groundZ - c.z) < 12.0
            and (inMap and groundZ > 0.5 or not inMap and groundAt(x, y, groundZ + 0.5, cache.ped))
        if ok then
            local ok, isMap = lib.callback.await('vvil_treasure:place', false, x, y)
            if ok then
                target = { x = x, y = y, map = isMap }
                return true
            end
        end
    end
    return false
end

-- 距離ごとの音の間隔(ms)と、表示の段階(0〜5)
local function signal(d)
    if d <= Config.DigRange then return 120, 5 end
    if d <= 5 then return 250, 4 end
    if d <= 10 then return 450, 3 end
    if d <= 18 then return 750, 2 end
    if d <= 30 then return 1200, 1 end
    return nil, 0
end

local function bars(n) return string.rep('■', n) .. string.rep('□', 5 - n) end

local function dig()
    if digging then return end
    digging = true
    setText(nil)
    local done = lib.progressBar({
        duration = Config.DigSeconds * 1000, label = '掘っています…', canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { scenario = 'WORLD_HUMAN_GARDENER_PLANT' },
    })
    ClearPedTasks(cache.ped)
    if done then
        local ok, msg, kind = lib.callback.await('vvil_treasure:dig', false)
        lib.notify({ type = ok and (kind == 'rare' or kind == 'chest' or kind == 'map') and 'success' or (ok and 'inform' or 'error'),
            description = msg, duration = kind == 'chest' and 10000 or 5000 })
        if ok then
            target = nil
            if kind == 'chest' then
                mapArea = nil
                if mapBlip then RemoveBlip(mapBlip) RemoveBlip(mapRadius) mapBlip, mapRadius = nil, nil end
                PlaySoundFrontend(-1, 'PROPERTY_PURCHASE', 'HUD_AWARDS', true)
            elseif kind == 'rare' or kind == 'map' then
                PlaySoundFrontend(-1, 'PICK_UP', 'HUD_FRONTEND_DEFAULT_SOUNDLIBRARY', true)
            end
        end
    end
    digging = false
end

CreateThread(function()
    local nextBeep, nextPlace = 0, 0
    while true do
        if not holding() or digging then
            setText(nil)
            Wait(digging and 200 or 600)
        else
            local now = GetGameTimer()
            local c = GetEntityCoords(cache.ped)
            local here = groundAt(c.x, c.y, c.z, cache.ped)
            if not target and now >= nextPlace then
                nextPlace = now + 4000
                local spot = mapArea and Config.MapSpots[mapArea]
                local inMap = spot and #(vec2(c.x, c.y) - vec2(spot.coords.x, spot.coords.y)) <= Config.MapRadius + 25
                if (not here and not inMap) or not placeTarget() then
                    setText('金属探知機: 反応なし（砂浜や野原を歩いてみましょう）')
                end
            end
            if target then
                local d = #(vec2(c.x, c.y) - vec2(target.x, target.y))
                if d > Config.MaxDist + 25 and not target.map then
                    target = nil
                else
                    local gap, level = signal(d)
                    if gap and now >= nextBeep then
                        nextBeep = now + gap
                        PlaySoundFrontend(-1, level >= 4 and 'Beep_Red' or 'Beep_Green', 'DLC_HEIST_HACKING_SNAKE_SOUNDS', true)
                    end
                    if level >= 5 then
                        setText(('[E] 掘る　反応 %s%s'):format(bars(level), target.map and '　宝箱！' or ''))
                        if IsControlJustPressed(0, 38) then CreateThread(dig) end
                    else
                        setText(('金属探知機　反応 %s'):format(bars(level)))
                    end
                end
            end
            Wait(0)
        end
    end
end)

-- 宝の地図: 地域に円と印を出す
RegisterNetEvent('vvil_treasure:mapArea', function(i)
    local s = Config.MapSpots[i]
    if not s then return end
    mapArea, target = i, nil
    if mapBlip then RemoveBlip(mapBlip) RemoveBlip(mapRadius) end
    mapRadius = AddBlipForRadius(s.coords.x, s.coords.y, s.coords.z, Config.MapRadius)
    SetBlipColour(mapRadius, 46) SetBlipAlpha(mapRadius, 120)
    mapBlip = AddBlipForCoord(s.coords.x, s.coords.y, s.coords.z)
    SetBlipSprite(mapBlip, 587) SetBlipColour(mapBlip, 46) SetBlipRoute(mapBlip, true)
    BeginTextCommandSetBlipName('STRING') AddTextComponentSubstringPlayerName('宝箱: ' .. s.label) EndTextCommandSetBlipName(mapBlip)
end)

-- ===== 買取人 =====
local shopPed, shopBlip = nil, nil

local function openShop()
    local info = lib.callback.await('vvil_treasure:shopInfo', false)
    if not info then return end
    local options, total = {}, 0
    for _, it in ipairs(info.items) do total = total + it.count * it.price end
    options[#options + 1] = {
        title = total > 0 and ('掘り出し物をまとめて売る（$%d）'):format(total) or '掘り出し物をまとめて売る',
        description = #info.items > 0 and table.concat((function() local t = {} for _, it in ipairs(info.items) do t[#t + 1] = ('%s ×%d'):format(it.label, it.count) end return t end)(), '、') or '売れる物を持っていません',
        icon = 'hand-holding-dollar', disabled = total <= 0,
        onSelect = function()
            local ok, msg = lib.callback.await('vvil_treasure:sellAll', false)
            lib.notify({ type = ok and 'success' or 'error', description = msg })
        end,
    }
    options[#options + 1] = {
        title = ('金属探知機を買う（$%d）'):format(info.detector), icon = 'magnifying-glass',
        description = '手に持って、砂浜や野原を歩くと反応します',
        onSelect = function()
            local ok, msg = lib.callback.await('vvil_treasure:buyDetector', false)
            lib.notify({ type = ok and 'success' or 'error', description = msg })
        end,
    }
    local prices = {}
    for _, f in ipairs(Config.Finds) do prices[#prices + 1] = ('%s $%d'):format(f.label, f.price) end
    options[#options + 1] = { title = '買取価格', description = table.concat(prices, '、'), icon = 'tags', readOnly = true }
    local me = info.me
    options[#options + 1] = { title = '自分の記録', icon = 'user', readOnly = true,
        description = me and ('見つけた数 %d、遺物 %d、宝箱 %d、稼いだ額 $%d'):format(me.finds, me.relics, me.chests, me.earned) or 'まだ何も見つけていません' }
    local lines = {}
    for i, r in ipairs(info.top) do lines[#lines + 1] = ('%d位 %s $%d'):format(i, r.name or '???', r.earned) end
    options[#options + 1] = { title = '宝探しランキング（稼いだ額）', icon = 'trophy', readOnly = true,
        description = #lines > 0 and table.concat(lines, '\n') or 'まだ誰もいません' }
    lib.registerContext({ id = 'vvil_treasure_shop', title = Config.Shop.label, options = options })
    lib.showContext('vvil_treasure_shop')
end

local function removeShop()
    if shopPed then exports.ox_target:removeLocalEntity(shopPed) DeleteEntity(shopPed) shopPed = nil end
end

local function placeBlip(c)
    if shopBlip then RemoveBlip(shopBlip) end
    shopBlip = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(shopBlip, 587) SetBlipColour(shopBlip, 5) SetBlipScale(shopBlip, 0.8) SetBlipAsShortRange(shopBlip, true)
    BeginTextCommandSetBlipName('STRING') AddTextComponentSubstringPlayerName(Config.Shop.label) EndTextCommandSetBlipName(shopBlip)
end

CreateThread(function()
    while not GlobalState.vvil_treasure_shop do Wait(500) end
    local placed = nil
    while true do
        local c = GlobalState.vvil_treasure_shop
        local key = ('%.2f,%.2f,%.2f,%.1f'):format(c.x, c.y, c.z, c.w)
        if placed ~= key then removeShop() placeBlip(c) placed = key end
        local near = #(GetEntityCoords(cache.ped) - c.xyz) < 80.0
        if near and not shopPed then
            local model = joaat(Config.Shop.model)
            lib.requestModel(model)
            local z = c.z
            local found, gz = GetGroundZFor_3dCoord(c.x, c.y, c.z + 5.0, false)
            if found and math.abs(gz - c.z) < 6.0 then z = gz end
            shopPed = CreatePed(4, model, c.x, c.y, z, c.w, false, true)
            SetModelAsNoLongerNeeded(model)
            FreezeEntityPosition(shopPed, true) SetEntityInvincible(shopPed, true) SetBlockingOfNonTemporaryEvents(shopPed, true)
            TaskStartScenarioInPlace(shopPed, 'WORLD_HUMAN_STAND_IMPATIENT', 0, true)
            exports.ox_target:addLocalEntity(shopPed, { {
                name = 'vvil_treasure_shop', icon = 'fa-solid fa-gem', label = '宝探しの買取所', distance = 2.5, onSelect = openShop,
            } })
        elseif not near and shopPed then
            removeShop()
        end
        Wait(1500)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    removeShop()
    if mapBlip then RemoveBlip(mapBlip) RemoveBlip(mapRadius) end
    if shownText then lib.hideTextUI() end
end)
