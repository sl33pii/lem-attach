#!/bin/sh
# Retakes the screenshots of the README (img/*.png) and img/demo.gif.
#
# It runs the real SDL2 `lem' inside a private `weston --backend=headless':
# nothing appears on your screen and your own Lem windows are not touched.
# driver-init.lisp runs scene.lisp, which starts the real `claude' in a Lem
# terminal, pastes an image and drops another one.  The prompt is never
# submitted, so nothing is sent to Claude.
#
# Two things are staged, because a headless compositor has no clipboard owner
# and no pointer:
#   - the clipboard: fake-clipboard/wl-paste is first in the PATH of that Lem
#     and answers with a picture made here;
#   - the drop: an SDL drop event pushed into SDL3 (see `drop' in
#     driver-init.lisp), which Lem receives like one caused by the compositor.
#
# Lem ignores SIGTERM, so the run ends with `timeout -s KILL': the "Killed"
# line is expected.
#
#   DEMO_DIR=<a folder under a tree where you accepted Claude Code's trust prompt> sh capture.sh
#
# Needs: lem (SDL2), claude, weston with weston-screenshooter, ImageMagick and
# ffmpeg (for the GIF).
set -eu
here=$(cd "$(dirname "$0")" && pwd)
repo=$(dirname "$here")
img=$repo/img
lem=${LEM:-lem}
demo=${DEMO_DIR:-$HOME/.lemtest-attach/sales}
work=$(mktemp -d)
# The pictures live outside your home, so that no screenshot shows its path.
pictures=${TMPDIR:-/tmp}/lem-attach-demo
trap 'rm -rf "$work" "$pictures"' EXIT
mkdir -p "$work/home" "$work/raw" "$img" "$demo" "$pictures"
cp "$here/driver-init.lisp" "$work/home/init.lisp"
# Theme and font, if you have them set.
[ -f "$HOME/.config/lem/settings.sexp" ] && cp "$HOME/.config/lem/settings.sexp" "$work/home/"

# The two pictures of the scene: a bar chart and a line chart.
bars() {
    magick -size 900x500 xc:'#282828' \
        -fill '#458588' -draw 'rectangle 80,380 180,440' \
        -fill '#d79921' -draw 'rectangle 220,200 320,440' \
        -fill '#98971a' -draw 'rectangle 360,300 460,440' \
        -fill '#cc241d' -draw 'rectangle 500,120 600,440' \
        -fill '#b16286' -draw 'rectangle 640,260 740,440' "$1"
}
lines() {
    magick -size 900x500 xc:'#282828' -fill none -stroke '#d79921' -strokewidth 6 \
        -draw 'polyline 80,300 240,220 400,380 560,180 720,140 840,100' "$1"
}
bars "$pictures/clipboard.png"
lines "$pictures/sales 2026.png"

sock=wl-lemshot-$$
weston --backend=headless --socket="$sock" --shell=kiosk --debug --renderer=pixman \
    --width="${SHOT_W:-1600}" --height="${SHOT_H:-900}" --idle-time=0 >"$work/weston.log" 2>&1 &
wpid=$!
sleep 1.5
(cd "$demo" && env -u DISPLAY WAYLAND_DISPLAY="$sock" SDL_VIDEODRIVER=wayland \
    PATH="$here/fake-clipboard:$PATH" XDG_CACHE_HOME="$work/cache" \
    DEMO_CLIPBOARD_IMAGE="$pictures/clipboard.png" DEMO_DROPPED_IMAGE="$pictures/sales 2026.png" \
    LEM_HOME="$work/home/" SHOT_SCRIPT="$here/scene.lisp" SHOT_LOAD="$repo/load.lisp" \
    SHOT_RAW="$work/raw/" SHOT_OUT="$img/" SHOT_LOG="$work/driver.log" \
    timeout -s KILL 60 "$lem" >"$work/lem.log" 2>&1) || true
kill "$wpid" 2>/dev/null || true
wait "$wpid" 2>/dev/null || true
cat "$work/driver.log"

# The GIF: the frames of the Claude prompt in order.
i=0
for f in claude paste drop ask; do
    [ -f "$img/$f.png" ] || continue
    i=$((i + 1))
    cp "$img/$f.png" "$work/f$i.png"
done
[ "$i" -gt 0 ] && ffmpeg -y -loglevel error -framerate 0.8 -i "$work/f%d.png" \
    -vf "scale=1000:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=64[p];[b][p]paletteuse=dither=none" \
    -loop 0 "$img/demo.gif"
rm -f "$img/claude.png" "$img/ask.png"
