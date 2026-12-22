#!/bin/bash
# loop.sh <film.mp4> <loop.mp4> <loop.gif>: the 10 s silent loop and the README's GIF, cut from the finished film at the times in $WORK/loop.txt.
. "$(dirname "$0")/common.sh"; set -e
g=""; l=""; n=0
while read -r a b; do g+="[0]trim=$a:$b,setpts=PTS-STARTPTS,fps=60,setsar=1[p$n];"; l+="[p$n]"; n=$((n+1)); done < "$WORK/loop.txt"
ffmpeg -v error -y -i "$1" -filter_complex "$g${l}concat=n=$n[v]" -map "[v]" -t 10 -an -c:v libx264 -crf "${CRF:-20}" -preset slow -aq-mode 3 -pix_fmt yuv420p \
  -color_range tv -colorspace bt709 -color_primaries bt709 -color_trc bt709 -movflags +faststart "$2"
# The widest GIF under 4.8 MB. stats_mode=diff favours what moves, which keeps the green and orange of the small nodes.
for w in 800 760 720 680 640 600 560; do
  ffmpeg -v error -y -i "$2" -filter_complex "fps=12,scale=$w:-2:flags=lanczos,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=5:diff_mode=rectangle" -loop 0 "$3"
  [ "$(stat -f %z "$3")" -lt 4800000 ] && break
done
ls -l "$2" "$3"
