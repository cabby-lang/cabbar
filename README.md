# cabbar

A bar for [Cabpatch](https://github.com/cabby-lang/cabpatch), written in
[Cabby](https://github.com/cabby-lang/cabby): workspaces, the time and the
calendar, a launcher, a control centre (sound, the screen, Wi-Fi,
Bluetooth, the battery, what's playing), notifications, and help with the
keys, in one look: dark cards with round corners, one accent, and icons
drawn in lines of one weight.

## Building

Cabby 1.130.0 or newer (its gui windows as panels, which change size
while they show, SVG icons, screens read and keys typed, a password's dot chosen), with SDL 3:

```
make
```

## Installing it

```
make && sudo make install       # into /usr/local/bin (PREFIX=/usr for /usr/bin)
```

with Cabby, Cabpatch and CabRider installed the same way (Cabpatch's
README has all four in order), so each finds the others by name.
`sudo make uninstall` takes it out again.

## Using it

In Cabpatch's settings, `~/.config/cabpatch/config.cby`:

```
cabpatch.spawn "/path/to/cabbar"
cabpatch.bind "Super+d", "spawn /path/to/cabbar launcher"
cabpatch.bind "Super+slash", "spawn /path/to/cabbar keys"
cabpatch.bind "Super+c", "tell control"
cabpatch.bind "Super+n", "tell bell"
```

(`cabbar control` and `cabbar bell` ask the bar running for them too.)
Super+c opens the control centre and Super+n the notifications, without
the mouse: opened with a key, each takes the keys, its first part ringed;
Tab or the arrows move the ring, Enter presses, Left and Right move a
slider, Escape closes (pressed again, the key closes it too).

Stop any other notification program first (mako, dunst, swaync): cabbar
shows notifications itself.

A bar goes along the top of each screen:

* **Left:** the overview button, then the workspaces, the screen's own in
  blue; a click shows one.
* **Middle:** the time and date; a click opens the calendar (the arrows
  page through the months).
* **Right:** with two or more keyboard layouts, the one typed with (EN,
  ΕΛ, LA, DE, ANG; a click changes it, as Ctrl+Space does); then the
  launcher, the on-screen keyboard, notifications, and the control
  centre's button, which shows Wi-Fi, the sound and the battery.

**The overview** (the bar's left button, or Alt+Tab in Cabpatch's Cabby
style: `tell overview`): the workspaces side by side, a picture of each as
you last saw it, the one you're on in the middle. Left and Right (or the
wheel) bring another to the middle, Enter or a click on the middle one goes
there, 1 to 9 and 0 go straight to one, Escape closes it. The last card is
an empty workspace. The pictures are read from the screen (Cabby's
`gui.snapshot`) a moment after something changes there, small (400 pixels
wide), and kept in memory only; a workspace not seen since the bar started
shows its programs' names instead.

**The on-screen keyboard** (the bar's keyboard button, or `tell keyboard`
bound to a key): a card of keys along the bottom, typing into the window
you were in (it never takes the keyboard itself, and windows make room for
it). Shift, Ctrl, Alt and Super are held for the next key once tapped, and
kept held if tapped twice; a held Backspace or arrow goes on. Its last key
hides it. Its keys are the layout typed with: Greek's letters for Greek
(its accents and breathings as the keyboard's dead keys), ä ö ü ß for
German, and an AltGr key, with what it gives shown on each key, where the
layout has one (Cabby's Latin and Old English: the long vowels, æ þ ð ƿ ċ ġ).

The bar hears from Cabpatch when anything changes (`cabpatch msg
subscribe`), so it's never behind.

The calendar, the control centre and the notifications' list close with
a click anywhere away from them (or on their button again).

**The launcher** (`cabbar launcher`, or the bar's button; the bar keeps
it ready, and `cabbar launcher` asks the bar running to show it, so it
comes at once): its search, over your windows (no veil); before
anything's typed, the programs you've started from it, most first (none
the first time: just the search); type to find one by its name or
command, Up and Down to choose, Enter to start it, Escape to close. It lists the programs
with a .desktop file (yours in ~/.local/share/applications first, then
the system's and Flatpak's), but not those for another desktop
(`OnlyShowIn=GNOME`), those whose program isn't installed, or hidden
ones. Icons come from your icon theme (GTK's setting: Papirus, say), then
hicolor, where programs put their own, SVG or PNG.

**Notifications.** cabbar is the desktop's notification server
(org.freedesktop.Notifications), so `notify-send` and every program's
notifications come to it. Each comes as a card at the top right for five
seconds (or as long as the program asks; an urgent one stays until it's
dismissed), up to three at once. A click on one does what the program
offers first (opens the mail, say); its own buttons, if it has any
(**Reply**, **Call back**), are under it, each doing that; its ✕
dismisses it. The bell shows a
dot for those not seen, and opens the list of them: a click on a card
opens it, all of it and the program's buttons (**Open**, **Reply**...)
with **Mark as read**; **Quiet** holds the popups (urgent ones still
come), and **Clear all** dismisses them all. Each card has the program's
icon (the one it gives, or its own from your icon theme; the bell if it
has none). The list is kept between sessions, in
`~/.local/state/cabbar/notifications.json` (the newest hundred, without
their programs' buttons, as those programs may have gone).

**The control centre** (the status button): tiles for Wi-Fi (through
NetworkManager's `nmcli`), Bluetooth, Quiet and Screenshot (`cabbar shot`'s
chooser, below: the whole screen, a window or an area); the volume
and the screen's brightness as sliders (drag them, click them, or turn
the wheel over them; the speaker icon mutes); what's playing, with its
buttons (any MPRIS player: Spotify, Firefox, mpv...); the battery (or
how long it's been on), the processor, the memory and the disk; what's
printing; and Settings (Cabpatch's config.cby), Lock (cablock, below), Log
out, Restart and Power off, the last three asked twice. It's as high as
what it has to show.

Wi-Fi's and Bluetooth's tiles turn them on and off; the arrow on each
opens its list in the control centre's place (the arrow at the top left,
or Escape, goes back). Wi-Fi's has the networks near, the one joined
first and then the strongest, looked for again every 20 seconds: click
one to join it; one that's secured and not saved asks for its password
(typed in the box, then **Join** or Enter), and asks again if it wasn't
right. Bluetooth's has the devices connected, then paired, then those
found while it's open (put headphones in pairing mode): click one to
connect it (pairing with it first, if it's new), or, connected, to
disconnect it. Joining and connecting are done beside the control
centre, so it never waits for them.

The weather card is what it's like outside now, from
[wttr.in](https://wttr.in) (no key or account): asked for again, beside
the control centre, when what's kept is half an hour old, and at once if
it's clicked. It's where wttr.in finds you, or a place you name in
`~/.config/cabbar/weather`: the place on the first line (`Sydney`,
`New York, USA`, a postcode), and `fahrenheit` on the second for °F and
mph. `cabbar weather` asks for it from a terminal. The card shows once
the weather's been had (it needs `curl`).

**The keys** (`cabbar keys`, bound to Super+slash above): every key
Cabpatch has bound, as a person says it, in groups (Windows,
Workspaces, Screens, Programs and Cabpatch), asked of Cabpatch each time,
so what config.cby binds is there too. Type to find one; Enter does what
the lit one does; Escape closes it.

**The tour** (`cabbar welcome`): Cabpatch's first start, three cards
over the desktop: the keys, the bar, and the settings (in Cabby style:
cabbar and Cabsettings; in the minimal style: its bar and menu, and
config.cby). Each key shown is the one Cabpatch has bound for it, so your
own keys are what it shows. Next (Enter, Right), Back (Left), Skip
(Escape). A first config.cby starts it with `cabbar welcome --first`,
which shows nothing once it's been seen, skipped or not; `cabbar welcome`
shows it again.

**The session** (`cabbar session`): Lock, Log out, Restart and Power
off, a column of cards as the launcher's (the first where its search is),
on what's there, with no veil; Up and Down choose, Enter does it, Escape
or a click outside closes it.

**A wallpaper** (`cabbar wallpaper PICTURE`): the picture behind the
windows on every screen, as big as covers it. Cabpatch's Cabby style
starts it with `~/.config/backgrounds/current_background.jpg`. The picture
made the screen's size is kept in `~/.cache/cabbar`, so after the first
time it shows at once (a new picture, or the same one changed, is made
again).

**The dock** (`cabbar dock`, Cabpatch's Desktop style's): a card along the
bottom of the first screen. The programs kept in it come first, then the
ones running that aren't kept (after a line), then the bin. A dot under a
program means it has windows: the accent's for the one with the keys, faint
if they're all minimised. Click a program to bring its window forward (a
minimised one comes back; click again for its next window), or to start it
if it has none. Right-click to keep it in the dock, or take it out. The bin
opens in CabRider. Its name shows above it while the pointer's on it. The
programs kept are `~/.config/cabby/dock`, a .desktop file's name a line;
the first time, it's the Cabby programs installed. It keeps room of its own,
so a filled window stops above it.

**Desktop icons**: in Cabpatch's Desktop style, the first screen's
wallpaper also has the Desktop folder's files on it (`~/Desktop`, or
wherever xdg-user-dirs says), down from the top right as on a Mac, each with
its kind's icon and its name. Click one to choose it (a long name shows more
of itself then); double-click it to open it (`xdg-open`: a folder in
CabRider); click anywhere else to choose none. They change as the folder
does, and come and go as the style does.

### Cabpatch's minimal style

For Cabpatch's minimal style (as a fresh Sway looks), cabbar has a plainer
side:

* `cabbar minimal`: a bar as Sway's own: the workspaces as boxes, and a
  line of what the computer's doing (`W: home | VOL 64% | BAT 82% |
  2026-12-07 05:50`), in a monospace font, square, in Sway's colors.
* `cabbar menu`: a menu of programs along the top, as dmenu_run: every
  program on PATH, those started from it most recently first; type to
  narrow them, Left and Right to choose, Enter to start one (or what's
  typed, as a command), Escape to close.
* `cabbar menu --session`: the same, of lock, log out, restart and power
  off.
* `cabbar lock`, installed as `cablock` too: the screen locked, as
  swaylock does, in Cabgreet's look: your wallpaper blurred, the time and
  the date, your initial and name, and your password typed on a card
  (checked as logging in checks it: PAM's `cablock` service, which `make
  install` writes as `/etc/pam.d/cablock`). Wrong, the card shakes; right,
  it's unlocked. Cabpatch starts it after five minutes left alone, before
  the computer sleeps, and at Alt+Escape (`cabpatch.idle`); it locks with
  any compositor that has ext-session-lock (Sway's too). If it dies, the
  screens stay locked, and another lock program can take over.
* `cabbar osd volume up` (`down`, `mute`), `cabbar osd brightness up`
  (`down`): the sound or the brightness changed, and a card near the
  bottom of the screen showing it for a moment. Pressed again while it
  shows, the same card moves. Cabpatch's sound and brightness keys run it.
* **Alarms.** The desktop's alarms (Cabby's `desktop.set_alarm`: CabLife's,
  and any program's) are rung by the first screen's bar. At an alarm's
  time, `cabbar alarm FILE` puts a card at the top of the screen over
  everything (a bell, its title and time, **Stop** and **Snooze 5 min**)
  and beeps till one's pressed, ten minutes at most. Enter or Escape
  stops it, S snoozes. One that came due while the computer was off or
  asleep (more than an hour ago) is said as a notification instead:
  missed.
* `cabbar shot`, installed as `cabshot` too: a picture of the screen.
  Over the screen, a card: Area (drag across it), Window (click one),
  Screen; Escape takes none. `cabbar shot screen` takes the whole screen
  at once (Print; Shift+Print is the chooser). Taken by grim, saved in
  Pictures/Screenshots, copied if wl-copy's here, and a notification says
  so.
* `cabbar pick-screen`: which screen to share, for the desktop portal
  (xdg-desktop-portal-wlr: a video call, a browser sharing the screen). A
  card on each screen, lit round its edge: Share prints that screen's name,
  Cancel or Escape nothing. With one screen, that one, with nothing shown.
  Cabpatch's `make install` makes it the portal's chooser in its session.
* The password a program asks for when it needs the administrator (polkit:
  GParted, a software updater, mounting a disk): the first bar is polkit's
  agent for the session, and shows a card saying what's asked, with the
  password typed on it (yours, or root's, as polkit says who can allow it;
  click the line under the message for another). polkit's own helper
  checks it, never cabbar; wrong, it shakes. Cancel or Escape says no. If
  another agent's running (polkit-gnome, from a Sway config), that one
  stays the agent: take its line out to use cabbar's.

Cabpatch's first start asks which style (or `cabpatch --style minimal`,
`--style cabby`), and writes a config.cby that starts the right ones.

### With a screen reader

Everything cabbar draws says what it is to a screen reader (Orca), part
by part (Cabby's `C.part`, from Cabby 1.88): the bar's workspaces, clock,
buttons and status; the launcher's search and each program found, the
chosen one with the keys as Up and Down move; the control centre's
switches (Wi-Fi, Bluetooth, Quiet: on or off, and what they're on), the
volume and brightness sliders, what's playing, the computer's numbers,
the weather and the session's buttons; Wi-Fi's networks and Bluetooth's
devices; the notifications, each card and its buttons, and the popups;
the session menu and the keys help. A screen reader can press any of
them.

With `cabpatch.accessibility true` in Cabpatch's config.cby, the control
centre and the notifications list take the keys as they open, for those
who can't see the mouse: Tab and Down move to the next part, Shift+Tab
and Up to the one before (the screen reader says each), Enter or Space
presses it, Left and Right move a slider, and Escape closes it (in Wi-Fi's
and Bluetooth's lists, it goes back).

## Tests

`make test` runs each panel on its own by a script and clicks it
(tests/panels.cby), and reads them as a screen reader would
(tests/reader.cby, a stand-in for the AT-SPI registry and Orca, on a bus
of its own: the launcher, the control centre with Tab and Enter, the
notifications and the keys); makes cabbar the notification server on a D-Bus
session of its own and sends it notifications with `gdbus`; and starts
Cabpatch with no screen and cabbar as its bar, and checks that it's a bar
along the top that windows tile below, and that `cabbar keys` comes up
over everything. GitHub runs it on Arch, and keeps the pictures it takes.

## When something's wrong

`cabbar --debug`, run from a terminal in your session (after `pkill -x
cabbar`, so it's the only one), is the bar saying on stderr what's done
with the launcher's icons: each time it's shown, which icon each card has
(its file, or why there's none), and, from Cabby
(`CABBY_DEBUG=pictures`), each window opened and hidden, each picture's
texture made, and any picture that couldn't be drawn, with the reason.
`cabbar --debug 2>&1 | tee ~/cabbar-debug.log` keeps it in a file too.

## Still to come

Notifications' pictures sent as their data (the `image-data` hint, as
Firefox and Chrome send a site's), not only as a file or an icon's name;
a weather forecast for the days ahead.
