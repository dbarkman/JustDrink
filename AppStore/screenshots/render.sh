#!/bin/zsh
# Renders the six App Store frames to final/JustDrink-1..6.png: 1320 x 2868, opaque sRGB PNG.
# Run build.py first after changing captions or colors; screens/ holds the 980 x 2128 captures.
D=${0:A:h}
mkdir -p $D/out $D/final
for i in 1 2 3 4 5 6; do
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new \
    --force-device-scale-factor=2 --force-color-profile=srgb --window-size=660,1434 \
    --hide-scrollbars --virtual-time-budget=3000 \
    --screenshot=$D/out/$i.png file://$D/frame$i.html 2>&1 | grep -E "rror:" | grep -v -E "task_policy|cv_display_link"
  swift $D/flatten.swift $D/out/$i.png $D/final/JustDrink-$i.png
done
rm -rf $D/out
sips -g pixelWidth -g pixelHeight -g hasAlpha $D/final/*.png | grep -E "pixel|hasAlpha"
