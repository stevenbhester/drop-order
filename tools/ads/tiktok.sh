#!/bin/zsh
# Renders the TikTok ads into ads/tiktok/ (1080x1920, 60 fps): the outlines in the doc "Last Mile: TikTok ad spec".
#   tools/ads/tiktok.sh [tk1] [tk2] [tk3] [tk5] [tk7] [tk8] [tk9]      (default: all seven; KEEP=1 keeps the frames)
# tk7 and tk8 are the two borrowed formats: "Noob vs Pro" and the wordless "wait for it" run. tk9 is Steven's own script (billionaires and the little guy).
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
cd "$(dirname $0)/../.."
tmp=$(mktemp -d)
swiftc -O tools/ads/encode_mp4.swift -o $tmp/encode_mp4 2>/dev/null || exit 1
out=ads/tiktok
mkdir -p $out
typeset -A level name
level=(tk1 8 tk2 7 tk3 4 tk5 6 tk7 8 tk8 46 tk9 19)
typeset -A extra
extra=(tk9 --night)          # (Steven, 19 Nov: his ad in night mode, "it's too bright")
name=(tk1 1_trapped tk2 2_five_seconds tk3 3_job4_job94 tk5 5_baron tk7 7_noob_vs_pro tk8 8_wait_for_it tk9 9_billionaires)
what=("$@"); [ ${#what} -eq 0 ] && what=(tk1 tk2 tk3 tk5 tk7 tk8 tk9)
errs() { grep -E "SCRIPT ERROR|WARNING: ad|at: res" | grep -v "resources still in use" | head -10 }
for cut in $what; do
  mkdir -p $tmp/$cut/movie $tmp/$cut/frames
  $G --path . res://tools/ads/ad.tscn --fixed-fps 60 --write-movie $tmp/$cut/movie/m.png -- --ad=$cut --fps=60 --no-intro --stack=top \
    --out=$tmp/$cut/frames --level=$level[$cut] --save=done:100,intros:1 $extra[$cut] 2>&1 | errs
  python3 tools/ads/cut_wav.py $tmp/$cut/movie/m.wav $tmp/$cut/frames/skips.txt 60 $tmp/$cut/sound.wav
  $tmp/encode_mp4 $tmp/$cut/frames $tmp/$cut/sound.wav $out/last_mile_tiktok_$name[$cut].mp4 60 4000 12
  [ -z "$KEEP" ] && rm -rf $tmp/$cut
done
[ -n "$KEEP" ] && echo "frames kept in $tmp" || rm -rf $tmp
