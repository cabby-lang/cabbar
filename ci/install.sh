#!/bin/sh
# What cabbar's tests need, on Arch: Cabby's build (with SDL 3 for gui),
# Cabpatch's (wlroots), foot, a font, Mesa's software OpenGL, and a D-Bus
# session (dbus-run-session) with gdbus, to test the notification server.
set -eu
pacman -Syu --noconfirm --needed base-devel clang llvm git libffi pkgconf sdl3 \
	wlroots0.20 wayland wayland-protocols libxkbcommon foot ttf-dejavu mesa procps-ng dbus glib2 grim gdb
