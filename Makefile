MAKEFLAGS += --silent

ZSH := $(shell command -v zsh 2> /dev/null)
# Stop a recipe when a command in a pipe fails.
SHELL := $(ZSH) -o pipefail

BREWFILE := Brewfile
CONFIGS := hammerspoon neovim
GH_URL := https://github.com/vladdoster
HOMEBREW_URL := https://raw.githubusercontent.com/Homebrew/install/HEAD
NPROC = $(shell getconf _NPROCESSORS_ONLN)
# Tracked top-level dirs only, so scratch dirs are never stowed. Docker copies the repo without .git.
PACKAGES := $(or $(shell git -C $(CURDIR) ls-files 2>/dev/null | sed -n 's|^\([^./][^/]*\)/.*|\1|p' | sort -u),$(patsubst %/,%,$(wildcard */)))
# Append the target so `make STOW_OPTS=--verbose=1` keeps it. Without it, stow links into ~/.config.
override STOW_OPTS += --target=$(HOME)

# Use Docker's arch names (amd64, arm64) for local image tags.
CONTAINER_ARCH ?= $(subst aarch64,arm64,$(subst x86_64,amd64,$(shell uname -m)))
CONTAINER_LABEL ?= $(shell git rev-parse --short HEAD)
CONTAINER_NAME = vdoster/dotfiles-$(CONTAINER_ARCH)
CONTAINER_TAG ?= $(CONTAINER_NAME):$(CONTAINER_LABEL)
CONTAINER_TARBALL = $(notdir $(CONTAINER_NAME))-$(CONTAINER_LABEL).tar.gz
CONTAINER_VOLUME = $(notdir $(CONTAINER_NAME))-$(CONTAINER_LABEL)-volume

DOCKER_OPTS = --hostname docker-$(notdir $(CONTAINER_NAME)) \
	--interactive \
	--mount=source=$(CONTAINER_VOLUME),destination=/home

# Print each "target: ## text" line with the awk printf format in $(1).
list-targets = grep -E '^[a-zA-Z_-]+:.*\#\# ' $(firstword $(MAKEFILE_LIST)) | sort \
	| awk -F ':.*\#\# ' '{ printf "$(1)", $$1, $$2 }'

TARGETS := $(shell grep -oE '^[a-zA-Z_-]+:' $(firstword $(MAKEFILE_LIST)) | tr -d ':' | sort -u)
.PHONY: $(TARGETS)

all: help

help: ## Show all Makefile targets
	$(call list-targets,\033[36m%-20s\033[0m %s\n)

# Stow each package alone. A conflict in one package does not stop the other packages.
install: ## Install dotfiles
	for pkg in $(PACKAGES); do stow $(STOW_OPTS) --restow "$$pkg" || echo "==> skipped $$pkg" >&2; done

uninstall: ## Uninstall dotfiles
	stow $(STOW_OPTS) --delete $(PACKAGES)
	echo '==> uninstalled dotfiles'

hammerspoon: destination := $(HOME)/.hammerspoon
neovim: destination := $(HOME)/.config/nvim
hammerspoon: ## Install hammerspoon configuration
neovim: ## Install neovim configuration
$(CONFIGS):
	[ -d "$(destination)" ] || git clone "$(GH_URL)/$@-configuration" "$(destination)"

chsh: ## Set shell to ZSH
	grep -qxF "$(ZSH)" /etc/shells || echo "$(ZSH)" | sudo tee -a /etc/shells > /dev/null
	chsh -s "$(ZSH)" "$$USER"

# NONINTERACTIVE=1 skips the installer's RETURN prompt, but the installer then checks sudo
# with `sudo -n`, which fails on a fresh Mac with no cached credentials ("Insufficient
# permissions to install Homebrew"). On a TTY, cache them first so the check passes.
brew-install: ## Install Homebrew
	$(info ==> installing homebrew)
	[[ ! -t 0 ]] || ! command -v sudo > /dev/null || sudo --validate
	NONINTERACTIVE=1 /bin/bash -c "unset GIT_CONFIG; $$(curl -fsSL $(HOMEBREW_URL)/install.sh)"

brew-uninstall: ## Uninstall Homebrew
	$(info ==> uninstalling homebrew)
	/bin/bash -c "$$(curl -fsSL $(HOMEBREW_URL)/uninstall.sh)"

# No --verbose: in verbose mode brew bundle runs npm with brew's stripped PATH, so npm's
# `#!/usr/bin/env node` fails with "env: node: No such file or directory".
brew-bundle: export HOMEBREW_NO_ENV_HINTS := 1
brew-bundle: ## Install programs defined in Brewfile
	$(info ==> syncing Brewfile packages)
	brew bundle install --file=$(BREWFILE) --force --force-cleanup --zap

brew-nuke: ## DESTRUCTIVE: uninstall every brew/cask package declared in the Brewfile
	read -r "ans?Uninstalls every Brewfile package (incl. git, zsh, python3). Continue? [y/N] " && [[ $$ans == [yY] ]] || exit 1
	brew bundle list --file=$(BREWFILE) --brews --casks | xargs brew uninstall --force --ignore-dependencies --verbose --zap

safari-extensions: ## Install 1password, vimari, grammarly safari extensions
	brew install mas
	mas install 1569813296 1480933944 1462114288

build-neovim: ## Build neovim from source
	$(info ==> building neovim)
	build_dir=$$(mktemp -d) && \
	git clone --depth=1 https://github.com/neovim/neovim "$$build_dir" && \
	make --directory="$$build_dir" --jobs=$(NPROC) CMAKE_BUILD_TYPE=Release CMAKE_INSTALL_PREFIX=$(HOME)/.local install && \
	rm -rf "$$build_dir"

build-stow: ## Build stow from source
	$(info ==> building gnu stow)
	build_dir=$$(mktemp -d) && \
	curl -fsSL https://ftp.gnu.org/gnu/stow/stow-latest.tar.gz | tar -xz --strip-components=1 -C "$$build_dir" && \
	cd "$$build_dir" && ./configure --prefix=$(HOME)/.local && make --jobs=$(NPROC) install && \
	rm -rf "$$build_dir"

docker-build: ## Build docker image
	docker buildx build \
		--label org.opencontainers.image.created="$$(date -u +%FT%TZ)" \
		--load \
		--platform linux/$(CONTAINER_ARCH) \
		--progress plain \
		--pull \
		--tag "$(CONTAINER_TAG)" \
		.
# Docker fills a named volume one time only. Copy the image home over the volume after each build.
# Remove the old dotfiles copy first. Files deleted from the repo then leave the volume.
	docker run \
		--entrypoint sh \
		--mount=source=$(CONTAINER_VOLUME),destination=/mnt/home \
		--rm \
		--user root \
		"$(CONTAINER_TAG)" \
		-c 'rm --force --recursive "/mnt$$HOME/.config/dotfiles" && cp --archive /home/. /mnt/home/'

docker-load: ## Load docker image from tarball
	$(info ==> loading $(CONTAINER_TAG))
	docker load --input "$(CONTAINER_TARBALL)"

docker-save: ## Create tarball of docker image
	docker save "$(CONTAINER_TAG)" | gzip > "$(CONTAINER_TARBALL)"
	echo '==> saved $(CONTAINER_TAG)'

docker-shell: ## Start shell in docker container
	docker run --tty $(DOCKER_OPTS) "$(CONTAINER_TAG)"

release: ## Start the release GitHub Actions workflow
	$(info ==> starting release workflow)
	gh workflow run release.yml --ref main

clean: clean-brew clean-docker ## Clean homebrew and docker resources

clean-brew: ## Clean homebrew caches and stale versions
	brew cleanup --prune=all --scrub --verbose

clean-docker: ## Clean docker resources
	read -r "ans?Removes all unused images, containers, networks, and build cache. Continue? [y/N] " && [[ $$ans == [yY] ]] || exit 1
	docker system prune --all --force

update-readme: ## Update Make targets table in README
	sed -i '' -e '/^|/d' README.md
	{ printf '| Target | Description |\n| --- | --- |\n'; $(call list-targets,| %s | %s |\n); } \
		| uvx --with mdformat-gfm mdformat - >> README.md

# vim: set fenc=utf8 ffs=unix ft=make foldmethod=indent list noet sw=4 ts=4 tw=100:
