# Change Logs

## v0.1.0

new features come with their own defaults, so charts that follow the latest version ( e.g. saved by the GPT plugin ) look different;
charts pinned to `~0.0.x` stay on 0.0.x.

 - `wedge.angle`: opening angle of the arc ( 30 to 360 degrees, default 270 ); size and position adapt to it
 - `range.min` ( or the new `min` binding ), can be negative; `range.baseline`: the fill grows from this value ( default 0 )
 - `band`: colored sections of the arc
   - `mode`: `track` ( default ) colors the whole arc by band, `fill` colors only the filled part,
     `value` fills with the color of the band the value is in, `none` is the old look
   - `stops` ( values, or shares of the range with `%` ), `palette`, `gap` between bands, `empty` color of the unfilled part
   - `names`: shown in a legend ( `legend` preset; selection / crossfilter / sort options removed )
 - `tick`: major / minor ticks and labels, outside or inside the arc, with `format` and `unit` ( on the ends or on every label )
 - `wedge.round`: rounded ends of the arc and of each band; with a thin arc it gives a curved bar look.
   in `none` / `value` modes the unfilled part is now one track under the fill, so rounded ends don't break
 - `pin.style`: `line` ( default, the old needle ), `arrow`, `drop` ( teardrop ), `bar` ( a short bar across the arc ), `none`
 - `pin.hub`: a round cap at the center ( size, color ); the number moves below it when there is room, otherwise above
 - `zone`: a thin extra arc marking a range ( e.g. a red zone ), inside or outside the arc, dotted / dashed / solid
 - `text.position`: `center`, `pin` ( next to the needle, moving with it; size by `text.pin-size` ), or `none`
 - the number in the middle is centered on the arc's center and fits inside the inner radius; for a half circle it moves above the center
 - specify the `@makechart/base` version in `extend` ( `^0.2.2` ), instead of always loading the latest base ( main )
 - add test cases for the above

## v0.0.6

 - add `tabinfo`: descriptions ( en / zh-TW ) of the config sections, shown on the section tabs in the makechart style panel ( needs @plotdb/chart >= 3.17.0 )

## v0.0.5

 - add `desc` ( en / zh-TW ) to the config items, shown under the label in the makechart style panel

## v0.0.4

 - fix bug: without a `max` binding ( or with an empty cell ), the maximum was taken as 1, so any value above 1
   showed a full gauge. it now falls back to the new `range.max` config ( default 100 )
 - add test cases for a missing `max`


## v0.0.3

 - extend the lite base ( `@makechart/base` `lite/index.html`, no d3 ): needs `@makechart/base` >= 0.2.0
   and `@plotdb/chart` >= 3.7.0.
   transitions run on `chart.anim`, so animation can be recorded frame by frame ( `anim.manual` / `step` )
 - add test cases ( `test/index.ls`, run with `npm test` via `@makechart/viewer` )


## v0.0.2

 - fix bug: typo `citcle` appended one more circle on every render
 - explicitly extend `@makechart/base` `d3/index.html`, since it still needs d3
 - add test cases ( `test/index.ls`, run with `npm test` via `@makechart/viewer` )


## v0.0.1

init release
