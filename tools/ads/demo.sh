#!/bin/zsh
# Renders the submission pack into ads/pitch/ (design/pitch_shot_list.md says what's in each):
#   last_mile_pitch.mp4          the pitch reel, about 70 s, 1080x1920 at 60 fps, a master copy (about 20 Mbps)
#   last_mile_preview_30s.mp4    the 30-second cut, the same quality
#   *_small.mp4                  copies under 28 MB, for sending
#   screenshots/NN_name.png      twelve screenshots at 1290x2796, straight from the game (no overlays)
#   last_mile_screenshots.pdf    the same twelve, three to a page, captioned
#   tools/ads/demo.sh [pitch] [preview] [shots]     (default: all three; KEEP=1 keeps the frames)
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
cd "$(dirname $0)/../.."
tmp=$(mktemp -d)
swiftc -O tools/ads/encode_mp4.swift -o $tmp/encode_mp4 2>/dev/null || exit 1
swiftc -O tools/ads/shots_pdf.swift -o $tmp/shots_pdf 2>/dev/null || exit 1
out=ads/pitch
mkdir -p $out/screenshots
what=("$@"); [ ${#what} -eq 0 ] && what=(pitch preview shots)
errs() { grep -E "SCRIPT ERROR|WARNING: ad|at: res" | grep -v "resources still in use" | head -10 }
for cut in $what; do
  mkdir -p $tmp/$cut/movie $tmp/$cut/frames
  if [ $cut = shots ]; then
    $G --path . res://tools/ads/ad.tscn --fixed-fps 30 --write-movie $tmp/$cut/movie/m.png -- --ad=shots --no-intro --size=1290x2796 \
      --out=$tmp/$cut/frames --level=4 --save=done:100,intros:1,owned:1 2>&1 | errs
    cp $tmp/$cut/frames/*.png $out/screenshots/
    $tmp/shots_pdf $tmp/$cut/frames $out/last_mile_screenshots.pdf
  else
    name=last_mile_pitch; [ $cut = preview ] && name=last_mile_preview_30s
    $G --path . res://tools/ads/ad.tscn --fixed-fps 60 --write-movie $tmp/$cut/movie/m.png -- --ad=$cut --fps=60 --no-intro \
      --out=$tmp/$cut/frames --level=4 --save=done:100,intros:1 2>&1 | errs
    $tmp/encode_mp4 $tmp/$cut/frames $tmp/$cut/movie/m.wav $out/$name.mp4 60 4000 20
    $tmp/encode_mp4 $tmp/$cut/frames $tmp/$cut/movie/m.wav $out/${name}_small.mp4 60 28
  fi
  [ -z "$KEEP" ] && rm -rf $tmp/$cut
done
[ -n "$KEEP" ] && echo "frames kept in $tmp" || rm -rf $tmp
