# Makefile for Juno Cash Installer (C/GTK version)

CC = gcc
CFLAGS = -Wall -Wextra -std=c11 -O2
LDFLAGS = 

# Platform detection
UNAME_S := $(shell uname -s)
UNAME_M := $(shell uname -m)

# GTK and dependencies
GTK_CFLAGS = $(shell pkg-config --cflags gtk+-3.0 libcurl json-c 2>/dev/null)
GTK_LIBS = $(shell pkg-config --libs gtk+-3.0 libcurl json-c 2>/dev/null)

# Platform-specific flags
ifeq ($(UNAME_S),Darwin)
    # macOS
    CFLAGS += -framework CoreFoundation
    TARGET = juno-installer-macos
else ifeq ($(UNAME_S),Linux)
    # Linux
    TARGET = juno-installer-linux
else ifeq ($(OS),Windows_NT)
    # Windows (MSYS2/MinGW)
    TARGET = juno-installer.exe
    LDFLAGS += -static-libgcc
else
    TARGET = juno-installer
endif

# Check if pkg-config dependencies are available
CHECK_DEPS = @echo "Checking dependencies..."; \
    if ! pkg-config --exists gtk+-3.0 libcurl json-c 2>/dev/null; then \
        echo "ERROR: Required dependencies not found!"; \
        echo ""; \
        echo "Please install:"; \
        echo "  Linux (Ubuntu/Debian): sudo apt-get install libgtk-3-dev libcurl4-openssl-dev libjson-c-dev"; \
        echo "  Linux (Fedora): sudo dnf install gtk3-devel libcurl-devel json-c-devel"; \
        echo "  Linux (Arch): sudo pacman -S gtk3 libcurl json-c"; \
        echo "  macOS: brew install gtk+3 curl json-c pkg-config"; \
        echo "  Windows: Use MSYS2 and install: pacman -S mingw-w64-x86_64-gtk3 mingw-w64-x86_64-curl mingw-w64-x86_64-json-c"; \
        exit 1; \
    fi

.PHONY: all clean check-deps install

all: check-deps $(TARGET)

check-deps:
	$(CHECK_DEPS)

$(TARGET): juno-installer.c
	@echo "Building $(TARGET)..."
	$(CC) $(CFLAGS) $(GTK_CFLAGS) -o $(TARGET) juno-installer.c $(GTK_LIBS) $(LDFLAGS)
	@echo "Build complete: $(TARGET)"

clean:
	rm -f juno-installer juno-installer-macos juno-installer-linux juno-installer.exe
	rm -f *.o

install: $(TARGET)
	@echo "Installing $(TARGET)..."
	@echo "Copy to desired location manually or add install logic here"

# Help target
help:
	@echo "Juno Cash Installer Build System"
	@echo ""
	@echo "Targets:"
	@echo "  all       - Build the installer (default)"
	@echo "  clean     - Remove built files"
	@echo "  check-deps- Check if dependencies are installed"
	@echo "  install   - Install the built binary"
	@echo "  help      - Show this help message"
	@echo ""
	@echo "Dependencies:"
	@echo "  - GTK+ 3.0"
	@echo "  - libcurl"
	@echo "  - json-c"
	@echo ""
	@echo "Platform: $(UNAME_S) $(UNAME_M)"
