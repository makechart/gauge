# gauge 的 test case ( @makechart/viewer 的 mctest )
mk = (value, max = 100) -> raw: [{value, max, unit: \KG}], binding: {value: {key: \value}, max: {key: \max}, unit: {key: \unit}}
# 沒綁 max: 上限用 config 的 range.max ( 預設 100 )
nomax = (value) -> raw: [{value, unit: \KG}], binding: {value: {key: \value}, unit: {key: \unit}}
# 推 anim 的時鐘到所有補間結束 ( d3 版等真實時間 )
settle = (c, ctx) ->
  if c.anim => for i from 0 til 500 => c.anim.step 16
  else ctx.wait 9000
mctest.suite do
  size: [400, 300]
  data: {half: mk(50), low: mk(12), full: mk(100), over: mk(140), nomax: nomax(72)}
  cases:
    * name: "nomax", data: \nomax, steps: settle
    * name: "nomax-range", data: \nomax, config: {range: {max: 200}}, steps: settle
    * name: "half", data: \half, steps: settle
    * name: "low", data: \low, steps: settle
    * name: "full", data: \full, steps: settle
    * name: "over", data: \over, steps: settle
    * name: "wedge", data: \half, config: {wedge: {percent: 0.4, round: 0}, pin: {stroke: \#c00, strokeWidth: 4, length: 0.6}}, steps: settle
    * name: "text", data: \half, config: {text: {number-size: 5, unit-size: 2}}, steps: settle
    * name: "palette", data: \half, config: {palette: {colors: <[#f80 #ddd]>}}, steps: settle
    * name: "update", data: \low, steps: [settle, ((c) -> d = mk 80; c.set-raw d.raw, d.binding), settle]

# 角度 / 範圍 / 色塊 / 刻度
mctest.suite do
  size: [400, 300]
  data: {half: mk(50), high: mk(88), neg: nomax(-40), km: nomax(63)}
  cases:
    * name: "angle-180", data: \half, config: {wedge: {angle: 180}}, steps: settle
    * name: "angle-300-thin", data: \high, config: {wedge: {angle: 300, percent: 0.9}}, steps: settle
    * name: "angle-360-pie", data: \half, config: {wedge: {angle: 360, percent: 0, round: 0}}, steps: settle
    * name: "angle-90", data: \half, config: {wedge: {angle: 90}}, steps: settle
    * name: "band-fill", data: \high, config: {band: {mode: \fill}}, steps: settle
    * name: "band-value", data: \high, config: {band: {mode: \value}}, steps: settle
    * name: "band-none", data: \half, config: {band: {mode: \none}}, steps: settle
    * name: "band-stops-value", data: \half, config: {band: {stops: '30, 50, 70, 90', gap: 4}}, steps: settle
    * name: "band-legend", data: \high, config: {band: {names: '正常, 注意, 危險'}}, steps: settle
    * name: "band-legend-bottom", data: \high, config: {band: {names: '正常, 注意, 危險'}, legend: {position: \bottom}}, steps: settle
    * name: "range-diverging", data: \neg
      config: {range: {min: -100, max: 100}, tick: {major: {count: 4}}, band: {mode: \fill, custom: true, stops: '', palette: {colors: <[#4a90d9]>}}}
      steps: settle
    * name: "tick-unit", data: \km, config: {wedge: {angle: 240}, tick: {major: {count: 10}, minor: {count: 2}, label: {unit: '公里'}}}, steps: settle
    * name: "tick-unit-all", data: \km, config: {tick: {label: {unit: 'km', unit-at: \all}}}, steps: settle
    * name: "tick-inside", data: \km, config: {tick: {position: \inside}, wedge: {percent: 0.85}}, steps: settle
    * name: "tick-none", data: \km, config: {tick: {show: false}}, steps: settle

# 指針 / 圓蓋 / 警示區 / 數字位置 / 圓角
mctest.suite do
  size: [400, 300]
  data: {high: mk(88), half: mk(50)}
  cases:
    * name: "pin-arrow-hub", data: \high, config: {pin: {style: \arrow, length: 0.9, strokeWidth: 8, hub: {show: true}}}, steps: settle
    * name: "pin-drop-hub", data: \high, config: {pin: {style: \drop, length: 1, strokeWidth: 9, stroke: \#c00, hub: {show: true, size: 0.1, color: \#333}}}, steps: settle
    * name: "pin-drop-half", data: \half, config: {wedge: {angle: 180}, pin: {style: \drop, length: 0.95, hub: {show: true}}}, steps: settle
    * name: "pin-bar", data: \high, config: {pin: {style: \bar, strokeWidth: 6}}, steps: settle
    * name: "pin-none-label", data: \high, config: {pin: {style: \none}, text: {position: \pin}}, steps: settle
    * name: "text-pin", data: \half, config: {text: {position: \pin, pin-size: 18}, pin: {style: \arrow, length: 0.5}}, steps: settle
    * name: "text-none", data: \half, config: {text: {position: \none}, pin: {style: \drop, length: 0.9, hub: {show: true}}}, steps: settle
    * name: "curved-bar", data: \high
      config: {wedge: {percent: 0.85, round: 1}, band: {mode: \none}, tick: {show: false}, pin: {style: \none}}
      steps: settle
    * name: "round-bands", data: \high, config: {wedge: {round: 1}, band: {gap: 3}}, steps: settle
    * name: "zone-inside", data: \high, config: {zone: {show: true}}, steps: settle
    * name: "zone-outside", data: \high, config: {zone: {show: true, position: \outside, style: \solid, range: '70, 100', width: 4}}, steps: settle
    * name: "zone-dashed-ticks-inside", data: \high, config: {zone: {show: true, style: \dashed}, tick: {position: \inside}}, steps: settle

# lite 版才有: 指針與數字的中間格
mctest.suite do
  size: [400, 300]
  data: low: mk 12
  cases:
    * name: "anim:update-frames", data: \low
      steps:
        * settle
        * (c, ctx) ->
            d = mk 80
            c.set-raw d.raw, d.binding
            for i from 1 to 4
              c.anim.step 70
              ctx.capture "t#{i * 70}"

# 樣式預設集 ( mod.styles ): 直接拿 mod 裡的 config 套, 跟網站一樣只合併部分設定. 資料用 sample ( 72 % )
sample = raw: [{value: 72, max: 100, unit: '%'}], binding: {value: {key: \value}, max: {key: \max}, unit: {key: \unit}}
style = (id) -> (c) ->
  c.config c.mod.styles.find(-> it.id == id).config
  c.resize!
  c.render!
mctest.suite do
  size: [400, 300]
  data: {sample, half-full: mk(100), low: mk(30)}
  cases:
    * name: "style-default", data: \sample, steps: [style(\default), settle]
    * name: "style-classic", data: \sample, steps: [style(\classic), settle]
    * name: "style-ring", data: \sample, steps: [style(\ring), settle]
    * name: "style-half", data: \sample, steps: [style(\half), settle]
    * name: "style-speedometer", data: \sample, steps: [style(\speedometer), settle]
    * name: "style-segments", data: \sample, steps: [style(\segments), settle]
    # 0.2.0 修的 bug
    * name: "fix-none-empty", data: \low, config: {band: {mode: \none}, palette: {colors: <[#4a90d9 #f80]>}}, steps: settle
    * name: "fix-half-round-value-full", data: \halfFull, config: {wedge: {angle: 180, round: 1}, band: {mode: \value}}, steps: settle
    * name: "fix-arrow-round-bands", data: \sample, config: {band: {mode: \track, gap: 4}, pin: {style: \arrow, length: 0.6, hub: {show: false}}}, steps: settle
    * name: "fix-drop-hub-color", data: \sample, config: {pin: {stroke: \#2a6}}, steps: settle
    # 0.3.0: 色塊預設跟配色; band.custom 才用 band.palette ( 色盤元件給的 {h, s, l, a} 物件也要能畫 )
    * name: "band-follow-palette", data: \sample, config: {band: {mode: \track}, palette: {colors: <[#8e44ad #16a085 #f39c12]>}}, steps: settle
    * name: "fix-band-palette-hsl", data: \sample
      config: {band: {mode: \track, custom: true, palette: {colors: [{h: 0, s: 1, l: 0.5, a: 1}, {h: 52, s: 1, l: 0.5, a: 1}, {h: 197, s: 1, l: 0.45, a: 1}]}}}
      steps: settle
    # band.tags: 依配色的語意標籤取色 ( 綠在最後也會用到第一個色塊 ); 找不到標籤的色塊依序取色
    * name: "band-tags", data: \sample
      config: {band: {mode: \track, tags: 'good, warn, bad'}, palette: {colors: [{hex: \#e5534b, tag: [\bad]}, {hex: \#f2c94c, tag: [\warn]}, \#3f7fd8, {hex: \#4caf50, tag: [\good]}]}}
      steps: settle
    * name: "band-tags-missing", data: \sample, config: {band: {mode: \track, tags: 'good, warn, bad'}, palette: {colors: <[#8e44ad #16a085 #f39c12]>}}, steps: settle
    # 預設配色帶標籤 ( 經典三色樣式 )
    * name: "band-tags-default", data: \sample, config: {band: {mode: \track, tags: 'good, warn, bad'}}, steps: settle
    # min / max / unit 都沒綁: 用 range.min / range.max, 沒有單位
    * name: "unbound-optional", data: {raw: [{value: 30}], binding: {value: {key: \value}}}, config: {range: {min: -50, max: 50}}, steps: settle

# mod.samples 的範例 ( 資料與 cfg 同 src 的 sample-list )
mctest.suite do
  size: [400, 300]
  data:
    diverging: raw: [{value: -38, min: -100, max: 100}], binding: {value: {key: \value}, min: {key: \min}, max: {key: \max}}
    bands: mk(68)
  cases:
    * name: "sample-diverging", data: \diverging, config: {range: {min: -100, max: 100}, tick: {major: {count: 4}}}, steps: settle
    * name: "sample-bands", data: \bands
      config: {band: {mode: \track, stops: '60%, 80%', tags: 'good, warn, bad', names: '正常, 注意, 危險'}}
      steps: settle

# 動畫: 數字跟指針同一段補間 ( 基準的 200 / 350 ), 補間結束時數字等於目標值.
# 照錄影的方式用 manual clock 每步 33ms ( 30fps ) 推
anim-to = (v, o = {}) -> (c) ->
  d = mk v
  c.anim.manual true
  c.set-raw d.raw, d.binding
  dur = 200 * c.anim.duration! / 350
  text = -> (if o.pin => c.g.pin.querySelector(\.pin-label) else c.g.number.querySelector(\text)).textContent
  num = -> parseInt text!
  # 補間中途: 已經離開起點, 但還沒到. 總步數剛好涵蓋補間長度 ( 多不到一步 )
  h = Math.floor(dur / 2 / 33)
  for i from 0 til h => c.anim.step 33
  if !(num! != v) => throw new Error("[gauge] number already at #v halfway ( #{text!} )")
  for i from h til Math.ceil(dur / 33) => c.anim.step 33
  if num! != v => throw new Error("[gauge] number is #{text!} after the tween, expected #v")
mctest.suite do
  size: [400, 300]
  data: {low: mk(12), one: mk(35)}
  cases:
    * name: "anim-number", data: \low, steps: [settle, anim-to(80), anim-to(1), settle]
    * name: "anim-number-pin", data: \one, config: {pin: {style: \none}, text: {position: \pin}}, steps: [settle, anim-to(1, pin: true), settle]
