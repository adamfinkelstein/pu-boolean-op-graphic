#!/bin/bash
# Build "Tiger AND/NAND/OR/NOR/XOR/XNOR Nassau" Venn-diagram graphic (2x3), plus
# a 2x1 companion: the input-regions decoder and NOT Tiger (regions-not.png).
# Reads inputs/{tiger,nassau}.jpg; writes outputs/.
#
# Rule (same as the jack-o-lantern original): each panel has a region mask R
# (the boolean op applied to circle masks A and B) and a picture layer P
# (black line art: tiger centered on circle A, Nassau Hall on circle B).
#   pixel = ORANGE  if R is true and P is light
#           BLACK   otherwise
# so the picture shows as black cut-outs in orange wherever R is true and
# vanishes into the black wherever R is false.
#
# The decoder panel shows faint pictures with regions labeled 00/01/10/11.
#
# Usage: ./make.sh [out.png] [regions-not.png]     (needs ImageMagick 7: `magick`)
set -euo pipefail
cd "$(dirname "$0")"

OUT=${1:-outputs/tiger-nassau.png}
REGIONS_NOT_OUT=${2:-outputs/regions-not.png}
mkdir -p "$(dirname "$OUT")" "$(dirname "$REGIONS_NOT_OUT")"
ORANGE="#F58025"           # Princeton orange (alt: #E77500)
FONT="/System/Library/Fonts/Supplemental/Trebuchet MS.ttf"

# --- layout (pixels) ---
SIZE=1080; GUT=10                       # canvas width, white gutter between panels
PW=$(( (SIZE - GUT) / 2 ))              # panel width
PH=$(( (SIZE - 2*GUT) / 3 ))            # panel height (3 rows would make a square)
R=118                                   # circle radius
DX=78                                   # half distance between centers
AX=$(( PW/2 - DX )); BX=$(( PW/2 + DX ))
STROKE=4                                # circle outline width
TITLE_Y=18; PTS=54                      # title offset from top, font size
TIGER=275; TIGER_DY=-10                 # tiger image size, nudge from circle center
NASSAU=250; NASSAU_DY=8                 # Nassau image size, nudge from circle center
FAINT="#3a3a3a"; LABEL_PTS=44           # decoder: picture gray, label size
DARK_TEXT="NOR NAND XNOR NOT"           # ops whose title is black (orange background)

# circle center y: equal gaps between title bottom and circles, and circles and
# panel bottom (title bottom measured from the rendered text, incl. descenders)
TEXT_BOTTOM=$(magick -size ${PW}x${PH} xc:black -fill white -font "$FONT" \
  -pointsize $PTS -gravity north -annotate +0+$TITLE_Y "Tiger NAND Nassau" \
  -format "%[fx:page.y+h]" -trim info:)
CY=$(( (TEXT_BOTTOM + PH) / 2 )); echo "title bottom $TEXT_BOTTOM, circle center y $CY"

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

# circle mask: white disk on black, panel-sized
circle_mask() {  # cx out
  magick -size ${PW}x${PH} xc:black -fill white \
    -draw "circle $1,$CY $(( $1 + R )),$CY" -alpha off "$2"
}
circle_mask $AX "$TMP/A.png"
circle_mask $BX "$TMP/B.png"

# line art placed on a white panel: clean grayscale, centered at (cx, CY+dy)
place() {  # src size cx dy out
  local x=$(( $3 - $2/2 )) y=$(( CY + $4 - $2/2 ))
  magick -size ${PW}x${PH} xc:white \
    \( "$1" -colorspace gray -level 25%,75% -resize ${2}x${2} \) \
    -geometry +${x}+${y} -compose over -composite "$5"
}
place inputs/tiger.jpg  $TIGER  $AX $TIGER_DY  "$TMP/Pt.png"
place inputs/nassau.jpg $NASSAU $BX $NASSAU_DY "$TMP/Pn.png"
# both pictures: dark wherever either one is dark
magick "$TMP/Pt.png" "$TMP/Pn.png" -compose darken -composite -alpha off "$TMP/P.png"

# region masks (white = true)
region() {  # op out
  local A="$TMP/A.png" B="$TMP/B.png"
  case $1 in
    OR)   magick $A $B -alpha off -compose lighten    -composite "$2" ;;
    AND)  magick $A $B -alpha off -compose darken     -composite "$2" ;;
    XOR)  magick $A $B -alpha off -compose difference -composite "$2" ;;
    NOR)  magick $A $B -alpha off -compose lighten    -composite -negate "$2" ;;
    NAND) magick $A $B -alpha off -compose darken     -composite -negate "$2" ;;
    XNOR) magick $A $B -alpha off -compose difference -composite -negate "$2" ;;
    NOT)  magick $A -alpha off -negate "$2" ;;   # NOT Tiger
  esac
}

# magick args shared by every panel: white circle outlines + title ($1) in color $2
decorate() {
  DECOR=( -fill none -stroke white -strokewidth $STROKE
    -draw "circle $AX,$CY $(( AX + R )),$CY"
    -draw "circle $BX,$CY $(( BX + R )),$CY"
    -stroke none -fill "$2" -font "$FONT" -pointsize $PTS
    -gravity north -annotate +0+$TITLE_Y "$1" )
}

panel() {  # op out
  region $1 "$TMP/R.png"
  local text=white
  [[ " $DARK_TEXT " == *" $1 "* ]] && text=black
  local title="Tiger $1 Nassau"
  [[ $1 == NOT ]] && title="NOT Tiger"
  decorate "$title" $text
  # orange where region AND picture-light, else black
  magick "$TMP/R.png" "$TMP/P.png" -alpha off -compose darken -composite -compose over \
    +level-colors "black,$ORANGE" "${DECOR[@]}" "$2"
}

# decoder panel: faint pictures on black, each region labeled with its xy bits
# (x = Tiger = circle A, y = Nassau = circle B)
decoder() {  # out
  local a_only=$(( (AX - R + BX - R) / 2 - PW/2 ))   # x offsets from panel center
  local dy=$(( CY - PH/2 ))
  decorate "Input Regions" white
  magick "$TMP/P.png" -negate +level-colors "black,$FAINT" "${DECOR[@]}" \
    -pointsize $LABEL_PTS -gravity center \
    -annotate +$(( (AX - R) / 2 - PW/2 ))+$dy "00" \
    -annotate +$a_only+$dy "10" \
    -annotate +0+$dy "11" \
    -annotate +$(( -a_only ))+$dy "01" "$1"
}

# grid of panels, 2 per row, read left-to-right, top-to-bottom
grid() {  # out op...
  local out=$1; shift
  local ops=("$@") rows=$(( ($# + 1) / 2 )) args=() i x y
  for i in "${!ops[@]}"; do
    if [[ ${ops[$i]} == DECODER ]]; then decoder "$TMP/p$i.png"
    else panel ${ops[$i]} "$TMP/p$i.png"; fi
    x=$(( (i % 2) * (PW + GUT) )); y=$(( (i / 2) * (PH + GUT) ))
    args+=( "$TMP/p$i.png" -geometry +$x+$y -composite )
  done
  magick -size ${SIZE}x$(( rows*PH + (rows-1)*GUT )) xc:white "${args[@]}" -depth 8 "$out"
  echo "wrote $out"
}

grid "$OUT" AND NAND  OR NOR  XOR XNOR    # each row: an op and its negation
grid "$REGIONS_NOT_OUT" DECODER NOT
