.PHONY: all test test-squirrel test-python test-native clean lint help

# Debian/Ubuntu ship the interpreter as squirrel3; Homebrew ships it as sq.
SQ ?= $(shell command -v sq 2>/dev/null || command -v squirrel3 2>/dev/null || echo sq)
PYTHON ?= python3
CXX ?= clang++

# Prefer pkg-config (Debian/Ubuntu libsquirrel-dev provides squirrel3.pc);
# otherwise fall back to a Homebrew-style prefix.
ifneq ($(shell pkg-config --exists squirrel3 2>/dev/null && echo yes),)
SQUIRREL_CFLAGS ?= $(shell pkg-config --cflags squirrel3)
SQUIRREL_LIBS ?= $(shell pkg-config --libs squirrel3)
else
SQUIRREL_PREFIX ?= /opt/homebrew
SQUIRREL_CFLAGS ?= -I$(SQUIRREL_PREFIX)/include
SQUIRREL_LIBS ?= -L$(SQUIRREL_PREFIX)/lib -lsquirrel -lsqstdlib
endif

CXXFLAGS ?= -std=c++20 -O3 -Wall -Wextra
LDFLAGS ?=

all: test

lint:
	$(PYTHON) scripts/test_lint_no_em_dashes.py
	$(PYTHON) scripts/lint_no_em_dashes.py

test: test-squirrel test-python

test-squirrel:
	@echo "=== Running Squirrel Test Suite ==="
	$(SQ) tests/test_runner.nut

test-python:
	@echo "=== Running Python Integration Suite ==="
	SQ="$(SQ)" $(PYTHON) -m unittest discover -s tests -p "test_*.py"

bin:
	mkdir -p bin

native: bin
	@if [ -f native/src/main.cpp ]; then \
		echo "=== Compiling Spigot Native Runner ==="; \
		$(CXX) $(CXXFLAGS) -Inative/include $(SQUIRREL_CFLAGS) native/src/*.cpp $(LDFLAGS) $(SQUIRREL_LIBS) -o bin/spigot_native; \
	fi

clean:
	rm -rf bin build *.o *.a *.dylib test_output out.cnut
	find . -type d -name "__pycache__" -exec rm -rf {} +

help:
	@echo "Spigot Build Targets:"
	@echo "  make test          Run all Squirrel and Python test suites"
	@echo "  make test-squirrel Run pure Squirrel test suite"
	@echo "  make test-python   Run Python integration tests"
	@echo "  make native        Compile optional C++ native acceleration binary"
	@echo "  make lint          Run em-dash and code style linters"
	@echo "  make clean         Clean build artifacts and temporary files"
