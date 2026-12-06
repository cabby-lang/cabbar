#!/bin/sh
# cabbar as Cabpatch's bar, with no screen: Cabpatch headless (pixman),
# cabbar drawn with Mesa's software OpenGL, and what Cabpatch says about
# it checked: a layer surface along the top, and windows tiled below it.
#
#   tests/run.sh ./cabbar
set -eu

CABBAR=${1:-./cabbar}
case $CABBAR in /*) ;; *) CABBAR=$PWD/$CABBAR ;; esac
command -v cabpatch >/dev/null || { echo "run.sh: needs cabpatch"; exit 1; }
command -v foot >/dev/null || { echo "run.sh: needs foot"; exit 1; }

XDG_RUNTIME_DIR=$(mktemp -d)
chmod 700 "$XDG_RUNTIME_DIR"
export XDG_RUNTIME_DIR XDG_CONFIG_HOME=$XDG_RUNTIME_DIR/config
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=1 WLR_LIBINPUT_NO_DEVICES=1
export LANG=C.UTF-8 LIBGL_ALWAYS_SOFTWARE=1 SDL_VIDEO_DRIVER=wayland
unset WAYLAND_DISPLAY DISPLAY CABPATCH_SOCKET
LOG=$XDG_RUNTIME_DIR/log
PID=
FAILED=0
finish() {
	[ -n "$PID" ] && kill "$PID" 2>/dev/null || true
	[ "$FAILED" = 0 ] || { echo "--- the log"; cat "$LOG"; }
	rm -rf "$XDG_RUNTIME_DIR"
}
trap finish EXIT
fail() { echo "FAIL: $*"; FAILED=1; exit 1; }
msg() { cabpatch msg "$@"; }
wait_until() {
	what=$1
	shift
	n=0
	until msg "$what" 2>/dev/null | grep -q "$@"; do
		[ "$n" -lt 100 ] || fail "waited for '$*' in $what: $(msg "$what" 2>/dev/null)"
		sleep 0.1
		n=$((n + 1))
	done
}

cabpatch -s "$CABBAR" >"$LOG" 2>&1 &
PID=$!
export WAYLAND_DISPLAY=wayland-0

wait_until layers '^cabbar top 0 0 [0-9]* 48$'
echo "ok   cabbar: a bar along the top, 48 high ($(msg layers | grep '^cabbar'))"

msg spawn foot --app-id one >/dev/null
wait_until windows '^one 1 8 56 '
echo "ok   a window tiled below it"

msg workspace 2 >/dev/null
sleep 0.5
kill -0 "$(pgrep -f "$CABBAR" | head -1)" 2>/dev/null || fail "cabbar carries on as workspaces change"
echo "ok   cabbar told of changes, and carrying on"
echo "all passed"
