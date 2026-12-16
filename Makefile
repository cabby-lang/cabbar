# cabbar: a bar for Cabpatch, in Cabby.
#
#   make            cabbar, compiled
#   make check      type- and ownership-check it, and its style
#   make test       its panels by a script, the notification server, and
#                   Cabpatch with no screen, cabbar its bar (needs cabpatch and foot)
#   make install    into $(PREFIX)/bin (/usr/local/bin)
#   make uninstall  takes it out again
#
# Needs Cabby 1.93.0 or newer (the look; SVG icons, images.load_fitted; panels that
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

uninstall:
	rm -f $(DESTDIR)$(PREFIX)/bin/cabbar

clean:
	rm -f cabbar

.PHONY: all check test install uninstall clean
