# Tiger AND Nassau

Venn-diagram pictures of the two-input Boolean functions, in Princeton black
and orange, with x = Tiger (left circle) and y = Nassau Hall (right circle).

Inspired by IFL Science's Halloween graphic "Trick OR Treat":
https://www.instagram.com/iflscience/p/DBzmzM8TaV9

![Tiger AND/NAND/OR/NOR/XOR/XNOR Nassau](outputs/tiger-nassau.png)

![Input regions key and NOT Tiger](outputs/regions-not.png)

## Run

Needs ImageMagick 7 (`brew install imagemagick`). From this folder:

```bash
./make.sh
```

This reads `inputs/tiger.jpg` and `inputs/nassau.jpg` and writes the following
(`outputs/` is created if needed). The outputs are checked in so this README
can show them: after changing `make.sh`, rerun it and commit the new images.

* `outputs/tiger-nassau.png`: six panels in a 2x3 grid, each row an
  operation and its negation:

  | | |
  |---|---|
  | AND | NAND |
  | OR | NOR |
  | XOR | XNOR |

* `outputs/regions-not.png`: two panels side by side:
  - Input Regions: a key that labels the four regions by their input bits xy:
    00 (outside both), 10 (Tiger only), 11 (both), 01 (Nassau only).
  - NOT Tiger.

Optional arguments give other output paths:
`./make.sh [tiger-nassau.png] [regions-not.png]`.

## How it works

Each panel combines two layers:

* A region mask: the panel's Boolean function applied to the two circle
  masks (e.g. AND = darker of the two, XOR = their difference, NAND = AND
  inverted).
* A picture layer: the tiger line art centered on the left circle and Nassau
  Hall on the right one.

A pixel is orange where the function is true and the picture is light, and
black everywhere else. So the drawings appear as black lines on orange in the
true regions and disappear into black in the false ones, as in the original.

Layout, colors, font, picture sizes and offsets are variables at the top of
`make.sh`. The panel order is the list passed to `grid` at the end.
