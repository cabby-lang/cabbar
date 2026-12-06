#!/bin/sh
# cabbar as the notification server, on the session bus dbus-run-session
# made: run by run.sh as  dbus-run-session -- tests/notifications.sh CABBAR [SHOTS]
CABBAR=$1
SHOTS=${2:-}
call() {
	gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications \
		--method "org.freedesktop.Notifications.$@"
}
shot=""
[ -n "$SHOTS" ] && shot="shot $SHOTS/bar-with-notifications.png;"
CABBY_GUI_SCRIPT="pause 4000; $shot close" "$CABBAR" &
n=0
until gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus \
	--method org.freedesktop.DBus.NameHasOwner org.freedesktop.Notifications 2>/dev/null | grep -q true; do
	[ "$n" -lt 50 ] || { echo "no notification server"; exit 1; }
	sleep 0.1
	n=$((n + 1))
done
call GetServerInformation
call Notify "Music Bus" 0 "" "Recording saved" "Lesson 12, <b>take 3</b>" "[]" "{}" -- 5000
call Notify "Thunderbird" 0 "" "Thursday" "Could we move it?" "['default', '']" "{'urgency': <byte 2>}" -- -1
gdbus monitor --session --dest org.freedesktop.Notifications &
M=$!
sleep 0.5
call CloseNotification 1
sleep 0.5
kill $M
wait
