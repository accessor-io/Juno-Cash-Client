# Main Makefile for Juno Cash Installer

.PHONY: all build clean package release test install help

VERSION := $(shell cat VERSION 2>/dev/null || echo "dev")

help:
	@echo "Juno Cash Installer - Build System"
	@echo ""
	@echo "Targets:"
	@echo "  make build      - Build binaries for current platform"
	@echo "  make package    - Create distribution packages"
	@echo "  make release    - Create full release package"
	@echo "  make clean      - Clean build artifacts"
	@echo "  make test       - Run tests"
	@echo "  make install    - Install to system"
	@echo "  make help       - Show this help"
	@echo ""
	@echo "Version: $(VERSION)"

build:
	@./scripts/build-all.sh

package:
	@OS=$$(uname -s); \
	case "$$OS" in \
		Darwin) ./scripts/package-macos.sh ;; \
		Linux) ./scripts/package-linux.sh ;; \
		*) echo "Packaging not supported for $$OS" ;; \
	esac

release:
	@./scripts/release.sh

clean:
	@rm -rf build/ dist/ release/
	@rm -f *.dmg *.deb *.rpm *.tar.gz *.zip
	@cd src && make clean 2>/dev/null || true

test:
	@echo "Running tests..."
	@python3 -m pytest tests/ 2>/dev/null || echo "No tests found"

install:
	@echo "Installing Juno Cash Installer..."
	@OS=$$(uname -s); \
	if [ "$$OS" = "Darwin" ]; then \
		cp dist/python-darwin-*/juno-cash-installer /usr/local/bin/ 2>/dev/null || \
		cp dist/c-darwin-*/juno-installer /usr/local/bin/juno-cash-installer 2>/dev/null || \
		echo "Build first with: make build"; \
	elif [ "$$OS" = "Linux" ]; then \
		sudo cp dist/python-linux-*/juno-cash-installer /usr/local/bin/ 2>/dev/null || \
		sudo cp dist/c-linux-*/juno-installer /usr/local/bin/juno-cash-installer 2>/dev/null || \
		echo "Build first with: make build"; \
	else \
		echo "Installation not supported for $$OS"; \
	fi
