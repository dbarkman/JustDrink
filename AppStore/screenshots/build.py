#!/usr/bin/env python3
# Writes one 660x1434 HTML page per App Store frame.
import pathlib

HERE = pathlib.Path(__file__).resolve().parent

FRAMES = [
    ("main-light", "One tap<br>per bottle",
     "Tap the circle when you finish a bottle. No ads. No account.", "light"),
    ("containers", "Your own cups<br>and bottles",
     "Add each one once, with its own size.", "light"),
    ("goal", "A goal if<br>you want one",
     "Watch the circle fill as your day adds up.", "light"),
    ("log", "A log that’s<br>easy to fix",
     "Every drink by day. Tap to edit, swipe to delete.", "light"),
    ("reminders", "Reminders on<br>your schedule",
     "Pick the hours and how often.", "light"),
    ("main-dark", "Private<br>by design",
     "Your data stays on your iPhone and in your own iCloud. Nothing collected.", "dark"),
]

# Theme.swift values
LIGHT = dict(top="#E7F2FC", ground="#F2F6FA", ink="#0E2033", ink2="#52637A",
             back="#9ACFF7", water="#2A86E8", deep="#1463C2",
             rim="#4A5563", body="#0A0E13",
             shadow="0 46px 70px -24px rgba(14,32,51,.55), 0 14px 34px rgba(14,32,51,.16)")
DARK = dict(top="#122335", ground="#0B1520", ink="#EAF1F8", ink2="#9FB2C6",
            back="#2C5F8F", water="#3D97F5", deep="#1E5FA8",
            rim="#3E5168", body="#05080C",
            shadow="0 46px 70px -24px rgba(0,0,0,.8), 0 0 60px rgba(61,151,245,.18)")

PAGE = """<!doctype html>
<html><head><meta charset="utf-8">
<style>
@font-face {{ font-family: "JD Rounded"; src: url("file:///System/Library/Fonts/SFNSRounded.ttf"); font-weight: 1 1000; }}
* {{ box-sizing: border-box; margin: 0; padding: 0; }}
html, body {{ width: 660px; height: 1434px; overflow: hidden; background: {ground}; }}
body {{ position: relative;
  background: linear-gradient(180deg, {top} 0%, {ground} 52%);
  font-family: "JD Rounded", ui-rounded, "SF Pro Rounded", system-ui, sans-serif;
  -webkit-font-smoothing: antialiased; }}
.water {{ position: absolute; left: 0; top: 760px; width: 660px; height: 674px; }}
.caption {{ position: absolute; left: 40px; right: 40px; top: 58px; text-align: center; }}
h1 {{ font-size: 57px; line-height: 1.03; font-weight: 820; letter-spacing: -0.6px; color: {ink}; }}
p {{ margin: 16px auto 0; max-width: 540px; font-size: 25px; line-height: 1.3; font-weight: 600;
  color: {ink2}; letter-spacing: -0.1px; text-wrap: balance; }}
.phone {{ position: absolute; left: 74px; top: 292px; width: 512px; height: 1086px;
  padding: 11px; border-radius: 77px; background: {body};
  box-shadow: 0 0 0 2px {rim}, {shadow}; }}
.screen {{ width: 490px; height: 1064px; border-radius: 66px; overflow: hidden; background: {ground}; }}
.screen img {{ display: block; width: 490px; height: 1064px; }}
</style></head>
<body>
<svg class="water" viewBox="0 0 660 674" preserveAspectRatio="none" aria-hidden="true">
  <defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="{water}"/><stop offset="1" stop-color="{deep}"/></linearGradient></defs>
  <path d="M0,46 C110,6 230,4 340,34 S560,74 660,26 L660,674 L0,674 Z" fill="{back}"/>
  <path d="M0,74 C120,44 240,46 350,74 S566,104 660,62 L660,674 L0,674 Z" fill="url(#g)"/>
</svg>
<div class="caption"><h1>{headline}</h1><p>{sub}</p></div>
<div class="phone"><div class="screen"><img src="screens/{shot}.png" alt=""></div></div>
</body></html>
"""

for i, (shot, headline, sub, mode) in enumerate(FRAMES, 1):
    pal = LIGHT if mode == "light" else DARK
    (HERE / f"frame{i}.html").write_text(PAGE.format(shot=shot, headline=headline, sub=sub, **pal))
    print(f"frame{i}.html")
