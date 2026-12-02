# gauge 的 test case ( @makechart/viewer 的 mctest )
mk = (value, max = 100) -> raw: [{value, max, unit: \KG}], binding: {value: {key: \value}, max: {key: \max}, unit: {key: \unit}}
# 沒綁 max: 上限用 config 的 range.max ( 預設 100 )
nomax = (value) -> raw: [{value, unit: \KG}], binding: {value: {key: \value}, unit: {key: \unit}}
# 數字每格往目標靠 10%, 約 400 格才完全停下. lite 版推 anim 的時鐘, d3 版等真實時間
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
    * name: "wedge", data: \half, config: {wedge: {percent: 0.4}, pin: {stroke: \#c00, strokeWidth: 4, length: 0.6}}, steps: settle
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
    * name: "angle-360-pie", data: \half, config: {wedge: {angle: 360, percent: 0}}, steps: settle
    * name: "angle-90", data: \half, config: {wedge: {angle: 90}}, steps: settle
    * name: "band-fill", data: \high, config: {band: {mode: \fill}}, steps: settle
    * name: "band-value", data: \high, config: {band: {mode: \value}}, steps: settle
    * name: "band-none", data: \half, config: {band: {mode: \none}}, steps: settle
    * name: "band-stops-value", data: \half, config: {band: {stops: '30, 50, 70, 90', gap: 4}}, steps: settle
    * name: "band-legend", data: \high, config: {band: {names: '正常, 注意, 危險'}}, steps: settle
    * name: "band-legend-bottom", data: \high, config: {band: {names: '正常, 注意, 危險'}, legend: {position: \bottom}}, steps: settle
    * name: "range-diverging", data: \neg
      config: {range: {min: -100, max: 100}, tick: {major: {count: 4}}, band: {mode: \fill, stops: '', palette: {colors: <[#4a90d9]>}}}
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
