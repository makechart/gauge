module.exports =
  pkg:
    name: 'gauge', version: '0.0.1'
    # lite: 不帶 d3 的 base. 補間改用 chart.anim, 可以逐格錄影 ( 見 @plotdb/chart utils/anim )
    extend: {name: "@makechart/base", version: "^0.2.2", path: "lite/index.html"}
    dependencies: []

  init: ({root, context, pubsub}) ->
    pubsub.fire \init, mod: mod {context}

svgns = "http://www.w3.org/2000/svg"
# 角度 0 在正上方, 順時針為正 ( 同 shape.arc ). 回傳以圓心為原點的 [x, y]
polar = (a, r) -> [r * Math.sin(a), -r * Math.cos(a)]
deg = (a) -> a * 180 / Math.PI
clamp = (v, a, b) -> if v < a => a else if v > b => b else v
num = (v) -> if typeof(v) == \number and isFinite(v) => v else null

# 依語言取字串, 比對順序同 @plotdb/chart: 完整碼 -> `-` 前段 -> zh* 對 zh-TW / zh-CN -> en
i18n = (t, lng) ->
  if typeof(t) != \object => return t
  l = "#{lng or ''}"
  for k in [l, l.split('-').0, (if /^zh/i.test(l) => (if /cn|sg|hans/i.test(l) => \zh-CN else \zh-TW) else '')]
    if k and t[k]? => return t[k]
  t.en

# 範例: 基本 ( 72 % ) / 正負發散 ( -100 ~ 100, 從 0 往兩邊填 ) / 分色區段加圖例
bind = (...ks) -> Object.fromEntries ks.map -> [it, {key: it}]
sample-list =
  * name: \default, label: {en: "Basic", "zh-TW": "基本"}
    raw: -> [{value: 72, max: 100, unit: '%'}]
    binding: bind \value, \max, \unit
  * name: \diverging, label: {en: "Positive / negative", "zh-TW": "正負值"}
    raw: -> [{value: -38, min: -100, max: 100}]
    binding: bind \value, \min, \max
    # 大格分 4 段, 刻度才會落在 0
    cfg: -> {range: {min: -100, max: 100}, tick: {major: {count: 4}}}
  * name: \bands, label: {en: "Bands with legend", "zh-TW": "分色區段"}
    raw: -> [{value: 68, max: 100, unit: '%'}]
    binding: bind \value, \max, \unit
    cfg: (lng) ->
      band:
        mode: \track, stops: '60%, 80%', tags: 'good, warn, bad'
        names: i18n {en: "Normal, Warning, Danger", "zh-TW": "正常, 注意, 危險"}, lng

mod = ({context}) ->
  {chart, ldcolor} = context
  {shape, anim: {join, ease}} = chart.utils
  cfg = chart.utils.config.from({
    preset: \default
    legend: \legend
  })
  # 圖例只用來說明色塊的名稱, 點選 / 篩選 / 排序對儀表沒有意義
  if cfg.legend => <[selectable actions crossfilter subset sort]>.map -> delete cfg.legend[it]
  # 填色用配色的第一色. 沒指定時配色元件預設是紅色開頭, 單一數值看起來像警示, 改成藍色開頭 ( preset 的物件共用, 複製一份再改 )
  # 綠黃紅帶語意標籤 ( good / warn / bad ), band.tags 依標籤取色 ( 見 bands )
  cfg.palette = {} <<< cfg.palette <<< default:
    name: \gauge
    colors: [\#3f7fd8, {hex: \#4caf50, tag: [\good]}, {hex: \#f2c94c, tag: [\warn]}, {hex: \#e5534b, tag: [\bad]}]

  # 範例清單 ( 順序即 sample 的 idx ). 第 0 組不帶 cfg: 舊的 host 只會拿第 0 組且忽略 cfg, 用預設設定就要畫得對
  samples: (o = {}) -> sample-list.map -> {name: it.name, label: i18n(it.label, o.lng)}
  # 範例資料 ( 說明卡與樣式縮圖用第 0 組 ). o 可能沒傳 ( 舊 host ); 不可用 this ( 呼叫時可能是 mod 或 chart )
  sample: (o = {}) ->
    s = sample-list[o.idx] or sample-list.0
    ret = {raw: s.raw(o.lng), binding: s.binding}
    if s.cfg => ret.cfg = s.cfg(o.lng)
    ret
  # 樣式預設集: 網站先把設定重設成預設值, 再深度合併 config. 所以只寫跟預設不同的部分, 不放資料相關的設定 ( 範圍等 )
  styles:
    * id: \default, name: {en: "Default", "zh-TW": "預設"}, config: {}
    * id: \classic, name: {en: "Classic", "zh-TW": "經典三色"}
      config:
        wedge: {angle: 270, percent: 0.7, round: 0}
        # 綠黃紅依配色的語意標籤取色: 換配色會跟著換, 配色沒有標籤時依序取色
        band: {mode: \track, tags: 'good, warn, bad'}
        tick: {minor: {count: 4}}
        pin: {style: \line, stroke: \#000, strokeWidth: 10, length: 0.33, hub: {show: false}}
    * id: \ring, name: {en: "Minimal ring", "zh-TW": "簡約環形"}
      config:
        wedge: {angle: 360, percent: 0.88}
        tick: {show: false}
        pin: {style: \none, hub: {show: false}}
    * id: \half, name: {en: "Half circle", "zh-TW": "半圓"}
      config:
        wedge: {angle: 180, percent: 0.62, round: 0}
        tick: {minor: {count: 0}}
        pin: {style: \bar, strokeWidth: 4, hub: {show: false}}
    * id: \speedometer, name: {en: "Speedometer", "zh-TW": "速度表"}
      config:
        wedge: {angle: 270, percent: 0.94, round: 0}
        # 細弧, 尾端 20% 是紅區
        band: {mode: \track, custom: true, stops: '80%', gap: 0, palette: {name: \speedometer, colors: <[#4a4a4a #e5534b]>}}
        # 0 到 100 時大刻度每 10, 小刻度每 5
        tick: {position: \inside, major: {count: 10, length: 10, width: 2}, minor: {count: 2, length: 5}, label: {size: 11}}
        pin: {style: \arrow, stroke: \#e5534b, strokeWidth: 6, length: 0.92, hub: {color: \#3c3c3c, size: 0.07}}
    * id: \segments, name: {en: "Rounded segments", "zh-TW": "分段圓角"}
      config:
        wedge: {percent: 0.78}
        band: {mode: \track, gap: 4}
        tick: {show: false}
  config: cfg <<<
    text:
      #enlarge: type: \boolean, default: false
      number-size: type: \number, default: 3, min: 1, max: 10, step: 0.1, desc: {en: "font size of the number ( em ); shrinks to fit when the width is too small", "zh-TW": "數字的字級 ( em )；寬度不夠時會自動縮小"}
      unit-size: type: \number, default: 1.2, min: 0.5, max: 10, step: 0.1, desc: {en: "font size of the unit ( em ); shrinks to fit when the width is too small", "zh-TW": "單位的字級 ( em )；寬度不夠時會自動縮小"}
      position: type: \choice, values: <[center pin none]>, default: \center, desc: {en: "where the number goes: center in the middle of the gauge, pin next to the needle and moving with it, none hidden", "zh-TW": "數字的位置：center 在儀表中間，pin 在指針旁並跟著指針移動，none 不顯示"}
      pin-size: type: \number, default: 14, min: 6, max: 72, step: 0.5, desc: {en: "font size of the number next to the needle ( px ), in pin position", "zh-TW": "pin 位置時，指針旁數字的字級 ( px )"}
    wedge:
      angle: type: \number, default: 240, min: 30, max: 360, step: 1, desc: {en: "how far the arc opens, in degrees, centered at the top: 180 is a half circle, 360 a full circle", "zh-TW": "弧形張開的角度 ( 度 )，以正上方為中心：180 為半圓，360 為整圈"}
      percent: type: \number, default: 0.82, min: 0, max: 1, step: 0.01, desc: {en: "inner radius of the arc as a share of the outer radius ( 0 to 1 ); 0 fills it like a pie, close to 1 makes a thin ring", "zh-TW": "弧形內徑佔外徑的比例 ( 0 到 1 )；0 為實心扇形，越接近 1 弧形越細"}
      round: type: \number, default: 1, min: 0, max: 1, step: 0.05, desc: {en: "roundness of the ends of the arc and of each band ( 0 to 1 ); 1 with a thin arc gives a curved bar look", "zh-TW": "弧形與各色塊兩端的圓角程度 ( 0 到 1 )；設 1 再搭配細的弧形就是 curved bar 的樣子"}
    # 沒綁 max 欄位, 或該格是空的時用這個上限 ( 原本會當成 1, 數值大於 1 就直接滿格 )
    range:
      min: type: \number, default: 0, desc: {en: "the value at the start of the arc, used when no min column is bound or its cell is empty; can be negative", "zh-TW": "弧形起點代表的數值，沒有綁定 min 欄位或該格為空時使用；可以是負數"}
      max: type: \number, default: 100, desc: {en: "the value of a full gauge, used when no max column is bound or its cell is empty", "zh-TW": "滿格代表的數值，沒有綁定 max 欄位或該格為空時使用"}
      baseline: type: \number, default: 0, desc: {en: "the fill grows from this value toward the current value, e.g. 0 in a -100 to 100 range fills left for negatives and right for positives; kept within the range", "zh-TW": "填色從這個數值長向目前的數值，例如範圍 -100 到 100 時設 0，負值往左填、正值往右填；超出範圍時取最近的端點"}
    band:
      mode: type: \choice, values: <[track fill value none]>, default: \none, desc: {en: "how the color bands are used: track colors the whole arc by band and the needle points at the value; fill colors only the filled part by band; value fills with the color of the band the value is in; none uses the palette, without bands", "zh-TW": "色塊的用法：track 整條弧依色塊上色，由指針指出數值；fill 只有填到的部分依色塊上色；value 整段填色用數值所在色塊的顏色；none 不分色塊，用配色"}
      stops: type: \text, default: '60%, 80%', desc: {en: "where one band ends and the next begins, separated by commas; a number is a value, a number with % is a share of the range, e.g. 60%, 80% makes three bands", "zh-TW": "色塊之間的分界，以逗號分隔；數字代表數值，加 % 代表佔範圍的比例，例如 60%, 80% 分成三個色塊"}
      # 關掉時色塊用配色 ( 跟著常用設定列 / 儀表板主題換色 ), 下面的 palette 不作用 ( 編輯器裡變灰, 見 enabledBy )
      custom: type: \boolean, default: false, desc: {en: "use the band colors below; off uses the palette, so the bands follow palette and theme changes", "zh-TW": "使用下面的色塊顏色；關閉時用配色，色塊會跟著換配色、換主題"}
      palette: type: \palette, default: {name: \traffic, colors: <[#4caf50 #f2c94c #e5534b]>}, enabledBy: \band.custom, desc: {en: "colors of the bands, from the start of the arc; used when custom is on", "zh-TW": "各色塊的顏色，從弧形起點依序套用；custom 打開時才使用"}
      tags: type: \text, default: '', desc: {en: "palette color tags for the bands, separated by commas, e.g. good, warn, bad: a band uses the palette color with its tag, or the next palette color in order when none has it", "zh-TW": "各色塊要用的配色標籤，以逗號分隔，例如 good, warn, bad：色塊用配色中帶有該標籤的顏色，找不到時依序取色"}
      names: type: \text, default: '', desc: {en: "names of the bands, separated by commas, shown in the legend, e.g. normal, warning, danger; empty hides the legend", "zh-TW": "各色塊的名稱，以逗號分隔，顯示在圖例，例如：正常, 注意, 危險；空白時不顯示圖例"}
      gap: type: \number, default: 1, min: 0, max: 20, step: 0.5, desc: {en: "gap between the bands, in degrees", "zh-TW": "色塊之間的間隔 ( 度 )"}
      empty: type: \color, default: \#e8e8e8, desc: {en: "color of the part not yet filled ( the track ), in fill, value and none modes", "zh-TW": "fill、value、none 模式下，還沒填到的部分 ( 底軌 ) 的顏色"}
    tick:
      show: type: \boolean, default: true, desc: {en: "draw tick marks and labels along the arc", "zh-TW": "沿著弧形畫刻度與刻度標籤"}
      position: type: \choice, values: <[outside inside]>, default: \outside, desc: {en: "put the ticks and labels outside or inside the arc", "zh-TW": "刻度與標籤放在弧形的外側或內側"}
      color: type: \color, default: \currentColor, desc: {en: "color of the tick marks", "zh-TW": "刻度線的顏色"}
      major:
        count: type: \number, default: 5, min: 1, max: 50, step: 1, desc: {en: "number of major divisions between the start and the end; each major tick gets a label", "zh-TW": "起點到終點之間分成幾個大格；每個大刻度都有標籤"}
        length: type: \number, default: 8, min: 0, max: 50, step: 0.5, desc: {en: "length of the major ticks ( px )", "zh-TW": "大刻度的長度 ( px )"}
        width: type: \number, default: 1.5, min: 0, max: 10, step: 0.5, desc: {en: "thickness of the major ticks ( px )", "zh-TW": "大刻度的粗細 ( px )"}
      minor:
        count: type: \number, default: 2, min: 0, max: 20, step: 1, desc: {en: "number of small divisions in each major division; 0 or 1 draws no minor ticks", "zh-TW": "每個大格再分成幾個小格；0 或 1 不畫小刻度"}
        length: type: \number, default: 4, min: 0, max: 50, step: 0.5, desc: {en: "length of the minor ticks ( px )", "zh-TW": "小刻度的長度 ( px )"}
        width: type: \number, default: 1, min: 0, max: 10, step: 0.5, desc: {en: "thickness of the minor ticks ( px )", "zh-TW": "小刻度的粗細 ( px )"}
      label:
        show: type: \boolean, default: true, desc: {en: "show the values at the major ticks", "zh-TW": "在大刻度旁顯示數值"}
        size: type: \number, default: 12, min: 6, max: 48, step: 0.5, desc: {en: "font size of the tick labels ( px )", "zh-TW": "刻度標籤的字級 ( px )"}
        format: type: \format, default: '', desc: {en: "number format of the tick labels; empty shows numbers as is", "zh-TW": "刻度標籤的數值格式；空白表示照原樣顯示"}
        unit: type: \text, default: '', desc: {en: "unit written after the tick labels, e.g. km", "zh-TW": "接在刻度標籤後面的單位，例如：公里"}
        unit-at: type: \choice, values: <[ends all]>, default: \ends, desc: {en: "write the unit on the first and last labels only ( ends ), or on every label ( all )", "zh-TW": "單位只寫在頭尾兩個標籤 ( ends )，或每個標籤都寫 ( all )"}
    zone:
      show: type: \boolean, default: false, desc: {en: "draw a thin extra arc marking a range, like the red zone of a tachometer", "zh-TW": "另外畫一條細的弧標出一段範圍，像轉速表的紅區"}
      range: type: \text, default: '80%, 100%', desc: {en: "start and end of the zone, separated by a comma; a number is a value, a number with % is a share of the range", "zh-TW": "警示區的起點與終點，以逗號分隔；數字代表數值，加 % 代表佔範圍的比例"}
      color: type: \color, default: \#e5534b, desc: {en: "color of the zone", "zh-TW": "警示區的顏色"}
      width: type: \number, default: 3, min: 0.5, max: 30, step: 0.5, desc: {en: "thickness of the zone ( px )", "zh-TW": "警示區的粗細 ( px )"}
      style: type: \choice, values: <[dotted dashed solid]>, default: \dotted, desc: {en: "line style of the zone", "zh-TW": "警示區的線條樣式"}
      position: type: \choice, values: <[inside outside]>, default: \inside, desc: {en: "draw the zone inside or outside the arc", "zh-TW": "警示區畫在弧形的內側或外側"}
      offset: type: \number, default: 4, min: 0, max: 50, step: 0.5, desc: {en: "distance between the zone and the arc ( px )", "zh-TW": "警示區與弧形的距離 ( px )"}
    pin:
      style: type: \choice, values: <[line arrow drop bar none]>, default: \drop, desc: {en: "shape of the needle: line, arrow, drop ( a teardrop with a round tail ), bar ( a short bar across the arc ), or none", "zh-TW": "指針的形狀：line 直線、arrow 箭頭、drop 水滴 ( 尾端是圓的 )、bar 橫跨弧形的短 bar，none 不畫"}
      stroke: type: \color, default: \#3c3c3c, desc: {en: "color of the needle", "zh-TW": "指針的顏色"}
      strokeWidth: type: \number, default: 7, desc: {en: "thickness of the needle ( px )", "zh-TW": "指針的粗細 ( px )"}
      length: type: \number, default: 0.9, step: 0.01, max: 1, min: 0, desc: {en: "length of the needle, measured inward from the outer edge, as a share of the radius ( 0 to 1 ); 1 reaches the center. bar ignores it", "zh-TW": "指針從外緣往內的長度，佔半徑的比例 ( 0 到 1 )；1 會到圓心。bar 不受影響"}
      hub:
        show: type: \boolean, default: true, desc: {en: "draw a round cap at the center, like a car dashboard", "zh-TW": "在圓心畫一個圓蓋，像汽車儀表"}
        size: type: \number, default: 0.08, min: 0, max: 0.5, step: 0.01, desc: {en: "radius of the cap as a share of the gauge radius", "zh-TW": "圓蓋的半徑，佔儀表半徑的比例"}
        # 預設 transparent 代表跟指針同色: 空字串在編輯器的顏色元件會被換成調色盤的第一色
        color: type: \color, default: \transparent, desc: {en: "color of the cap; transparent ( the default ) uses the needle color", "zh-TW": "圓蓋的顏色；transparent ( 預設 ) 時用指針的顏色"}
  # 段落 ( tab ) 的說明, key 是段落的路徑. preset 的段落由 chart.utils.config.tabinfo 掛上來, 共用的 common 由核心補
  tabinfo: Object.fromEntries(Object.entries(chart.utils.config.tabinfo({legend: \legend})).filter(([k]) -> !/^legend\/(sort|subset)/.test k)) <<<
    legend: desc: {en: "names of the color bands; shown when band names are set", "zh-TW": "色塊的名稱；有設定色塊名稱時才顯示"}
    text: desc: {en: "position and size of the number and its unit", "zh-TW": "數字與單位的位置與大小"}
    wedge: desc: {en: "opening angle, thickness and rounded ends of the gauge arc", "zh-TW": "儀表弧形的張開角度、粗細與圓角"}
    range: desc: {en: "the scale of the gauge: the values at both ends, and where the fill starts", "zh-TW": "儀表的刻度範圍：兩端代表的數值，以及填色的起點"}
    band: desc: {en: "colored sections of the arc, e.g. green, yellow and red zones, and their names", "zh-TW": "弧形上的分色區段，例如綠、黃、紅區，以及它們的名稱"}
    tick: desc: {en: "tick marks and value labels along the arc", "zh-TW": "沿著弧形的刻度線與數值標籤"}
    "tick/major": desc: {en: "the larger ticks that carry labels", "zh-TW": "有標籤的大刻度"}
    "tick/minor": desc: {en: "the smaller ticks between the major ones", "zh-TW": "大刻度之間的小刻度"}
    "tick/label": desc: {en: "values written at the major ticks, with format and unit", "zh-TW": "寫在大刻度旁的數值，以及格式與單位"}
    zone: desc: {en: "a thin extra arc marking a range, like the red zone of a tachometer", "zh-TW": "標出一段範圍的細弧，像轉速表的紅區"}
    pin: desc: {en: "look of the needle pointing at the value", "zh-TW": "指向數值的指針外觀"}
    "pin/hub": desc: {en: "the round cap at the center", "zh-TW": "圓心的圓蓋"}
  dimension:
    value: {type: \R, name: "value"}
    # optional: 自動綁定找不到合適的欄位時不硬綁, 沒綁時用 range.min / range.max, 沒有單位
    min: {type: \R, name: "min", optional: true}
    max: {type: \R, name: "max", optional: true}
    unit: {type: \N, name: "unit", optional: true}
  init: ->
    @tint = tint = new chart.utils.tint!
    @arc = shape.arc!
    @n = Object.fromEntries <[view number unit]>.map ~> [it, @layout.get-node(it)]
    @g = Object.fromEntries <[view number unit legend]>.map ~> [it, @layout.get-group(it)]
    # 由下往上疊: 色塊, 警示區, 刻度, 刻度標籤, 指針. 全部放在 root 裡, root 平移到圓心
    @g.root = @g.view.appendChild document.createElementNS(svgns, \g)
    <[band zone tick label pin]>.map ~> @g[it] = @g.root.appendChild document.createElementNS(svgns, \g)
    @v = number: 0, unit: '', run: 0
    @band-color = {}
    self = @
    @legend = new chart.utils.legend do
      layout: @layout
      name: 'legend'
      root: @root
      # shape 以圖例的色塊節點為 this 呼叫
      shape: (d) -> @setAttribute \fill, (self.band-color[d.key] or \#ccc)
      cfg: selectable: false

  parse: ->

  resize: ->
    cfg = @cfg
    @scale = s = @local.scale!
    @bands = @local.bands s
    @legend.data(if cfg.band.mode == \none => [] else @bands.filter(-> it.name).map -> {text: it.name, key: it.key})
    @legend.config({} <<< cfg.legend <<< {selectable: false, actions: false, sort: {mode: \none}})
    @legend.update!
    lc = @root.querySelector('.pdl-layout').classList
    lc.toggle \legend-bottom, (cfg.legend.position == \bottom)
    # 沒有圖例時拿掉 view 與圖例之間的 gap, 不然圖會偏一邊
    lc.toggle \no-legend, !@legend.enabled!
    @layout.update false
    rbox = @root.getBoundingClientRect!
    lbox = @layout.get-box \legend
    ln = @layout.get-node(\view).parentNode
    gap = if @legend.enabled! => (parseFloat(getComputedStyle(ln).columnGap) or 0) else 0
    [w, h] = if cfg.legend.position == \bottom => [rbox.width, rbox.height - lbox.height - gap]
    else [rbox.width - lbox.width - gap, rbox.height]
    @layout.get-node \view .style <<< width: "#{w >? 0}px", height: "#{h >? 0}px"
    @layout.update false
    box = @layout.get-box \view
    @ticks = @local.ticks s
    @size-rate = number: cfg.text.number-size, unit: cfg.text.unit-size
    d = @data.0 or {}
    @v <<< do
      number: d.value or 0
      unit: (@binding.value or {}).unit or d.unit or ''
    @n.number
      ..style.fontSize = "#{@size-rate.number}em"
      ..textContent = @v.number
    @n.unit
      ..style.fontSize = "#{@size-rate.unit}em"
      ..textContent = @v.unit
    # 有圓蓋時數字放在圓蓋下方, 版面要先留出文字的高度 ( 沒縮小前的, 縮小後只會更矮 )
    @geo = @local.fit box, (if cfg.text.position == \center => @n.number.getBoundingClientRect!height + @n.unit.getBoundingClientRect!height else 0)

    # 中間的數字: 寬度不超過內圈 ( 半圓以下則是弧形兩端之間 ), 太寬就縮小
    {R, Ri, sweep} = @geo
    fr = Ri >? R * 0.5
    fit-w = (if sweep >= Math.PI => 1.7 * fr else 1.7 * fr * Math.sin(sweep / 2)) <? box.width
    @r = Object.fromEntries <[number unit]>.map ~> [it, (fit-w / (@n[it]getBoundingClientRect!width or 1)) <? 1]
    @n.number.style.fontSize = "#{@size-rate.number * @r.number}em"
    @n.unit.style.fontSize = "#{@size-rate.unit * @r.unit}em"
    # 文字區塊置中在圓心; 弧形底下的空間不夠 ( 例如半圓 ) 就往上移, 底部最低到弧形的底.
    # 有圓蓋時放在圓蓋下方 ( 像汽車儀表 ), 版面已經留好位置 ( 見 fit ), 指針朝上時才不會穿過數字
    th = @n.number.getBoundingClientRect!height + @n.unit.getBoundingClientRect!height
    room = @geo.bottom >? 0
    hr = @geo.hub
    ty = if !hr => @geo.cy - ((th / 2 - room) >? 0)
    else @geo.cy + hr + 4 + th / 2
    @n.number.parentNode.style <<<
      left: "#{box.x}px", width: "#{box.width}px"
      top: "#{box.y}px", height: "#{2 * ty}px"
    @layout.update false

  render: ->
    # 顏色可能是字串、{value}、{h, s, l, a} 或帶標籤的 {hex, tag}: 都轉成 css 顏色再給 tint
    if @cfg? and @cfg.palette => @tint.set(@cfg.palette.colors.map -> if it and typeof(it) == \object and !(it.value?) => ldcolor.web(it) else (it and it.value) or it)
    cfg = @cfg
    c0 = @tint.get(0)
    # 沒填到的部分 ( 底軌 ) 用 band.empty
    empty = cfg.band.empty or \#e8e8e8
    {R, Ri, sweep, ang, outside, tl, cx, cy} = geo = @geo
    {pos, base} = @scale
    d = @data.0 or {}
    if !(@{}percent.old?) => @percent.old = 0
    if @percent.running-pin? =>
      @percent.old = @percent.running-pin
      delete @percent.running-pin
    @percent.cur = cur = pos(d.value or 0)
    # 數字從目前顯示的值 ( 可能是補間到一半 ) 補到新值
    @v.from = @v.run
    @arc.innerRadius(Ri).outerRadius(R).cornerRadius((cfg.wedge.round or 0) * (R - Ri) / 2)
    @g.root.setAttribute \transform, "translate(#{cx},#{cy})"

    # 比核心基準 ( 350, 等於整段轉場 ) 短: 在轉場內較早到位, 剩下的時間停在目標值上
    tween = (n, attrs) ~> @anim.tween n, attrs, {duration: 200}
    one = (root, tag, cls, data, key) ->
      j = join {root, tag, cls, data, key}
      j.exit.map -> it.remove!
      j
    # 補間函式拿到的 t 已經套過一次 ease, 這裡再套一次 ( 同 d3 版 )
    at = (t) ~> (@percent.cur - @percent.old) * ease.cubic-in-out(t) + @percent.old
    # 數字用同一個 t 與 ease, 指針到位時數字剛好到位
    num-at = (t) ~> (@v.number - @v.from) * ease.cubic-in-out(t) + @v.from
    # 色塊間隔 ( 角度 ) 換成位置, 每邊各留一半
    gp = ((cfg.band.gap or 0) * Math.PI / 180) / sweep / 2
    # 每一片: span(p) 回傳 [from, to] ( 弧上位置 ), p 是補間中的數值位置
    rest = (c) -> [
      * key: \rest-lo, color: c, span: (p) -> [0, p <? base]
      * key: \rest-hi, color: c, span: (p) -> [p >? base, 1]
    ]
    # 底軌: 沒填到的兩段, 各往填色底下多伸 ov, 圓角藏在填色下面才不會在填色的尾端斷開 ( curved bar ).
    # 不整條墊在填色底下, 不然填滿時填色邊緣的反鋸齒會透出底軌的灰 ( 例如半圓 + 圓角右端 )
    cr = (cfg.wedge.round or 0) * (R - Ri) / 2
    ov = if cr => 1.5 * cr / (Ri >? R * 0.3) / sweep else 0
    track = (c) -> [
      * key: \track-lo, color: c, span: (p) -> if (lo = p <? base) <= 0 => [0, 0] else [0, lo + ov <? 1]
      * key: \track-hi, color: c, span: (p) -> if (hi = p >? base) >= 1 => [1, 1] else [hi - ov >? 0, 1]
    ]
    # 色塊扣掉兩側的間隔 ( 弧的兩端不扣 )
    inset = (b) -> [b.from + (if b.from > 0 => gp else 0), b.to - (if b.to < 1 => gp else 0)]
    pieces = switch cfg.band.mode
    | \track => @bands.map (b) -> {key: b.key, color: b.color, span: -> inset b}
    | \fill =>
      rest(empty) ++ @bands.map (b) -> do
        key: b.key, color: b.color
        span: (p) -> [f, t] = inset b; [f >? (p <? base), t <? (p >? base)]
    | \value =>
      vb = @bands.find(-> cur >= it.from and cur <= it.to) or @bands.0
      track(empty) ++ [{key: \fill, color: (if vb => vb.color else c0), span: (p) -> [p <? base, p >? base]}]
    | otherwise => track(empty) ++ [{key: \fill, color: c0, span: (p) -> [p <? base, p >? base]}]

    wj = one @g.band, \path, \wedge, pieces, (d) -> d.key
    wj.nodes.map (n) ~>
      pc = n.__data__
      tween n, do
        d: (t) ~>
          [a, b] = pc.span at(t)
          if b < a => b = a
          @arc.startAngle(ang a).endAngle(ang b)
          @arc!
        fill: pc.color

    # 警示區: 一條沿著弧的線, 點點 / 虛線用 dasharray
    zj = one @g.zone, \path, \zone, (if geo.zone => [0] else [])
    zj.nodes.map (n) ->
      {z0, z1, r} = geo.zone
      [a0, a1] = [ang(z0), ang(z1)]
      [x0, y0] = polar a0, r
      [x1, y1] = polar a1, r
      w = cfg.zone.width
      n.setAttribute \d, "M#x0 #{y0}A#r #r 0 #{if a1 - a0 > Math.PI => 1 else 0} 1 #x1 #y1"
      n.setAttribute \fill, \none
      n.setAttribute \stroke, cfg.zone.color
      n.setAttribute \stroke-width, w
      n.setAttribute \stroke-linecap, (if cfg.zone.style == \dotted => \round else \butt)
      n.setAttribute \stroke-dasharray, switch cfg.zone.style
      | \dotted => "0 #{w * 2}"
      | \dashed => "#{w * 2} #{w * 1.5}"
      | otherwise => ''

    # 刻度線: 大小刻度各一條 path
    tk = @ticks
    r0 = geo.tbase
    dir = if outside => 1 else -1
    tick-path = (list, len) ->
      list.map (k) ->
        [x1, y1] = polar(ang(k.pos), r0)
        [x2, y2] = polar(ang(k.pos), r0 + dir * len)
        "M#{x1} #{y1}L#{x2} #{y2}"
      .join ''
    tj = one @g.tick, \path, \tick, (if tk.length => <[major minor]> else []), (d) -> d
    tj.nodes.map (n) ~>
      c = cfg.tick[n.__data__]
      n.setAttribute \d, tick-path(tk.filter(-> it.major == (n.__data__ == \major)), c.length)
      n.setAttribute \stroke, cfg.tick.color
      n.setAttribute \stroke-width, c.width
      n.setAttribute \fill, \none
    lj = one @g.label, \text, \tick-label, geo.labels
    lj.nodes.map (n) ->
      l = n.__data__
      n.setAttribute \x, l.xy.0
      n.setAttribute \y, l.xy.1
      n.setAttribute \font-size, cfg.tick.label.size
      n.setAttribute \text-anchor, \middle
      n.setAttribute \dominant-baseline, \central
      n.setAttribute \fill, \currentColor
      n.textContent = l.text

    # 指針: 以朝正上方畫好, 再依數值旋轉. 不同樣式的形狀見 pin-shape
    ps = cfg.pin.style or \line
    shape-d = @local.pin-shape geo
    pj = one @g.pin, \path, \pin, (if ps == \none => [] else [0])
    pj.enter.map ~> it.setAttribute \transform, "rotate(#{deg ang(cur)})"
    filled = ps in <[arrow drop]>
    pj.nodes.map (n) ~>
      n.setAttribute \stroke-linecap, (if ps == \bar => \butt else \round)
      tween n, do
        d: shape-d
        fill: if filled => cfg.pin.stroke else \none
        stroke: if filled => \none else cfg.pin.stroke
        "stroke-width": if filled => 0 else cfg.pin.strokeWidth
    # 旋轉另外補間, 指針不畫 ( none ) 時也要推進 running-pin 跟數字 ( 中間的與指針旁的 )
    @g.pin.setAttribute \data-p, cur
    tween @g.pin, do
      "data-p": (t) ~>
        @percent.running-pin = p = at t
        @v.run = num-at t
        pj.nodes.map -> it.setAttribute \transform, "rotate(#{deg ang(p)})"
        @local.pin-label p
        if (n = @g.number.querySelector \text) => n.textContent = Math.round(@v.run)
        p
    hj = one @g.pin, \circle, \hub, (if geo.hub => [0] else [])
    hj.nodes.map (n) ->
      n.setAttribute \r, geo.hub
      hc = cfg.pin.hub.color
      n.setAttribute \fill, (if !hc or hc == \transparent => cfg.pin.stroke else hc)
    lj = one @g.pin, \text, \pin-label, (if cfg.text.position == \pin => [0] else [])
    lj.nodes.map (n) ->
      n.setAttribute \font-size, cfg.text.pin-size
      n.setAttribute \text-anchor, \middle
      n.setAttribute \dominant-baseline, \central
      n.setAttribute \fill, \currentColor
    @local.pin-label @percent.old

    tn = one(@g.number, \text, null, [0]).nodes.0
    tu = one(@g.unit, \text, null, [0]).nodes.0
    tn
      ..setAttribute \font-size, "#{@size-rate.number * @r.number}em"
      ..setAttribute \font-weight, 600
      ..setAttribute \dominant-baseline, \hanging
      ..textContent = Math.round(@v.run)
    tu
      ..setAttribute \font-size, "#{@size-rate.unit * @r.unit}em"
      ..textContent = @v.unit
      ..setAttribute \dominant-baseline, \hanging
    [tn, tu].map -> it.style.display = if cfg.text.position == \center => '' else \none
    @legend.render!

  # 這張圖自己的工具方法. `local` 是核心保留給圖表的位置, 建構時會綁到實例上, 呼叫端寫 `@local.xxx()`
  local:

    # 數值範圍 [min, max] 與 baseline, 以及數值 -> 弧上位置 ( 0 ~ 1 ) 的轉換
    scale: ->
      d = @data.0 or {}
      rg = @cfg.range or {}
      min = num(d.min) ? num(rg.min) ? 0
      max = if (m = num(d.max))? and m > min => m
      else if (m = num(rg.max))? and m > min => m
      else min + 100
      pos = (v) -> clamp (v - min) / (max - min), 0, 1
      {min, max, pos, base: pos(num(rg.baseline) ? 0)}

    # 色塊: [{key, from, to, color, name}], from / to 是弧上位置
    bands: ({min, max, pos}) ->
      b = @cfg.band
      stops = (b.stops or '').split(/[,，、;\s]+/).filter(-> it).map (t) ->
        v = parseFloat t
        if isNaN(v) => return null
        if /%$/.test(t) => v / 100 else (v - min) / (max - min)
      stops = stops.filter(-> it? and it > 0 and it < 1).sort (a, b) -> a - b
      edges = [0] ++ stops ++ [1]
      # 色盤元件 ( 編輯器裡挑的 ) 給的顏色是 {h, s, l, a} 物件, 寫在設定裡的是字串或 {value}: 都轉成 css 顏色
      web = (c) -> if c and typeof(c) == \object and !(c.value?) => ldcolor.web(c) else (c and c.value) or c
      pal = if b.custom => b.palette else @cfg.palette
      raw = ((pal or {}).colors or []).filter(-> it and web it)
      colors = raw.map(web)
      if !colors.length => colors = <[#4caf50 #f2c94c #e5534b]>
      # 語意標籤 ( ldpalettepicker 的顏色可帶 tag: 陣列或逗號分隔的字串, 同 @plotdb/chart 的 tint: 空白不拆 ): 第 i 個色塊用帶有 tags[i] 的顏色
      tag-of = (c) ->
        t = if c and typeof(c) == \object => c.tag else null
        (if Array.isArray(t) => t else if typeof(t) == \string => t.split(/[,，、]/) else []).map(-> "#it".trim!toLowerCase!).filter(-> it)
      tags = (b.tags or '').split(/[,，、\n]+/).map(-> it.trim!toLowerCase!)
      by-tag = (i) -> if tags[i] and (c = raw.find(-> tags[i] in tag-of(it))) => web(c) else null
      names = (b.names or '').split(/[,，、\n]+/).map(-> it.trim!)
      @band-color = {}
      [0 til edges.length - 1].map (i) ~>
        key = "b#i"
        @band-color[key] = color = by-tag(i) or colors[i % colors.length]
        {key, from: edges[i], to: edges[i + 1], color, name: names[i] or ''}

    # 警示區的起訖 ( 弧上位置 ), 寫法同 band.stops
    zone-range: ->
      {min, max} = @scale
      vs = (@cfg.zone.range or '').split(/[,，、;\s]+/).filter(-> it).map (t) ->
        v = parseFloat t
        if isNaN(v) => null else if /%$/.test(t) => v / 100 else (v - min) / (max - min)
      vs = vs.filter(-> it?).map(-> clamp it, 0, 1)
      if vs.length < 2 => return null
      [z0, z1] = if vs.0 <= vs.1 => vs.slice(0, 2) else [vs.1, vs.0]
      if z1 <= z0 => null else {z0, z1}

    # 刻度: [{pos, major, text}]. 整圈時最後一個刻度跟第一個重疊, 拿掉
    ticks: ({min, max}) ->
      t = @cfg.tick
      if !t.show => return []
      mc = Math.round(t.major.count) >? 1
      sc = Math.round(t.minor.count) >? 1
      full = @cfg.wedge.angle >= 359.5
      fmt = if t.label.format => chart.utils.format.from t.label.format else (v) -> "#{+v.toFixed(6)}"
      ret = []
      for i from 0 to mc
        if full and i == mc => break
        v = min + (max - min) * i / mc
        unit = if t.label.unit and (t.label.unit-at == \all or i == 0 or i == mc or (full and i == mc - 1)) => t.label.unit else ''
        ret.push {pos: i / mc, major: true, text: "#{fmt v}#unit"}
        if i < mc => for j from 1 til sc => ret.push {pos: (i + j / sc) / mc, major: false}
      ret

    # 指針的形狀 ( 朝正上方, 圓心在原點 ). r1 是尖端, r0 是尾端
    pin-shape: ({R, Ri}) ->
      p = @cfg.pin
      w = p.strokeWidth or 0
      r1 = R
      r0 = R * (1 - clamp(p.length ? 0.33, 0, 1))
      switch p.style
      | \bar =>
        # 橫跨弧形, 兩端各多出一點
        e = w * 0.3 >? 2
        "M0 #{-(R + e)}L0 #{-(Ri - e)}"
      | \arrow =>
        # 有圓角時弧的外緣在色塊兩端是圓的, 尖端往內收一點, 指在色塊間隔或端點時才不會凸出弧外
        r1 = R - 0.6 * (@cfg.wedge.round or 0) * (R - Ri) / 2
        hl = (w * 2) <? (r1 - r0) * 0.6
        [hw, sw, rh] = [w, w * 0.3, r1 - hl]
        "M0 #{-r1}L#hw #{-rh}L#sw #{-rh}L#sw #{-r0}L#{-sw} #{-r0}L#{-sw} #{-rh}L#{-hw} #{-rh}Z"
      | \drop =>
        # 尾端是半徑 b 的圓, 從尖端畫切線到圓上
        b = w
        l = (r1 - r0) >? b * 1.2
        r1 = r0 + l
        c = Math.acos(b / l)
        [px, py] = [b * Math.sin(c), -r0 - b * Math.cos(c)]
        "M0 #{-r1}L#px #{py}A#b #b 0 1 1 #{-px} #{py}Z"
      | otherwise => "M0 #{-r1}L0 #{-r0}"

    # 指針旁的數字: 放在指針尾端再往圓心一點 ( bar 則是弧形內側 ), 文字保持水平
    pin-label: (p) ->
      if !(n = @g.pin.querySelector \.pin-label) => return
      n.textContent = "#{Math.round(@v.run)}#{@v.unit}"
      {R, Ri, ang} = @geo
      a = ang p
      pl = @cfg.pin
      r = if pl.style in <[bar none]> => Ri
      else if pl.style == \drop => R * (1 - clamp(pl.length ? 0.33, 0, 1)) - (pl.strokeWidth or 0)
      else R * (1 - clamp(pl.length ? 0.33, 0, 1))
      bb = {width: n.getComputedTextLength! or 0, height: @cfg.text.pin-size or 14}
      half = (Math.abs(Math.sin a) * bb.width + Math.abs(Math.cos a) * bb.height) / 2
      [x, y] = polar a, (r - 4 - half) >? 0
      n.setAttribute \x, x
      n.setAttribute \y, y

    # 依可用空間決定半徑與圓心. 外框包含弧形、圓心 ( 放數字 )、刻度與標籤, 用二分法找放得下的最大半徑
    # th: 圓蓋下方要留給數字的高度
    fit: (box, th = 0) ->
      cfg = @cfg
      sweep = (clamp(cfg.wedge.angle or 270, 30, 360)) * Math.PI / 180
      pct = clamp(cfg.wedge.percent ? 0.7, 0, 0.99)
      t = cfg.tick
      outside = t.position != \inside
      tl = if @ticks.length => (t.major.length >? t.minor.length) else 0
      gap = 4
      size = t.label.size or 12
      # 標籤寬度: 用一個暫時的 text 量
      probe = @g.label.appendChild document.createElementNS(svgns, \text)
      probe.setAttribute \font-size, size
      labels = if t.label.show => @ticks.filter(-> it.major) else []
      labels.map ->
        probe.textContent = it.text
        it.w = probe.getComputedTextLength! or (it.text.length * size * 0.6)
        it.h = size
      probe.remove!
      ang = (p) -> -sweep / 2 + sweep * p
      pad = ((cfg.pin.strokeWidth or 0) / 2) >? 2
      # 警示區佔掉的寬度: 跟刻度同一側時, 刻度往外 ( 內 ) 讓出位置
      z = cfg.zone
      zr = if z.show => @local.zone-range! else null
      zw = if zr => (z.offset or 0) + (z.width or 0) else 0
      zout = zr and z.position == \outside
      tbase = (R) -> if outside => R + (if zout => zw else 0) else R * pct - (if zr and !zout => zw else 0)
      # 不畫指針時圓蓋也不畫, 只剩一個圓點很怪
      hub = if cfg.pin.hub.show and cfg.pin.style != \none => (cfg.pin.hub.size or 0) else 0
      # 標籤中心到圓心的距離: 刻度外 ( 或內 ) 再留 gap, 加上標籤在徑向的半寬
      lr = (l, R) ->
        a = ang l.pos
        half = (Math.abs(Math.sin a) * l.w + Math.abs(Math.cos a) * l.h) / 2
        if outside => tbase(R) + tl + gap + half else tbase(R) - tl - gap - half
      bbox = (R) ->
        pts = [[0, 0], [0, hub * R], [-hub * R, 0], [hub * R, 0]]
        if hub and th => pts.push [0, hub * R + 4 + th]
        ro = (if outside => tbase(R) + tl else R) >? (if zout => R + zw else R)
        as = [-sweep / 2, sweep / 2] ++ [-Math.PI, -Math.PI / 2, 0, Math.PI / 2, Math.PI].filter(-> it > -sweep / 2 and it < sweep / 2)
        as.map -> pts.push polar(it, ro)
        [-sweep / 2, sweep / 2].map -> pts.push polar(it, R * pct)
        labels.map (l) ->
          [x, y] = polar(ang(l.pos), lr(l, R))
          pts.push [x - l.w / 2, y - l.h / 2], [x + l.w / 2, y + l.h / 2]
        xs = pts.map (.0)
        ys = pts.map (.1)
        [Math.min.apply(Math, xs) - pad, Math.min.apply(Math, ys) - pad, Math.max.apply(Math, xs) + pad, Math.max.apply(Math, ys) + pad]
      fits = (R) -> [x0, y0, x1, y1] = bbox(R); (x1 - x0) <= box.width and (y1 - y0) <= box.height
      [lo, hi] = [1, (box.width >? box.height) >? 1]
      for i from 0 til 30
        m = (lo + hi) / 2
        if fits(m) => lo = m else hi = m
      R = lo
      [x0, y0, x1, y1] = bbox R
      labels.map (l) -> l.xy = polar(ang(l.pos), lr(l, R))
      {
        R, Ri: R * pct, sweep, ang, outside, tl, labels
        tbase: tbase R
        hub: hub * R
        zone: if !zr => null else zr <<< r: (if zout => R + (z.offset or 0) + z.width / 2 else R * pct - (z.offset or 0) - z.width / 2)
        cx: box.width / 2 - (x0 + x1) / 2
        cy: box.height / 2 - (y0 + y1) / 2
        # 弧形 ( 不含標籤 ) 在圓心下方延伸多遠, 用來擺中間的數字
        bottom: R * (if sweep / 2 > Math.PI / 2 => -Math.cos(sweep / 2) else 0)
      }
