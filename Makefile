SHELL := /bin/bash
COMPOSE ?= podman-compose
-include .env
export

.PHONY: help env socket up down restart logs status demo demo-down run-once test

help:
	@echo "make env       - create .env from .env.example (sets PODMAN_SOCK for current uid)"
	@echo "make socket    - enable rootless podman.socket"
	@echo "make up        - start Watchtower"
	@echo "make down      - stop Watchtower"
	@echo "make logs      - follow Watchtower logs"
	@echo "make status    - show containers and socket state"
	@echo "make demo      - start labeled demo-web container"
	@echo "make run-once  - run one update check now (debug) and exit"
	@echo "make test      - demo + run-once, then show result"

env:
	@test -f .env || cp .env.example .env
	@sed -i "s#^PODMAN_SOCK=.*#PODMAN_SOCK=/run/user/$$(id -u)/podman/podman.sock#" .env
	@echo ".env ready"

socket:
	./scripts/enable-socket.sh

up:
	$(COMPOSE) up -d

down:
	$(COMPOSE) down

restart: down up

logs:
	podman logs -f watchtower

status:
	@systemctl --user is-active podman.socket || true
	@ls -l $${PODMAN_SOCK} || true
	@podman ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"

demo:
	$(COMPOSE) -f compose.demo.yaml up -d

demo-down:
	$(COMPOSE) -f compose.demo.yaml down

run-once:
	podman run --rm --security-opt label=disable \
	  -e TZ=$${TZ:-Asia/Phnom_Penh} \
	  -e WATCHTOWER_LABEL_ENABLE=$${WATCHTOWER_LABEL_ENABLE:-true} \
	  -e WATCHTOWER_CLEANUP=$${WATCHTOWER_CLEANUP:-true} \
	  -v $${PODMAN_SOCK}:/var/run/docker.sock \
	  $${WATCHTOWER_IMAGE:-docker.io/nickfedor/watchtower}:$${WATCHTOWER_VERSION:-latest} \
	  --run-once --debug

test: demo run-once
	@podman ps --filter name=demo-web --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"
