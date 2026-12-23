# vvil_treasure

金属探知機で宝探しをする FiveM リソースです。

[English](#english)

> **試験版です。** 計算と進行は模擬テストで確かめましたが、ゲーム内ではまだ十分に試していません。

## できること

- GTA の金属探知機を手に持つと、近くに何かが埋まる。近づくほど音が速くなる
- 砂や土の上でだけ反応する。道路や床では反応しない
- 掘り出し物は5種類。買取人にまとめて売れる
- まれに出る宝の地図を使うと、宝箱の埋まった地域が地図に出る
- 掘った場所と時間はサーバーが確かめる

## 必要なもの

- qbx_core
- ox_lib
- ox_inventory
- ox_target
- oxmysql

Qbox のサーバー向けです。QBCore と ESX には対応していません。画面の文言は日本語だけです。

## 入れ方

1. `vvil_treasure` フォルダを `resources` に入れます（フォルダ名は変えないでください）
2. `server.cfg` に、必要なものより後に `ensure vvil_treasure` を足します

## コマンド

| コマンド | できること |
| --- | --- |
| `/treasureshop` | 管理者。買取人を、立っている場所へ動かす。`/treasureshop reset` で最初の場所へ |

## 設定

買取人の最初の場所と、宝の地図の6地域は、ゲーム内で位置を確かめていません。入れたら一度見てください。

`ox_inventory/data/items.lua` に、次のアイテムを足してください。

```lua
-- ===== vvil_treasure (宝探し) =====
    ['vvil_find_junk'] = { label = '錆びたガラクタ', weight = 100, stack = true, close = true, description = '宝探しの掘り出し物。浜辺の宝探しの買取所で $5 で売れる。', client = { image = 'nui://vvil_treasure/html/img/junk.svg' } },
    ['vvil_find_coin'] = { label = '古い硬貨', weight = 100, stack = true, close = true, description = '宝探しの掘り出し物。浜辺の宝探しの買取所で $50 で売れる。', client = { image = 'nui://vvil_treasure/html/img/coin.svg' } },
    ['vvil_find_ring'] = { label = '落とし物の指輪', weight = 100, stack = true, close = true, description = '宝探しの掘り出し物。浜辺の宝探しの買取所で $160 で売れる。', client = { image = 'nui://vvil_treasure/html/img/ring.svg' } },
    ['vvil_find_watch'] = { label = '古い懐中時計', weight = 100, stack = true, close = true, description = '宝探しの掘り出し物。浜辺の宝探しの買取所で $350 で売れる。', client = { image = 'nui://vvil_treasure/html/img/watch.svg' } },
    ['vvil_find_relic'] = { label = '古代の遺物', weight = 100, stack = true, close = true, description = '宝探しの掘り出し物。浜辺の宝探しの買取所で $1000 で売れる。', client = { image = 'nui://vvil_treasure/html/img/relic.svg' } },
    ['vvil_tmap'] = { label = '宝の地図', weight = 50, stack = true, close = true, description = '使うと、宝箱の埋まっている地域が地図に出る。金属探知機で探して掘ろう。', client = { image = 'nui://vvil_treasure/html/img/map.svg' }, server = { export = 'vvil_treasure.useMap' } },
```

## ライセンス

MIT

---

## English

Hunt for buried finds with a metal detector, with rare treasure maps leading to chests. Made for Qbox. The in-game text is Japanese only. Requires qbx_core, ox_lib, ox_inventory, ox_target, oxmysql. Put the `vvil_treasure` folder in `resources` and add `ensure vvil_treasure` after its dependencies. MIT licensed.
