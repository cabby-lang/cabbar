# cabbar: a bar for Cabpatch, in Cabby.
#
#   make            cabbar, compiled
#   make check      type- and ownership-check it
#   make test       start Cabpatch with no screen, cabbar as its bar, and
#                   check it's where a bar should be (needs cabpatch and foot)
#
# Needs Cabby 1.82.0 or newer (gui panels).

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
