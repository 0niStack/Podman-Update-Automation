# watchtower-podman

Automatic container image updates with [Watchtower](https://github.com/nickfedor/watchtower)
(maintained fork of containrrr/watchtower) running on **Podman**.

Watchtower speaks the Docker API. Podman exposes a compatible API through
`podman.socket`, so we mount that socket where Watchtower expects `/var/run/docker.sock`.

## Layout

```
.env.example        settings (timezone, schedule, socket path, notifications)
compose.yaml        Watchtower service
compose.demo.yaml   demo nginx container opted in via label
Makefile            helper targets
scripts/enable-socket.sh
```

## Quick start (rootless)

```bash
make env        # creates .env, sets PODMAN_SOCK for your uid
make socket     # systemctl --user enable --now podman.socket (+ linger)
make up         # start Watchtower
make logs
```

Rootful instead: `./scripts/enable-socket.sh --root`, set
`PODMAN_SOCK=/run/podman/podman.sock` and run with sudo.

## Opt containers in

`WATCHTOWER_LABEL_ENABLE=true` means only labeled containers are updated:

```bash
podman run -d --name myapp \
  --label com.centurylinklabs.watchtower.enable=true \
  docker.io/library/nginx:latest
```

In compose:
```yaml
labels:
  - com.centurylinklabs.watchtower.enable=true
```

## Test

```bash
make test       # starts demo-web, runs one Watchtower check with --debug
```

Look for `Found new ... image` / `Session done` in the output. If the image is
already current you will see `Scanned=1 Updated=0`, which is correct.

## Settings

| Variable | Purpose |
|---|---|
| `WATCHTOWER_SCHEDULE` | 6-field cron (default daily 04:00). Do not combine with POLL_INTERVAL |
| `WATCHTOWER_CLEANUP` | remove old images after update |
| `WATCHTOWER_LABEL_ENABLE` | opt-in mode |
| `WATCHTOWER_MONITOR_ONLY` | log/notify only, no restart |
| `WATCHTOWER_NOTIFICATION_URL` | shoutrrr URL, e.g. Telegram |

## Notes and limits

- Use fully qualified image names (`docker.io/...`).
- SELinux hosts: `security_opt: label=disable` is required for the socket mount.
- Watchtower recreates containers through the API. Do not use it on containers managed by
  Quadlet / `podman generate systemd` units, and be careful with pods: some Podman-specific
  settings may not be preserved. Test on a non-critical container first.
- Pin `WATCHTOWER_VERSION` to a tested tag for production.

## Podman-native alternative (Quadlet)

For systemd-managed containers, `podman auto-update` is the more reliable approach:

```ini
# ~/.config/containers/systemd/myapp.container
[Container]
Image=docker.io/library/nginx:latest
AutoUpdate=registry
PublishPort=8080:80

[Install]
WantedBy=default.target
```

```bash
systemctl --user daemon-reload
systemctl --user start myapp
systemctl --user enable --now podman-auto-update.timer
podman auto-update --dry-run
```
