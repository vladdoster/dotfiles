# syntax=docker/dockerfile:1

ARG UBUNTU_VERSION=26.04

FROM ubuntu:${UBUNTU_VERSION}

LABEL org.opencontainers.image.title="dotfiles"
LABEL org.opencontainers.image.source="https://github.com/vladdoster/dotfiles"
LABEL org.opencontainers.image.url="http://dotfiles.vdoster.com/"
LABEL org.opencontainers.image.description="Containerized dotfiles environment"
LABEL org.opencontainers.image.licenses="GPL-3.0-only"

ARG TARGETARCH
ARG USER
ARG USER_ID=1001

ENV USER=${USER:-dotfiles}
ENV HOME=/home/${USER}

ENV CLICOLOR=1
ENV TERM=xterm-256color

# Keep downloaded packages so the apt cache mounts below can reuse them.
RUN rm -f /etc/apt/apt.conf.d/docker-clean \
 && echo 'Binary::apt::APT::Keep-Downloaded-Packages "true";' >/etc/apt/apt.conf.d/keep-cache

# Homebrew on Linux needs build-essential, curl, file, git and procps. install.zsh needs zsh and make.
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get update --quiet=2 \
 && DEBIAN_FRONTEND=noninteractive apt-get install --assume-yes --no-install-recommends --quiet=2 \
  build-essential ca-certificates curl file git locales procps sudo zsh

RUN sed -i -e 's/# en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen && \
    echo 'LANG="en_US.UTF-8"'>/etc/default/locale && \
    dpkg-reconfigure --frontend=noninteractive locales && \
    update-locale LANG=en_US.UTF-8

# Passwordless sudo lets the Homebrew installer and the interactive shell install packages.
RUN groupadd --gid ${USER_ID} ${USER} \
 && useradd \
  --create-home \
  --gid ${USER_ID} --groups sudo \
  --home-dir ${HOME} \
  --shell "$(which zsh)" \
  --uid ${USER_ID} \
  ${USER} \
 && echo "${USER} ALL=(ALL) NOPASSWD:ALL" >>/etc/sudoers \
 && passwd --delete ${USER} \
 && chown --recursive ${USER} ${HOME}

USER ${USER}
WORKDIR ${HOME}

# BuildKit creates the parents of a cache mount as root. Create them as the user first.
RUN mkdir -p .cache go/pkg

# Copy only the bundle inputs first. A dotfile change then reuses the cached Homebrew layer.
COPY --link --chown=${USER_ID}:${USER_ID} install.zsh Makefile Brewfile ${HOME}/.config/dotfiles/
# Keep download and build caches out of the image. Rebuilds reuse them.
# One Homebrew cache per arch: a parallel build's `brew cleanup` deletes the other's partial downloads.
RUN --mount=type=cache,id=homebrew-${TARGETARCH},target=${HOME}/.cache/Homebrew,uid=${USER_ID},gid=${USER_ID} \
    --mount=type=cache,target=${HOME}/.cache/go-build,uid=${USER_ID},gid=${USER_ID} \
    --mount=type=cache,target=${HOME}/.cache/uv,uid=${USER_ID},gid=${USER_ID} \
    --mount=type=cache,target=${HOME}/go/pkg/mod,uid=${USER_ID},gid=${USER_ID} \
    zsh .config/dotfiles/install.zsh --only brew,bundle

# Set PATH after the brew step. If PATH already has the prefix, `brew shellenv` prints nothing.
# install.zsh only runs brew::env in the brew and bundle sections, so the stow step needs this.
ENV PATH=/home/linuxbrew/.linuxbrew/bin:/home/linuxbrew/.linuxbrew/sbin:${PATH}

# .dockerignore drops .git, so skip the clone section.
COPY --link --chown=${USER_ID}:${USER_ID} . ${HOME}/.config/dotfiles/
RUN zsh .config/dotfiles/install.zsh --only stow,extras

CMD ["zsh","--login"]

# vim:syn=dockerfile:ft=dockerfile:fo=croql:sw=2:sts=2
