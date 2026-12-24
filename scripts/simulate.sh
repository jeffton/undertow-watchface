#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
CIQ="$HOME/.Garmin/ConnectIQ"
SDK=$(<"$CIQ/current-sdk.cfg")
OUTPUT=${1:-$(mktemp -d /tmp/undertow-simulator.XXXXXX)}
DEVICE=${2:-instinct2}
case "$DEVICE" in
    instinct2|instinct3amoled45mm) ;;
    *) printf 'Unsupported simulator device: %s\n' "$DEVICE" >&2; exit 2 ;;
esac
BUILD="$PWD/bin/simulator/$DEVICE"
mkdir -p "$OUTPUT" "$BUILD"
OUTPUT=$(realpath "$OUTPUT")
NAME="undertow-simulator-$$"
PODMAN=(podman --cgroup-manager=cgroupfs)

"$SDK/bin/monkeyc" -o "$BUILD/Undertow.prg" -f monkey.jungle \
    -y "$CIQ/Keys/developer_key.der" -d "${DEVICE}_sim" -l 1 -w

"${PODMAN[@]}" run -d --rm --network none --name "$NAME" \
    -e SDK="/root/.Garmin/ConnectIQ/Sdks/$(basename "$SDK")" \
    -e DISPLAY=:99 -e LC_ALL=C.UTF-8 -e GTK_THEME=Adwaita \
    -v "$CIQ/Sdks:/root/.Garmin/ConnectIQ/Sdks:ro" \
    -v "$CIQ/Devices:/root/.Garmin/ConnectIQ/Devices:ro" \
    -v "$CIQ/Fonts:/root/.Garmin/ConnectIQ/Fonts:ro" \
    -v "$BUILD:/app/bin:ro" -v "$OUTPUT:/out" \
    localhost/garmin-connectiq-sim:22.04 bash -c '
        trap '\''kill $(jobs -pr); exit'\'' TERM INT
        Xvfb :99 -screen 0 1280x1024x24 -nolisten tcp >/out/xvfb.log 2>&1 &
        timeout 5 bash -c '\''until xdotool getdisplaygeometry >/dev/null 2>&1; do sleep 0.1; done'\''
        openbox >/out/openbox.log 2>&1 &
        "$SDK/bin/simulator" >/out/simulator.log 2>&1 &
        wait
    ' >/dev/null
trap '"${PODMAN[@]}" stop "$NAME" >/dev/null' EXIT

"${PODMAN[@]}" exec -i "$NAME" bash -s -- "$DEVICE" <<'SIMULATOR'
set -euo pipefail

timeout 30 xdotool search --sync --onlyvisible --name '^CIQ Simulator$' >/dev/null
"$SDK/bin/monkeydo" /app/bin/Undertow.prg "$1" >/out/monkeydo.log 2>&1 &

if [[ $1 == instinct2 ]]; then
    timeout 30 bash -c '
        until xdotool search --name "^CIQ Simulator" getwindowgeometry --shell | grep -q "^HEIGHT=554$"; do
            sleep 0.2
        done
    '
    window=$(xdotool search --name '^CIQ Simulator' | head -1)
    import -window "$window" /out/simulator-window.png
    convert /out/simulator-window.png -crop 176x176+100+190 +repage /out/watch-screen.png
    exit
fi

window=$(timeout 30 xdotool search --sync --onlyvisible --limit 1 --name '^CIQ Simulator.*AMOLED 45mm')
xdotool windowmove "$window" 30 30 windowactivate --sync "$window"

save_screen() {
    local name=$1
    xdotool mousemove --window "$window" 19 12 click 1
    xdotool mousemove --window "$window" 130 37 click 1
    timeout 5 xdotool search --sync --onlyvisible --name '^Save Screenshot$' >/dev/null
    xdotool type "/tmp/$name"
    sleep 0.4
    xdotool key Return
    timeout 5 bash -c 'until test -s "$1"; do sleep 0.1; done' bash "/tmp/$name"
    test "$(identify -format '%wx%h' "/tmp/$name")" = 390x390
    mv "/tmp/$name" "/out/$name"
}

lit_pixels() {
    convert "/out/$1" -alpha off -colorspace RGB -threshold 0 -format '%[fx:round(mean*w*h)]' info:
}

save_screen watch-screen.png
if [[ $(lit_pixels watch-screen.png) == 0 ]]; then
    printf 'Simulator captured a blank active frame.\n' >&2
    exit 1
fi
import -window "$window" /out/simulator-window.png

select_always_on() {
    xdotool mousemove --window "$window" 75 12 click 1 mousemove 310 960
    sleep 0.5
    xdotool mousemove 393 983 click 1
    sleep 0.4
}

select_always_on
save_screen watch-screen-aod.png
if cmp -s /out/watch-screen.png /out/watch-screen-aod.png; then
    printf 'Always-On and active captures are identical.\n' >&2
    exit 1
fi

awk -v lit="$(lit_pixels watch-screen-aod.png)" 'BEGIN {
    area = atan2(0, -1) * 195^2
    percent = 100 * lit / area
    printf "AOD: %d lit pixels (%.2f%% of circular display; budget 10%%)\n", lit, percent
    exit (lit == 0 || percent >= 10)
}'
SIMULATOR
printf 'Screenshots: %s\n' "$OUTPUT"
