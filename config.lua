Config = {}

-- 金属探知機(ox_inventory に元からある武器アイテム)。手に持っているあいだだけ反応する
Config.Detector = { item = 'WEAPON_METALDETECTOR', price = 800 }

-- 買取人の初期の場所(ベスプッチビーチ)。管理者は /treasureshop で、立っている場所へ動かせる
Config.Shop = { coords = vec4(-1560.0, -1160.0, 2.0, 140.0), model = 'a_m_m_beach_01', label = '宝探しの買取所' }

-- 掘れる地面(材質の値 → 種類)。それ以外(道路・床・岩)では反応しない
Config.Ground = {
    [-1595148316] = 'sand', [510490462] = 'sand', [909950165] = 'sand', [-1907520769] = 'sand',
    [509508168] = 'sand', [1288448767] = 'sand',
    [951832588] = 'soil', [2128369009] = 'soil', [-356706482] = 'soil', [-1885547121] = 'soil',
    [-1942898710] = 'soil', [1635937914] = 'soil', [1109728704] = 'soil', [-700658213] = 'soil',
    [1144315879] = 'soil', [560985072] = 'soil', [-461750719] = 'soil', [1333033863] = 'soil',
    [-1286696947] = 'soil', [-1833527165] = 'soil', [-913351839] = 'soil', [-2041329971] = 'soil',
    [-309121453] = 'soil',
}

-- 埋まっている物の置き方: 探知機を持った人から MinDist〜MaxDist m 離れた、掘れる地面に1つ
Config.MinDist, Config.MaxDist = 8.0, 28.0
Config.DigRange = 2.5     -- これより近ければ掘れる
Config.DigSeconds = 5     -- 掘る時間
Config.Cooldown = 3       -- 掘ってから、次を掘れるまでの秒

-- 掘り出し物と売値。chance の合計は 100 にする(地図は別枠)
Config.Finds = {
    { item = 'vvil_find_junk',  label = '錆びたガラクタ', price = 5,    chance = 45, img = 'junk' },
    { item = 'vvil_find_coin',  label = '古い硬貨',       price = 50,   chance = 31, img = 'coin' },
    { item = 'vvil_find_ring',  label = '落とし物の指輪', price = 160,  chance = 14, img = 'ring' },
    { item = 'vvil_find_watch', label = '古い懐中時計',   price = 350,  chance = 7,  img = 'watch' },
    { item = 'vvil_find_relic', label = '古代の遺物',     price = 1000, chance = 3,  img = 'relic' },
}
-- 宝の地図が出る確率(%)と、宝箱の中身
Config.Map = { item = 'vvil_tmap', chance = 1.0, cash = { min = 1500, max = 4000 },
    bonus = { 'vvil_find_watch', 'vvil_find_relic' } }
-- 宝箱の埋まっている地域(中心のまわり Radius m のどこか)。地図を使うと、このどれかが選ばれる
Config.MapRadius = 40.0
Config.MapSpots = {
    { label = 'パレト湾の浜辺',     coords = vec3(-275.0, 6635.0, 7.0) },
    { label = 'チュマシュの浜辺',   coords = vec3(-3200.0, 1100.0, 3.0) },
    { label = 'グレープシードの畑', coords = vec3(2050.0, 4870.0, 41.0) },
    { label = 'サンディ海岸の湖畔', coords = vec3(1300.0, 4000.0, 31.0) },
    { label = 'ゼンクード浜',       coords = vec3(-2200.0, -400.0, 5.0) },
    { label = 'レッドウッド付近の荒野', coords = vec3(1050.0, 2350.0, 50.0) },
}
