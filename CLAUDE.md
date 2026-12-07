# Princeton Theme Boolean Ops Graphic

This is a Princeton themed Venn-diagram graphic:
Boolean functions of x = Tiger (left circle A) and y = Nassau Hall (right
circle B). See README.md for running it and what the outputs are. 

## Design of make.sh

Plain bash + ImageMagick 7 (`magick`), no Python or other packages. Every step
writes a panel-sized grayscale PNG to a temp dir; the panel is the unit that
everything is built from, and a grid then tiles panels.

* Layers (white = true / light), all `PW x PH`:
  - `A.png`, `B.png`: circle masks (`circle_mask`).
  - `P.png`: picture layer, tiger centered on A and Nassau on B, merged with
    `darken` so it is dark wherever either drawing is dark (`place`).
  - `R.png`: region mask for one function (`region`), built from A and B with
    compose ops: lighten = OR, darken = AND, difference = XOR, plus `-negate`
    for NOR/NAND/XNOR/NOT.
* Panel (`panel`): `darken(R, P)` gives white exactly where the function is
  true and the picture is light; `+level-colors black,ORANGE` maps that to
  orange, everything else black. Then `decorate` adds white circle outlines
  and the title.
* `decorate` builds the shared magick args (outlines + title) into the global
  array `DECOR`, so every panel, including the decoder, draws them the same way.
* Decoder (`decoder`): `P` inverted to faint gray on black, plus the
  outlines, the title and the labels 00 / 10 / 11 / 01, each centered in its
  region at the height of the circle centers.
* `grid OUT op...`: tiles panels 2 per row with white gutters; `DECODER` is a
  pseudo-op for the decoder panel. The last lines of the script choose which
  panels go in each output and in what order.

## Layout

* All sizes are variables at the top. The panel size comes from a 1080 px
  wide, 2x3 grid; the 2x3 image is 1080x1079 because 3 panels plus gutters
  can't fill 1080 exactly. Adam decided not to pad it.
* The circle center `CY` is computed, not set: it measures the rendered title
  (descenders included) so the gap above the circles equals the gap below.
* Pictures are sized and nudged (`TIGER_DY`, `NASSAU_DY`) so the tiger's ears
  stick out above its circle and the building's base corners stick out below.
* Titles are black on orange-background panels (`DARK_TEXT`), white otherwise.

## Gotchas

* ImageMagick 7 gives drawn canvases an alpha channel; without `-alpha off`,
  `difference`/`-negate` produce transparency instead of black and the
  XOR/NOR/NAND/XNOR panels come out wrong.
* `-compose` persists through later operators in the same command; reset with
  `-compose over` before drawing.
* Fonts must be given as a file path: ImageMagick here can't select a face
  inside a `.ttc` (e.g. Avenir Next Regular), so the font is Trebuchet MS.

## Checking

After changes, check every panel's four regions against the truth table
(00 01 10 11): AND 0001, OR 0111, XOR 0110, NAND 1110, NOR 1000, XNOR 1001,
NOT Tiger 1100. One way is to sample a small patch of the output in each
region (outside both, Nassau only, Tiger only, the overlap) and test for
orange.

`outputs/` is checked in so the README can show the images: after changing
`make.sh`, rerun it and commit the regenerated PNGs with the change.
