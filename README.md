# cabbar

A bar for [Cabpatch](https://github.com/cabby-lang/cabpatch), written in
[Cabby](https://github.com/cabby-lang/cabby): workspaces, the time and the
calendar, a launcher, a control centre (sound, the screen, Wi-Fi,
Bluetooth, the battery, what's playing), notifications, and help with the
keys, in one look: dark cards with round corners, one accent, and icons
drawn in lines of one weight.

## Building

Cabby 1.82.0 or newer (its gui windows as panels), with SDL 3:

```
make
```

## Using it

In Cabpatch's settings, `~/.config/cabpatch/config.cby`:

```
cabpatch.spawn "/path/to/cabbar"
cabpatch.bind "Super+d", "spawn /path/to/cabbar launcher"
```

A bar goes along the top of each screen:

* **Left:** the workspaces, the screen's own in blue; a click shows one.
* **Middle:** the time and date; a click opens the calendar (the arrows
  page through the months).
* **Right:** the launcher, the on-screen keyboard, notifications, and the
  control centre's button, which shows Wi-Fi, the sound and the battery.

The bar hears from Cabpatch when anything changes (`cabpatch msg
subscribe`), so it's never behind.

**The launcher** (`cabbar launcher`, or the bar's button): the programs
started most come first; type to find one by its name or command, Up and
Down to choose, Enter to start it, Escape to close.

## Tests

`make test` starts Cabpatch with no screen and cabbar as its bar, and
checks that it's a bar along the top that windows tile below. GitHub runs
it on Arch.

## Still to come

The control centre, notifications (cabbar as the notification server),
and keybinding help.
