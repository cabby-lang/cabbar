# cabbar: a bar for Cabpatch, in Cabby.
#
#   make            cabbar, compiled
#   make check      type- and ownership-check it, and its style
#   make test       its panels by a script, the notification server, and
#                   Cabpatch with no screen, cabbar its bar (needs cabpatch and foot)
#   make install    into $(PREFIX)/bin (/usr/local/bin), with cablock (cabbar
#                   lock) and cabshot (cabbar shot) beside it, and its PAM service (/etc/pam.d/cablock,
#                   as swaylock's: logging in's rules)
#   make uninstall  takes it out again
#
# Needs Cabby 1.99.0 or newer (Cabby's icon theme: the settings library; the on-screen keyboard in any layout: gui.layout_keys, type_key_in; D-Bus calls answered later; the lock layer,
# secrets.begin_login_check; the
# look; SVG icons, images.load_fitted; panels that
# change size while they show, dragging).

CABBY   ?= cabby
PREFIX  ?= /usr/local
SOURCES := $(wildcard src/*.cby)

all: cabbar

cabbar: $(SOURCES)
	$(CABBY) -c src/cabbar.cby -o $@

check:
	$(CABBY) --check src/cabbar.cby
	$(CABBY) --style src/cabbar.cby

test: cabbar
	tests/run.sh ./cabbar

install: cabbar
	install -Dm755 cabbar $(DESTDIR)$(PREFIX)/bin/cabbar
	ln -sf cabbar $(DESTDIR)$(PREFIX)/bin/cablock
	ln -sf cabbar $(DESTDIR)$(PREFIX)/bin/cabshot
	@if [ ! -f $(DESTDIR)/etc/pam.d/cablock ]; then \
		mkdir -p $(DESTDIR)/etc/pam.d; \
		if [ -f /etc/debian_version ]; then echo "@include common-auth" > $(DESTDIR)/etc/pam.d/cablock; \
		else echo "auth include login" > $(DESTDIR)/etc/pam.d/cablock; fi; \
		echo "/etc/pam.d/cablock: how cablock checks your password (as logging in does)"; \
	fi

uninstall:
	rm -f $(DESTDIR)$(PREFIX)/bin/cabbar $(DESTDIR)$(PREFIX)/bin/cablock $(DESTDIR)$(PREFIX)/bin/cabshot

clean:
	rm -f cabbar

.PHONY: all check test install uninstall clean

# A newer Cabby: the programs built again with it. Each carries Cabby's
# runtime inside it, so a fix in Cabby (a library's, the gui's) reaches a
# program only when it's built again, not when only Cabby is.
CABBY_BUILT := $(firstword $(shell command -v $(CABBY) 2>/dev/null))
cabbar: $(CABBY_BUILT)
