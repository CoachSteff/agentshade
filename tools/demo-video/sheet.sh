#!/bin/bash
# sheet.sh <video> <out.png> [frames per second] [columns] [width]: contact sheet, row by row.
n=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$1"); f=${3:-1}; c=${4:-6}
r=$(python3 -c "import math;print(math.ceil(math.ceil($n*$f)/$c))")
ffmpeg -v error -y -i "$1" -vf "fps=$f,scale=${5:-640}:-1,tile=${c}x$r:padding=6:color=red" -frames:v 1 "$2"
