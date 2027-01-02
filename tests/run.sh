#!/bin/sh
# cabbar's tests, with no screen:
#
#  1. its panels on their own (tests/panels.cby), clicked by a script:
#     the popups, the notifications' list, the control centre, the keys;
#  2. the notification server, on a session bus of its own (if there's
#     dbus-run-session and gdbus): notifications given numbers, closed, and
#     the bell's dot;
#  3. as Cabpatch's bar: Cabpatch headless (pixman), cabbar drawn with
#     Mesa's software OpenGL, and what Cabpatch says about it checked: a
#     layer surface along the top, windows tiled below it, and the keys.
#
#   tests/run.sh ./cabbar [where-to-put-the-pictures]
set -eu
# (the Cabby style's look, whatever this computer's is: tests/look)
export CABBY_LOOK="$(cd "$(dirname "$0")" && pwd)/look"

CABBAR=${1:-./cabbar}
case $CABBAR in /*) ;; *) CABBAR=$PWD/$CABBAR ;; esac
SHOTS=${2:-}
HERE=$(cd "$(dirname "$0")" && pwd)
command -v cabpatch >/dev/null || { echo "run.sh: needs cabpatch"; exit 1; }
command -v foot >/dev/null || { echo "run.sh: needs foot"; exit 1; }

XDG_RUNTIME_DIR=$(mktemp -d)
chmod 700 "$XDG_RUNTIME_DIR"
export XDG_RUNTIME_DIR XDG_CONFIG_HOME=$XDG_RUNTIME_DIR/config
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=1 WLR_LIBINPUT_NO_DEVICES=1
export LANG=C.UTF-8 SDL_VIDEO_DRIVER=wayland CABPATCH_LOG=-
# (none of the desktop's helpers: gio with a runtime folder of its own
# starts gvfs, which mounts itself there; GTK, the portals)
export GIO_USE_VFS=local GTK_USE_PORTAL=0 GDK_DEBUG=no-portals
# (a home of its own: nothing of this computer's, its icon theme or what's
# been started from the launcher, in what's checked)
export HOME=$XDG_RUNTIME_DIR/home
mkdir -p "$HOME"
unset WAYLAND_DISPLAY DISPLAY CABPATCH_SOCKET
LOG=$XDG_RUNTIME_DIR/log
PID=
FAILED=0
BUS=
finish() {
	[ -n "$PID" ] && kill "$PID" 2>/dev/null || true
	[ -n "$BUS" ] && kill "$BUS" 2>/dev/null || true
	[ "$FAILED" = 0 ] || { echo "--- the log"; cat "$LOG" 2>/dev/null || echo "(none yet: cabpatch not started)"; }
	# (what a desktop's helpers mounted in the runtime folder, if any did)
	for Mount in "$XDG_RUNTIME_DIR/doc" "$XDG_RUNTIME_DIR/gvfs"; do
		[ -d "$Mount" ] && { fusermount -u "$Mount" 2>/dev/null || fusermount3 -u "$Mount" 2>/dev/null || true; }
	done
	rm -rf "$XDG_RUNTIME_DIR" 2>/dev/null || true
}
trap finish EXIT
fail() { echo "FAIL: $*"; FAILED=1; exit 1; }
shot() { [ -n "$SHOTS" ] && echo "shot $SHOTS/$1.png;" || true; }

# ---- 1. the panels on their own
panel() {
	CABBY_GUI_SCRIPT="wait 200; $2 close" env -u SDL_VIDEO_DRIVER cabby "$HERE/panels.cby" "$1" 2>&1 | grep -v '^cabpatch:' || true
}
out=$(panel notifications "$(shot notifications) press 1 270 18;")
echo "$out" | grep -q "asked: quiet" || fail "the notifications' Quiet switch: $out"
out=$(panel notifications "press 1 405 60;")
echo "$out" | grep -q "asked: dismiss 1" || fail "a notification's X: $out"
out=$(panel notifications "press 1 40 288;")
echo "$out" | grep -q "asked: action 2 default" || fail "an opened notification's Open: $out"
echo "ok   the notifications' list: Quiet, a card's X, and its Open"
out=$(panel popups "$(shot popups) press 1 200 50;")
echo "$out" | grep -q "asked: open 1" || fail "a popup clicked: $out"
out=$(panel popups "press 1 40 210;")
echo "$out" | grep -q "asked: action 2 reply" || fail "a popup's Reply button: $out"
out=$(panel popups "press 1 360 112;")
echo "$out" | grep -q "asked: dismiss 2" || fail "a popup's X, the second: $out"
echo "ok   a popup clicked opens it; its button (Reply) does its action; its X"
panel greeter "wait 400; $(shot greeter-control)" >/dev/null
out=$(panel control "$(shot control) press 1 100 100;")
echo "$out" | grep -q "asked: quiet" || fail "the control centre's Quiet: $out"
echo "ok   the control centre: Quiet"
out=$(panel control "press 1 300 100; wait 100;")
echo "$out" | grep -q "^asked: shot$" || fail "the control centre's Screenshot: cabbar shot asked for: $out"
echo "ok   the control centre's Screenshot: it closes, and cabbar shot's chooser is asked for"
# the weather, as it's kept; Wi-Fi's list (nmcli a stand-in), and a password asked
mkdir -p "$XDG_RUNTIME_DIR/fake" "$HOME/.cache/cabbar"
printf '%s\tpartly\t24°\tPartly cloudy\t25°\t10%%\t14 km/h\tSydney\n' "$(date +%s)" >"$HOME/.cache/cabbar/weather"
cat >"$XDG_RUNTIME_DIR/fake/nmcli" <<'NMCLI'
#!/bin/sh
case "$*" in
*"device wifi list"*) printf '*:Home:82:WPA2\n:Home:60:WPA2\n:Cafe\\: guests:55:\n:Neighbours:40:WPA2\n::30:WPA2\n' ;;
*"connection show"*) printf 'Home:802-11-wireless\nWired:802-3-ethernet\n' ;;
*"radio wifi") echo enabled ;;
*"wifi connect"*) echo "$*" >>"$(dirname "$0")/joined" ;;
esac
NMCLI
chmod +x "$XDG_RUNTIME_DIR/fake/nmcli"
out=$(PATH="$XDG_RUNTIME_DIR/fake:$PATH"; export PATH CABBAR_ASK_FIRST=1; panel control "press 1 190 30; wait 100; $(shot control-wifi) press 1 200 185; wait 100; key a; key b; $(shot control-password) key enter; pause 1000; wait 100;")
echo "$out" | grep -q "weather: 24° Partly cloudy" || fail "the weather card, as it's kept: $out"
echo "$out" | grep -q "page: wifi rows: Home, Cafe: guests, Neighbours" || fail "Wi-Fi's list, each network once, the one joined first: $out"
grep -q "device wifi connect Neighbours password ab" "$XDG_RUNTIME_DIR/fake/joined" 2>/dev/null || fail "a network joined with the password typed: $(cat "$XDG_RUNTIME_DIR/fake/joined" 2>/dev/null)"
echo "$out" | grep -q "failed: *$" || fail "joined, with nothing said against it: $out"
echo "ok   the control centre: the weather, Wi-Fi's networks, and one joined with a password"
# a slow question of the computer's (iwgetid, as NetworkManager can be as
# the computer wakes): asked on a thread of its own, the control centre is
# drawn as soon as it would be with a quick one, not held up by it
mkdir -p "$XDG_RUNTIME_DIR/slow" "$XDG_RUNTIME_DIR/quick"
printf '#!/bin/sh\nsleep 1.9\necho Home\n' >"$XDG_RUNTIME_DIR/slow/iwgetid"
printf '#!/bin/sh\necho Home\n' >"$XDG_RUNTIME_DIR/quick/iwgetid"
chmod +x "$XDG_RUNTIME_DIR/slow/iwgetid" "$XDG_RUNTIME_DIR/quick/iwgetid"
drawn_after() {
	rm -f "$XDG_RUNTIME_DIR/drawn.png"
	From=$(date +%s%N)
	(PATH="$XDG_RUNTIME_DIR/$1:$PATH"; export PATH; panel control "wait 10; shot $XDG_RUNTIME_DIR/drawn.png;" >/dev/null)
	[ -f "$XDG_RUNTIME_DIR/drawn.png" ] || fail "the control centre, with a $1 iwgetid: never drawn"
	echo $(( ($(stat -c %.9Y "$XDG_RUNTIME_DIR/drawn.png" | tr -d .) - From) / 1000000 ))
}
drawn_after quick >/dev/null   # (compiled once, beforehand)
Quick=$(drawn_after quick)
Slow=$(drawn_after slow)
[ "$Slow" -lt $((Quick + 1000)) ] || fail "the control centre, held up by a slow iwgetid: drawn after $Slow ms (with a quick one, $Quick ms)"
echo "ok   the control centre isn't held up by a slow question of the computer (drawn after $Slow ms; $Quick ms with a quick one)"
# the launcher: nothing but its search until something's typed, the
# first time; then those started before, most first
mkdir -p "$HOME/.local/share/applications"
for N in 1 2 3 4 5 6; do
	printf '[Desktop Entry]\nType=Application\nName=Practice %s\nExec=sleep %s\n' "$N" "$N" >"$HOME/.local/share/applications/practice$N.desktop"
done
out=$(panel launcher "")
echo "$out" | grep -q "^found: *$" || fail "the launcher, the first time: nothing shown till something's typed: $out"
out=$(panel launcher "pause 400; key p; key r; key a; wait 50;")
echo "$out" | grep -q "^found: Practice 1, Practice 2, Practice 3, Practice 4$" || fail "the launcher, typed: what's found, four at most: $out"
mkdir -p "$HOME/.local/share/cabbar"
printf 'sleep 3\nsleep 2\nsleep 3\nsleep 5\nsleep 6\nsleep 1\nsleep 4\nsleep 3\nsleep 2\n' >"$HOME/.local/share/cabbar/launched"
out=$(panel launcher "")
echo "$out" | grep -q "^found: Practice 3, Practice 2, Practice [1456], Practice [1456]$" || fail "the launcher, nothing typed: those started before, most first, four at most: $out"
echo "ok   the launcher: nothing till typed, the first time; then those started most"

# a screen reader: each panel read part by part (tests/reader.cby, a
# stand-in for the AT-SPI registry and Orca, on a bus of the test's own)
read_panel() {
	Bus=$(mktemp -d /tmp/cabbar-bus.XXXXXX)
	Address=$(dbus-daemon --session --fork --print-address=1 --print-pid=3 --address="unix:path=$Bus/socket" 3>"$Bus/pid" </dev/null)
	if [ -n "${3:-}" ]; then
		DBUS_SESSION_BUS_ADDRESS=$Address cabby "$HERE/reader.cby" press "$3" >"$Bus/read" 2>&1 &
	else
		DBUS_SESSION_BUS_ADDRESS=$Address cabby "$HERE/reader.cby" >"$Bus/read" 2>&1 &
	fi
	Reader=$!
	n=0
	until grep -q waiting "$Bus/read" 2>/dev/null; do
		[ "$n" -lt 100 ] || break
		sleep 0.1
		n=$((n + 1))
	done
	CABPATCH_ACCESSIBILITY=1 CABBY_ACCESSIBILITY=1 AT_SPI_BUS_ADDRESS=$Address DBUS_SESSION_BUS_ADDRESS=$Address \
		CABBY_GUI_SCRIPT="wait 200; $2 close" env -u SDL_VIDEO_DRIVER cabby "$HERE/panels.cby" "$1" >"$Bus/panel" 2>&1 || true
	n=0
	while kill -0 "$Reader" 2>/dev/null && [ "$n" -lt 50 ]; do
		sleep 0.1
		n=$((n + 1))
	done
	kill "$Reader" 2>/dev/null || true
	kill "$(cat "$Bus/pid")" 2>/dev/null || true
	cat "$Bus/read"
	# (what the panel itself said, if it went before it was read: why)
	if grep -q "^reader: the panel's gone" "$Bus/read"; then
		echo "--- the panel said"
		grep -v '^cabpatch:' "$Bus/panel" | tail -15
	fi
	rm -rf "$Bus"
}
if command -v dbus-daemon >/dev/null; then
	out=$(read_panel launcher "pause 400; key down; wait 100; pause 2500;")
	echo "$out" | grep -q "entry 'Search programs' - nothing typed" || fail "a reader, the launcher: its search: $out"
	echo "$out" | grep -q "list item 'Practice 2' \[focused\] \[selected\]" || fail "a reader, the launcher: Down to the second, with the keys: $out"
	# (Tab to Quiet: past Wi-Fi networks' and Bluetooth devices' arrows
	# too, where this computer has Wi-Fi or Bluetooth)
	# (its first answers had before the keys, as a slow computer's come late:
	# the arrows drawn after the Tabs moved where they went, past Quiet)
	out=$(export CABBAR_ASK_FIRST=1; read_panel control "wait 600; pause 2500;")
	tabs="key tab; key tab;"
	echo "$out" | grep -q "push button 'Wi-Fi networks'" && tabs="$tabs key tab;"
	echo "$out" | grep -q "push button 'Bluetooth devices'" && tabs="$tabs key tab;"
	out=$(export CABBAR_ASK_FIRST=1; read_panel control "wait 600; $tabs key enter; wait 100; pause 2500;")
	echo "$out" | grep -q "switch 'Wi-Fi'" || fail "a reader, the control centre: Wi-Fi, a switch: $out"
	echo "$out" | grep -q "slider 'Volume'" || fail "a reader, the control centre: the volume, a slider: $out"
	echo "$out" | grep -q "switch 'Quiet' - Notifications held \[focused\] \[checked\]" || fail "a reader, the control centre: Tab, Tab, Enter: Quiet on, with the keys: $out"
	out=$(read_panel control "pause 3000;" Quiet)
	echo "$out" | grep -q "reader: pressed Quiet: true" || fail "a reader presses Quiet: $out"
	echo "$out" | grep -q "switch 'Quiet' - Notifications held \[checked\]" || fail "a reader presses Quiet: it's on: $out"
	out=$(read_panel greeter "wait 600; pause 2500;")
	echo "$out" | grep -q "slider 'Volume'" || fail "a reader, the login screen's control centre: the volume: $out"
	echo "$out" | grep -q "push button 'Power off'" || fail "a reader, the login screen's control centre: Power off: $out"
	echo "$out" | grep -q "push button 'Suspend'" || fail "a reader, the login screen's control centre: Suspend: $out"
	if echo "$out" | grep -q "Wi-Fi\|Log out\|Lock"; then fail "a reader, the login screen's control centre: a session's things in it: $out"; fi
	out=$(read_panel notifications "wait 600; pause 2500;")
	echo "$out" | grep -q "heading 'Notifications'" || fail "a reader, the notifications: the heading: $out"
	echo "$out" | grep -q "push button 'Clear all' \[focused\]" || fail "a reader, the notifications: the keys with the first button: $out"
	echo "$out" | grep -q "list item 'Recording saved'" || fail "a reader, the notifications: a card: $out"
	out=$(read_panel keys "pause 2500;")
	echo "$out" | grep -q "entry 'Search the keys' - nothing typed" || fail "a reader, the keys: its search: $out"
	echo "$out" | grep -q "list item '.*' - Super+[A-Za-z]* \[focused\] \[selected\]" || fail "a reader, the keys: the first, with the keys: $out"
	echo "ok   a screen reader: the launcher, the control centre (Tab, Enter, and pressed), the login screen's, the notifications and the keys, part by part"
else
	echo "skip a screen reader (no dbus-daemon)"
fi
# the workspaces' carousel: Right twice and Enter, to the empty one at the
# end; a number, straight there; Escape, nowhere
out=$(panel overview "pause 400; $(shot overview) key right; wait 200; key right; wait 200; key enter; wait 50;")
echo "$out" | grep -q "went: 4 chosen: 3" || fail "the carousel: Right, Right, Enter: $out"
out=$(panel overview "pause 400; key 3; wait 50;")
echo "$out" | grep -q "went: 3" || fail "the carousel: 3, straight there: $out"
out=$(panel overview "pause 400; key escape; wait 50;")
echo "$out" | grep -q "went: 0 chosen: 1" || fail "the carousel: Escape, nowhere: $out"
echo "ok   the workspaces' carousel: chosen with the keys, a number, and Escape"
# the on-screen keyboard: Shift then h, a capital; i; Shift then 1, its
# other character; Ctrl then c; Shift twice (kept held), then h twice
out=$(panel keyboard "$(shot keyboard) press 1 90 180; press 1 495 130; press 1 611 80; press 1 90 180; press 1 114 30; press 1 72 130; press 1 329 180; press 1 90 180; wait 100; press 1 90 180; press 1 495 130; press 1 495 130; $(shot keyboard-shift)")
echo "$out" | grep -q "^sent: H i ! ctrl+c H H$" || fail "the on-screen keyboard: what's typed: $out"
echo "ok   the on-screen keyboard: Shift and Ctrl for the next key, and Shift kept held"
# in another layout (as Cabpatch's keyboard? says it's typed with): its
# letters, typed by where they are; Shift; and AltGr, shown with one
out=$(panel "keyboard:gr(polytonic)" "$(shot keyboard-greek) press 1 165 130; press 1 90 180; press 1 165 130; press 1 570 230; press 1 147 80; wait 50;")
echo "$out" | grep -q "^sent: α shift+Α altgr+·$" || fail "the on-screen keyboard in Greek: what's typed: $out"
echo "ok   the on-screen keyboard in Greek: its letters, Shift, and AltGr"
panel keys "$(shot keys) key s; key c; key r; key e; key e; key n; wait 50; $(shot keys-found)" >/dev/null
echo "ok   the keys, and searching them"
# Cabpatch's tour: Cabby style's three cards, to the end; the minimal
# style's, skipped; and, seen, a first start's shows nothing
rm -f "$HOME/.local/share/cabbar/welcome-seen"
out=$(panel welcome:cabby "$(shot welcome-keys) key right; wait 50; $(shot welcome-bar) key left; key right; key right; wait 50; $(shot welcome-settings) key enter; wait 50;")
echo "$out" | grep -q "^slide: 2 finished: true seen: true$" || fail "the tour: three cards, to the end, and seen: $out"
rm -f "$HOME/.local/share/cabbar/welcome-seen"
out=$(panel welcome:minimal "$(shot welcome-minimal) press 1 270 573; wait 50;")
echo "$out" | grep -q "^slide: 0 finished: true seen: true$" || fail "the minimal style's tour, skipped: $out"
rm -f "$HOME/.local/share/cabbar/welcome-seen"
out=$(panel welcome:desktop "pause 300; $(shot welcome-desktop-keys) key right; wait 50; $(shot welcome-desktop-dock) key right; wait 50; key enter; wait 50;")
echo "$out" | grep -q "^slide: 2 finished: true seen: true$" || fail "Desktop style's tour: three cards, to the end: $out"
timeout 5 "$CABBAR" welcome --first || fail "cabbar welcome --first, seen: nothing shown"
echo "ok   the tour: its three cards (Cabby style), skipped (minimal), and not again on a first start"
line=$(timeout 10 "$CABBAR" status | head -n 1 || true)
[ "$(printf '%s' "$line" | tr -cd '\t' | wc -c)" = 5 ] || fail "cabbar status: a line of six parts, not '$line'"
echo "ok   cabbar status: what the bars show, a line of it"
# the screen shared: PipeWire's stream from the desktop portal, running
# (stand-in pw-cli and pw-dump say so), is "sharing" at the line's end
Fake=$(mktemp -d)
printf '#!/bin/sh\ncat <<EOF\n[{"id": 40, "type": "PipeWire:Interface:Node", "info": {"state": "running", "props": {"node.name": "xdpw-stream", "media.class": "Video/Source"}}}]\nEOF\n' >"$Fake/pw-dump"
chmod +x "$Fake/pw-dump"
# (and pw-cli's short list, asked first, with the stream in it)
printf '#!/bin/sh\necho "	id 40, type PipeWire:Interface:Node/3"\necho "		node.name = \\"xdpw-stream\\""\n' >"$Fake/pw-cli"
chmod +x "$Fake/pw-cli"
line=$(PATH=$Fake:$PATH timeout 10 "$CABBAR" status | head -n 1 || true)
[ "$(printf '%s' "$line" | cut -f6)" = sharing ] || fail "cabbar status: the screen shared: '$line'"
sed -i 's/"running"/"paused"/' "$Fake/pw-dump"
line=$(PATH=$Fake:$PATH timeout 10 "$CABBAR" status | head -n 1 || true)
[ "$(printf '%s' "$line" | cut -f6)" = "" ] || fail "cabbar status: a stream paused isn't shared: '$line'"
rm -rf "$Fake"
echo "ok   cabbar status: the screen shared, while the portal's stream runs"

# the minimal style's bar and menu, the session, and a wallpaper
nostyle() { CABBY_GUI_SCRIPT="wait 200; $2 close" env -u SDL_VIDEO_DRIVER "$CABBAR" $1 2>&1 | grep -v '^cabpatch:' || true; }
nostyle minimal "$(shot minimal-bar)" >/dev/null
nostyle menu "key s; key h; $(shot menu)" >/dev/null
nostyle "menu --session" "$(shot menu-session)" >/dev/null
nostyle session "key down; $(shot session)" >/dev/null
echo "ok   the minimal bar, the menu (of programs, and the session's), and the session"
# Desktop style's dock: those kept, then one running that isn't (foot, as
# its .desktop file's found), then the bin; clicked, a window raised or a
# program started; right-clicked, kept
mkdir -p "$HOME/.local/share/applications" "$XDG_CONFIG_HOME/cabby"
for P in cabrider cabweb cabmail; do
	printf '[Desktop Entry]\nType=Application\nName=%s\nExec=%s\n' "$P" "$P" >"$HOME/.local/share/applications/$P.desktop"
done
printf '[Desktop Entry]\nType=Application\nName=Foot\nExec=foot\n' >"$HOME/.local/share/applications/org.codeberg.dnkl.foot.desktop"
printf 'cabrider\ncabweb\ncabmail\n' >"$XDG_CONFIG_HOME/cabby/dock"
out=$(CABBAR_DOCK_WINDOWS="cabweb 1 0 0 10 10 focused|foot 1 0 0 10 10|cabmail 1 0 0 9 9 minimised" nostyle dock "$(shot dock) press 1 30 30; press 1 90 30; press 1 150 30; press 1 225 30; press 1 290 30; right-click 225 30; wait 50;")
want="asked: spawn cabrider
asked: raise cabweb
asked: raise cabmail
asked: raise foot
asked: spawn cabrider \"$HOME/.local/share/Trash/files\"
asked: kept org.codeberg.dnkl.foot"
[ "$(echo "$out" | grep '^asked:')" = "$want" ] || fail "the dock: what's asked of Cabpatch: $out"
grep -qx org.codeberg.dnkl.foot "$XDG_CONFIG_HOME/cabby/dock" || fail "the dock: foot kept: $(cat "$XDG_CONFIG_HOME/cabby/dock")"
echo "ok   the dock: started, raised, the bin, and one kept"
# the desktop icons (Desktop style's, on the first screen's wallpaper): the
# Desktop folder's, by name; one click chooses, two open
mkdir -p "$HOME/Desktop/Projects"
touch "$HOME/Desktop/notes.md" "$HOME/Desktop/Kiln.cby"
out=$(CABBAR_DESKTOP_ICONS=1 nostyle "wallpaper $HERE/wall.png" "$(shot desktop-icons) press 1 960 100; wait 600; press 1 960 195; press 1 960 195; wait 50;")
echo "$out" | grep -q "^asked: open notes.md$" || fail "the desktop icons: the second, notes.md, opened: $out"
echo "$out" | grep -q "^asked: open Kiln.cby$" && fail "the desktop icons: one click doesn't open: $out"
echo "ok   the desktop icons: by name, one click chooses, two open"
# the lock screen: in a script, a window that takes CABLOCK_TEST_PASSWORD
# (never PAM's): a wrong one said so, the right one unlocking
out=$(CABLOCK_TEST_PASSWORD="Opa-λ1" nostyle lock "$(shot lock) caps on; text n; wait 50; $(shot lock-caps) caps off; text ot it; press-key Return; wait 100; $(shot lock-wrong) wait 500; text Opa-λ1; press-key Return; wait 100;")
echo "$out" | grep -q "^unlocked$" || fail "the lock screen: the right password, unlocked: $out"
echo "ok   the lock screen: a wrong password, then the right one"
# a picture of the screen: chosen, the whole screen (said, not taken: a
# script's); and Escape, none
out=$(nostyle shot "$(shot shot) press 1 560 697; wait 50; $(shot shot-screen) press 1 400 300; wait 50;")
echo "$out" | grep -q "^shot: " || fail "cabbar shot: the screen, chosen: $out"
out=$(nostyle shot "key escape; wait 50;")
echo "$out" | grep -q "^shot: " && fail "cabbar shot: Escape, none: $out"
echo "ok   cabbar shot: the screen chosen, and Escape"
# which screen to share (the desktop portal's chooser): Share prints it;
# Escape, nothing, and it ends with 1
out=$(nostyle pick-screen "$(shot pick-screen) press 1 650 423; wait 50;")
echo "$out" | grep -q "^SCREEN-1$" || fail "cabbar pick-screen: Share: $out"
if CABBY_GUI_SCRIPT="wait 200; key escape; wait 50; close" env -u SDL_VIDEO_DRIVER "$CABBAR" pick-screen >/dev/null 2>&1; then
	fail "cabbar pick-screen: Escape ends with 1 (nothing shared)"
fi
echo "ok   cabbar pick-screen: Share, and Escape"
# registered as polkit's agent, where there's a polkit to register with:
# the call itself taken (its arguments of the types polkit's asks for)
if command -v busctl >/dev/null && busctl --system status org.freedesktop.PolicyKit1 >/dev/null 2>&1; then
	out=$(XDG_SESSION_ID=${XDG_SESSION_ID:-1} cabby "$HERE/polkit_register.cby" 2>&1 || true)
	case $out in *"does not match expected type"*|*InvalidArgs*) fail "polkit's agent: the call refused: $out" ;; esac
	echo "ok   polkit's agent: its registration's call taken ($(echo "$out" | tail -1))"
else
	echo "(no polkit on a system bus here: its agent's registration not tried)"
fi

# the password a program asks for (polkit's agent's card, with no polkit:
# POLKIT_TEST_PASSWORD's): a wrong one said so, the right one allowed;
# Escape, cancelled
out=$(POLKIT_TEST_PASSWORD="sesame" nostyle polkit-card "$(shot polkit) caps on; text n; wait 50; $(shot polkit-caps) caps off; text ope; press-key Return; wait 100; $(shot polkit-wrong) wait 500; text sesame; press-key Return; wait 50;")
echo "$out" | grep -q "^allowed$" || fail "the password card: the right one, allowed: $out"
out=$(nostyle polkit-card "key escape; wait 50;")
echo "$out" | grep -q "^cancelled$" || fail "the password card: Escape, cancelled: $out"
echo "ok   the password card: wrong, then right; and cancelled"
# the sound changed and shown (a pretend wpctl)
mkdir -p "$XDG_RUNTIME_DIR/bin"
cat >"$XDG_RUNTIME_DIR/bin/wpctl" <<'WPCTL'
#!/bin/sh
S=$XDG_RUNTIME_DIR/sound
[ -f "$S" ] || echo "0.40 0" >"$S"
read -r V M <"$S"
case $1 in
get-volume) if [ "$M" = 1 ]; then echo "Volume: $V [MUTED]"; else echo "Volume: $V"; fi ;;
set-volume) echo "$3 $M" >"$S" ;;
set-mute) echo "$V $3" >"$S" ;;
esac
WPCTL
chmod +x "$XDG_RUNTIME_DIR/bin/wpctl"
(PATH=$XDG_RUNTIME_DIR/bin:$PATH nostyle "osd volume up" "$(shot osd)" >/dev/null) || exit 1
grep -q "^0.45 0$" "$XDG_RUNTIME_DIR/sound" || fail "cabbar osd volume up: 5 louder: $(cat "$XDG_RUNTIME_DIR/sound")"
(PATH=$XDG_RUNTIME_DIR/bin:$PATH nostyle "osd volume mute" "" >/dev/null) || exit 1
grep -q "^0.45 1$" "$XDG_RUNTIME_DIR/sound" || fail "cabbar osd volume mute: $(cat "$XDG_RUNTIME_DIR/sound")"
rm -f "$XDG_RUNTIME_DIR/bin/wpctl"
echo "ok   cabbar osd: the sound louder, and muted, shown"
# an alarm due (as desktop.set_alarm keeps one: CabLife's), its card: Snooze
# (its time five minutes on), then Stop (taken away)
ALARMS=${XDG_DATA_HOME:-$HOME/.local/share}/alarms
mkdir -p "$ALARMS"
AL=$ALARMS/cablife-dinner.alarm
printf 'id dinner\nat %s\ntitle Family dinner\nprogram cablife\n' "$(($(date +%s) - 5))" >"$AL"
out=$(CABBAR_TELL=1 CABBY_SOUND=none nostyle "alarm $AL" "wait 600; $(shot alarm) press 1 300 120; wait 100;")
echo "$out" | grep -q "^ringing Family dinner$" && echo "$out" | grep -q "^snoozed$" || fail "an alarm's card: rung, and snoozed: $out"
At=$(sed -n 's/^at //p' "$AL")
[ "$At" -gt "$(($(date +%s) + 250))" ] || fail "snoozed: five minutes on ($At)"
out=$(CABBAR_TELL=1 CABBY_SOUND=none nostyle "alarm $AL" "wait 300; press 1 100 120; wait 100;")
echo "$out" | grep -q "^stopped$" && [ ! -f "$AL" ] || fail "an alarm's card: stopped, and taken away: $out"
echo "ok   cabbar alarm: an alarm's card, snoozed, then stopped"


# ---- 2. the notification server, on a bus of its own
if command -v dbus-run-session >/dev/null && command -v gdbus >/dev/null; then
	out=$(env -u SDL_VIDEO_DRIVER dbus-run-session -- "$HERE/notifications.sh" "$CABBAR" "$SHOTS" 2>&1 | grep -v 'fd limit\|^cabpatch:\|cabpatch: not found') || true
	echo "$out" | grep -q "('cabbar'," || fail "the server answers GetServerInformation: $out"
	echo "$out" | grep -q "(uint32 1,)" && echo "$out" | grep -q "(uint32 2,)" || fail "notifications given numbers: $out"
	echo "$out" | grep -q "NotificationClosed (uint32 1, uint32 3)" || fail "closed, with the signal: $out"
	echo "ok   the notification server: numbers given, closed with its signal"
	KEPT=$HOME/.local/state/cabbar/notifications.json
	grep -q '"summary":"Thursday"' "$KEPT" 2>/dev/null && ! grep -q '"summary":"Recording saved"' "$KEPT" || fail "the notifications kept for the next session (the one closed not): $(cat "$KEPT" 2>/dev/null)"
	echo "ok   the notifications kept, for the next session"
else
	echo "(no dbus-run-session or gdbus: the notification server not tested)"
fi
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

# (settings of its own: none, so Cabpatch's own gap and keys, not a first config's)
printf 'int main {\n\treturn 0\n}\n' >"$XDG_RUNTIME_DIR/settings.cby"
# (a D-Bus session of its own, so the bar answers `cabbar launcher` and the rest)
if command -v dbus-daemon >/dev/null; then
	Said=$(dbus-daemon --session --fork --print-address=1 --print-pid=1)
	DBUS_SESSION_BUS_ADDRESS=$(echo "$Said" | sed -n 1p)
	BUS=$(echo "$Said" | sed -n 2p)
	export DBUS_SESSION_BUS_ADDRESS
fi
# (under gdb if it's there: a crash shows where it was)
BAR="$CABBAR"
if command -v gdb >/dev/null; then
	BAR="gdb -q -batch -iex 'set debuginfod enabled off' -ex run -ex bt -ex 'info threads' --args $CABBAR"
fi
# (Mesa's software OpenGL for the bar, in Cabpatch: only here, as the
# pictures drawn by a script, with no screen, take a computer's own GPU,
# and Mesa won't be made to draw in software there: on a computer with one,
# they crashed)
LIBGL_ALWAYS_SOFTWARE=1 cabpatch -c "$XDG_RUNTIME_DIR/settings.cby" -s "$BAR" >"$LOG" 2>&1 &
PID=$!
export WAYLAND_DISPLAY=wayland-0

wait_until layers '^cabbar top 0 0 [0-9]* 48$'
echo "ok   cabbar: a bar along the top, 48 high ($(msg layers | grep '^cabbar'))"

msg spawn foot --app-id one >/dev/null
# (alone on its workspace: no gaps round it, Cabpatch's smart gaps)
wait_until windows '^one 1 0 48 '
echo "ok   a window tiled below it"

# the launcher, then the session: one at a time, and the session staying
# (a picture of a white window under it: faded while it's there, by
# Cabpatch's menu_fade, as it takes the keyboard; the session's own veil
# is gone)
if command -v grim >/dev/null && [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
	pixel() { grim -g "$1,$2 1x1" -t ppm - 2>/dev/null | tail -c 3 | od -An -tu1 | awk '{ print $1 }'; }
	# (white by OSC 11, the terminal's background color: as every foot has it)
	printf '#!/bin/sh\nprintf "\\033]11;#ffffff\\007\\033[2J"\nexec sleep 600\n' >"$XDG_RUNTIME_DIR/white.sh"
	chmod +x "$XDG_RUNTIME_DIR/white.sh"
	msg spawn foot --app-id white "$XDG_RUNTIME_DIR/white.sh" >/dev/null
	wait_until windows '^white '
	set -- $(msg windows | grep '^white ')
	X=$(( $3 + $5 / 4 ))
	Y=$(( $4 + $6 - 40 ))
	n=0
	until [ "$(pixel $X $Y)" -gt 200 ]; do
		[ "$n" -lt 50 ] || fail "the white window, white ($(pixel $X $Y) at $X, $Y: $(msg windows))"
		sleep 0.1
		n=$((n + 1))
	done
	msg menu_fade 0.3 >/dev/null
	"$CABBAR" launcher || fail "cabbar launcher, asking the bar"
	wait_until layers '^cabbar-launcher overlay'
	"$CABBAR" session || fail "cabbar session, asking the bar"
	wait_until layers '^cabbar-session overlay'
	n=0
	while msg layers | grep -q '^cabbar-launcher'; do
		[ "$n" -lt 50 ] || fail "the launcher gone when the session's shown: $(msg layers)"
		sleep 0.1
		n=$((n + 1))
	done
	for after in 1 3; do
		sleep $after
		msg layers | grep -q '^cabbar-session overlay' || fail "the session still there after ${after}s: $(msg layers)"
		[ "$(pixel $X $Y)" -lt 128 ] || fail "the session showing after ${after}s: the white window under it faded ($(pixel $X $Y); $(msg menu_fade | tr '\n' ' '); $(msg layers | tr '\n' ';'))"
	done
	echo "ok   the launcher, then the session: one at a time, the session showing and staying"
	# asked again (Super+Shift+e twice): it closes
	"$CABBAR" session || fail "cabbar session again"
	n=0
	while msg layers | grep -q '^cabbar-session'; do
		[ "$n" -lt 50 ] || fail "the session closed when asked again: $(msg layers)"
		sleep 0.1
		n=$((n + 1))
	done
	"$CABBAR" launcher && "$CABBAR" launcher || fail "cabbar launcher twice"
	sleep 1
	! msg layers | grep -q '^cabbar-launcher' || fail "the launcher, asked twice, closed: $(msg layers)"
	echo "ok   asked again, the session and the launcher close (toggled, not stacked)"
	# the windows faded behind the launcher, with animations, and staying so
	msg animations 160 >/dev/null
	"$CABBAR" launcher || fail "cabbar launcher, to fade behind"
	wait_until layers '^cabbar-launcher overlay'
	for after in 0.5 2; do
		sleep $after
		[ "$(msg menu_fade | head -1)" = "0.3 0.3" ] || fail "the windows faded behind the launcher after ${after}s: $(msg menu_fade)"
	done
	"$CABBAR" launcher
	sleep 1
	[ "$(msg menu_fade | head -1)" = "0.3 1.0" ] || fail "the windows solid once it's closed: $(msg menu_fade)"
	msg animations 0 >/dev/null
	echo "ok   the windows faded behind the launcher, staying faded, and solid once it's closed"
	# told by Cabpatch (tell launcher: Super+d in Cabby style), with no program started
	msg tell launcher else spawn touch "$XDG_RUNTIME_DIR/instead" >/dev/null
	wait_until layers '^cabbar-launcher overlay'
	msg tell launcher >/dev/null
	n=0
	while msg layers | grep -q '^cabbar-launcher'; do
		[ "$n" -lt 50 ] || fail "told again, the launcher closed: $(msg layers)"
		sleep 0.1
		n=$((n + 1))
	done
	[ ! -f "$XDG_RUNTIME_DIR/instead" ] || fail "told: the bar did it, nothing else started"
	echo "ok   told by Cabpatch (tell launcher): shown at once, and closed told again"
	pkill -f "foot --app-id white" || true
else
	echo "(no grim, or no D-Bus session: the launcher and session not checked)"
fi

msg spawn "$CABBAR" keys >/dev/null
wait_until layers '^cabbar-keys '
echo "ok   cabbar keys: over everything ($(msg layers | grep '^cabbar-keys'))"

# the control centre's Screenshot, pressed in the bar under Cabpatch: the
# catcher over the screen gone with it (left there, unseen, it took every
# click and the keyboard: the freeze)
if [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
	# (the keys, over everything, closed first: asked again)
	timeout 10 "$CABBAR" keys || true
	n=0
	while msg layers | grep -q '^cabbar-keys'; do
		[ "$n" -lt 50 ] || fail "the keys closed, asked again: $(msg layers)"
		sleep 0.1
		n=$((n + 1))
	done
	timeout 10 "$CABBAR" control || fail "cabbar control, asking the bar"
	wait_until layers '^cabbar-control '
	echo "--- the control centre shown: $(msg layers | tr '\n' ';')"
	set -- $(msg layers | grep '^cabbar-control ')
	sleep 0.5
	command -v grim >/dev/null && [ -n "$SHOTS" ] && grim "$SHOTS/bar-control.png" 2>/dev/null || true
	msg pointer $(( $3 + 300 )) $(( $4 + 100 )) >/dev/null
	echo "--- the pointer at $(msg 'pointer?')"
	msg button down >/dev/null
	msg button up >/dev/null
	n=0
	until msg layers | grep -q '^cabbar-shot overlay'; do
		[ "$n" -lt 60 ] || fail "Screenshot pressed: the chooser shown: $(msg layers | tr '\n' ';'); in the log: $(grep -n 'shot\|control' "$LOG" | tail -8 | tr '\n' ';')"
		sleep 0.1
		n=$((n + 1))
	done
	echo "--- after Screenshot: $(msg layers | tr '\n' ';')"
	pkill -f "cabbar shot" || true
	sleep 0.5
	! msg layers | grep -q '^cabbar-control ' || fail "the control centre gone after Screenshot: $(msg layers)"
	! msg layers | grep -q '^cabbar-away\|^cabbar-catch' || fail "the catcher gone after Screenshot: $(msg layers)"
	echo "ok   the control centre's Screenshot: the control centre and its catcher gone"
fi

# the screenshot's chooser, as the control centre's Screenshot starts it
# (cabpatch spawns "sleep 0.3; cabbar shot"): shown over everything, with
# the keyboard, its card drawn; gone when it's killed, the keyboard back
msg spawn sh -c "sleep 0.3; '$CABBAR' shot" >/dev/null
n=0
until msg layers | grep -q '^cabbar-shot overlay'; do
	[ "$n" -lt 60 ] || fail "the screenshot's chooser, shown: $(msg layers | tr '\n' ';')"
	sleep 0.1
	n=$((n + 1))
done
echo "--- the screenshot's chooser: $(msg layers | grep '^cabbar-shot')"
msg layers | grep '^cabbar-shot' | grep -q keyboard || fail "the chooser has the keyboard: $(msg layers | grep '^cabbar-shot')"
pkill -f "cabbar shot" || true
n=0
while msg layers | grep -q '^cabbar-shot'; do
	[ "$n" -lt 50 ] || fail "the chooser gone: $(msg layers)"
	sleep 0.1
	n=$((n + 1))
done
echo "ok   the screenshot's chooser: over everything, with the keyboard, and gone again"

# the minimal style's bar, a wallpaper, and the menu
msg spawn "$CABBAR" minimal >/dev/null
wait_until layers '^cabbar-minimal top 0 [0-9]* [0-9]* 24$'
echo "ok   cabbar minimal: a plain bar, 24 high ($(msg layers | grep '^cabbar-minimal'))"
msg spawn "$CABBAR" wallpaper "$HERE/wall.png" >/dev/null
wait_until layers '^cabbar-wallpaper background 0 0 '
echo "ok   cabbar wallpaper: behind the windows ($(msg layers | grep '^cabbar-wallpaper'))"
msg spawn "$CABBAR" greeter >/dev/null
n=0
until [ "$(msg layers | grep -c '^cabbar top 0 [0-9]* [0-9]* 48$')" = 2 ]; do
	[ "$n" -lt 100 ] || fail "cabbar greeter: a second bar along the top: $(msg layers)"
	sleep 0.1
	n=$((n + 1))
done
[ -n "$SHOTS" ] && command -v grim >/dev/null && grim -g "0,0 1920x48" "$SHOTS/greeter-bar.png" 2>/dev/null || true
pkill -f "cabbar greeter" || true
echo "ok   cabbar greeter: the login screen's bar"
msg spawn "$CABBAR" menu >/dev/null
wait_until layers '^cabbar-menu overlay .* keyboard'
echo "ok   cabbar menu: along the top, with the keyboard"

msg workspace 2 >/dev/null
sleep 0.5
kill -0 "$(pgrep -f "$CABBAR" | head -1)" 2>/dev/null || fail "cabbar carries on as workspaces change"
echo "ok   cabbar told of changes, and carrying on"
[ "$("$CABBAR" pick-screen)" = "HEADLESS-1" ] || fail "cabbar pick-screen: one screen, that one, nothing shown"
echo "ok   cabbar pick-screen: one screen, chosen at once"

# locked, for real (ext-session-lock); a second can't lock, and says so;
# the first killed, it's still locked (last: it can't be unlocked here,
# with no password to give)
msg spawn "$CABBAR" lock >/dev/null
wait_until "locked?" '^locked$'
[ -n "$SHOTS" ] && command -v grim >/dev/null && grim "$SHOTS/locked.png" 2>/dev/null || true
if "$CABBAR" lock 2>"$XDG_RUNTIME_DIR/second"; then
	fail "a second cablock: it can't lock too"
fi
grep -q "can't be locked" "$XDG_RUNTIME_DIR/second" || fail "a second cablock says why: $(cat "$XDG_RUNTIME_DIR/second")"
pkill -f "$CABBAR lock" || true
sleep 0.5
[ "$(msg "locked?")" = locked ] || fail "cablock killed: still locked: $(msg "locked?")"
echo "ok   cablock: locked, a second one refused, and still locked once it's killed"
echo "all passed"
