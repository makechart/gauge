# Change Logs

## v0.4.1

 - the number ( in the center and next to the pin ) moves with the pin in the same tween, so it reaches the value when the pin does.
   It used to move 10 % closer each frame: slower, never quite there, and half as fast at 30 fps ( recording ) as at 60 fps
 - pin, bands and number move faster ( tween 200 instead of 350, scaled by the transition length like before ),
   so they settle earlier and stay on the value for the rest of the transition
 - fix: the label next to the pin was placed using the width of the number not yet reached

## v0.4.0

 - add `samples( o )` and take `{lng, idx}` in `sample( o )` ( @plotdb/chart 3.21 ): three samples, `default` ( 72 % ),
   `diverging` ( -38 in -100 to 100, filled from 0 ) and `bands` ( green / yellow / red bands with names in the legend ).
   Sample labels and band names are in English and Traditional Chinese, falling back to English
 - `sample()` without options still returns the 72 % sample with no `cfg`, so older hosts see no change
 - upgrade @plotdb/chart to 3.21.1 in package-lock.json ( for tests, via @makechart/viewer )

## v0.3.1

 - add `band.tags`: palette color tags for the bands, separated by commas ( e.g. `good, warn, bad` ). A band uses the palette color
   carrying its tag ( colors can have tags in ldpalettepicker, `{hex, tag: [...]}` ), or the palette color in its order when none has it
 - the default palette tags its green / yellow / red as `good` / `warn` / `bad`
 - the `classic` style uses `band.tags` instead of `band.custom`, so its bands change with the palette ( and keep green / yellow / red
   when the palette has those tags ). Charts saved with the old `classic` keep `band.custom` and their colors
 - fix: the fill color was wrong when palette colors were `{hex}` objects

## v0.3.0

bands follow the palette by default, so charts that follow the latest version and use bands ( `band.mode` other than `none` ) may change color;
charts pinned to `~0.2.x` stay on 0.2.x.

 - add `band.custom` ( default off ): when off the bands use the palette, so they change with the palette and the dashboard theme;
   when on they use `band.palette` as before. `band.palette` has `enabledBy: 'band.custom'`, so editors can gray it out while it has no effect
 - the `classic` and `speedometer` styles turn `band.custom` on and keep their own band colors; `segments` follows the palette
 - fix: bands were drawn black when `band.palette` was picked in the editor's palette picker ( colors given as `{h, s, l, a}` objects )

## v0.2.0

new default look, so charts that follow the latest version look different; charts pinned to `~0.1.x` stay on 0.1.x.

 - new defaults: a single fill color ( `band.mode` `none` ) on a light gray track, rounded ends ( `wedge.round` 1 ), 240 degree arc,
   dark gray teardrop needle with a center cap, bigger bold number with a visible unit, fewer minor ticks.
   the old red / yellow / green look is the `classic` style
 - default palette starts with blue, instead of the palette widget's first ( red ) color
 - add `styles`: style presets for quick style picking ( `default`, `classic`, `ring`, `half`, `speedometer`, `segments` ).
   each is `{id, name: {en, zh-TW}, config}`, and `config` only has what differs from the defaults
 - `sample` is fixed ( 72 % ) instead of random
 - `min`, `max` and `unit` dimensions are `optional`: auto binding leaves them unbound when no column fits,
   and the chart falls back to `range.min` / `range.max` and no unit
 - with a center cap, the number always goes below it, and the layout leaves room for it, so the needle doesn't cross the number
 - the cap is hidden when the needle style is `none`
 - fix: in `none` mode the unfilled part used the palette's second color instead of `band.empty`
 - fix: a gray edge showed around a full fill with rounded ends ( e.g. the right end of a half circle in `value` mode );
   the track no longer lies under the whole fill
 - fix: an arrow needle stuck out of the arc at rounded band ends / gaps
 - fix: the cap color didn't match the needle in the editor ( the color widget turned the empty default into its first color );
   `pin.hub.color` now defaults to `transparent`, which follows the needle color
 - add test cases for each style and the fixes above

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
