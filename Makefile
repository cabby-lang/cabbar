# cabbar: a bar for Cabpatch, in Cabby.
#
#   make            cabbar, compiled
#   make check      type- and ownership-check it, and its style
#   make test       its panels by a script, the notification server, and
#                   Cabpatch with no screen, cabbar its bar (needs cabpatch and foot)
#
# Needs Cabby 1.84.0 or newer (panels that change size while they show, dragging).

CABBY   ?= cabby
SOURCES := $(wildcard src/*.cby)

all: cabbar

cabbar: $(SOURCES)
	$(CABBY) -c src/cabbar.cby -o $@

check:
	$(CABBY) --check src/cabbar.cby
	$(CABBY) --style src/cabbar.cby

test: cabbar
	tests/run.sh ./cabbar

clean:
	rm -f cabbar

.PHONY: all check test clean
