# custom-card-devcontainer

A devcontainer for developing and testing Home Assistant custom cards.

## Features

- Latest Home Assistant installed from PyPI (2026.11 or newer, on Python 3.14)
- The built-in [Marketplace](https://www.hacs.xyz/docs/marketplace/) — HACS is no longer installed as a custom integration
- Node.js 26 LTS, npm 12 and corepack via nvm for building and bundling cards, pinned in the `Dockerfile`
- Fast Python dependency installation via [uv](https://github.com/astral-sh/uv)
- go2rtc for full Home Assistant media support
- Compatible with GitHub Codespaces and VS Code Dev Containers

## Home Assistant Marketplace

Home Assistant 2026.11 ships HACS as the built-in Marketplace integration, and blocks the HACS custom integration on that version and newer. The container therefore no longer installs HACS; the Marketplace is available out of the box under **Settings** > **Marketplace**.

## Usage

### GitHub Codespaces / VS Code Dev Containers

This repository includes a `.devcontainer/devcontainer.json` you can use directly or adapt for your own project.

The image is published to the [GitHub Container Registry](https://ghcr.io/custom-cards/custom-card-devcontainer) on every tagged release. Images are tagged with the full version (`1.2.3`), minor version (`1.2`), and `latest`.

Published images are multi-architecture and include `linux/amd64` and `linux/arm64`.

For reproducible environments, pin to a specific version tag:

```bash
docker pull ghcr.io/custom-cards/custom-card-devcontainer:1.2.3
```

### Beta / pre-release images

Pre-release tags (e.g. `v1.2.3-beta.1`) are published with the exact version and a floating `beta` tag. The `latest` tag is **not** updated for pre-releases.

To test a beta image, use the `beta` tag or pin to the exact pre-release version:

```bash
docker pull ghcr.io/custom-cards/custom-card-devcontainer:beta
docker pull ghcr.io/custom-cards/custom-card-devcontainer:1.2.3-beta.1
```

For your own custom card project, add a `.devcontainer/devcontainer.json`:

```json
{
  "image": "ghcr.io/custom-cards/custom-card-devcontainer:1.2.3",
  "forwardPorts": [8123],
  "postCreateCommand": "container setup",
  "remoteUser": "vscode",
  "mounts": [
    "source=${localWorkspaceFolder},target=/config/www/workspace,type=bind,consistency=cached"
  ],
  "runArgs": ["--env-file", "${localWorkspaceFolder}/.env"]
}
```

### Docker

```bash
docker run --rm -it \
    -p 8123:8123 \
    -v $(pwd):/config/www/workspace \
    -e LOVELACE_LOCAL_FILES="my-card.js" \
    ghcr.io/custom-cards/custom-card-devcontainer
```

## Environment Variables

| Name | Description | Default |
|------|-------------|---------|
| `HASS_USERNAME` | Username of the default Home Assistant user | `dev` |
| `HASS_PASSWORD` | Password of the default Home Assistant user | `dev` |
| `HASS_CONFIG_DIR` | Home Assistant configuration directory used by `container` and `hassfest` | `/config` |
| `LOVELACE_LOCAL_FILES` | Space-separated list of filenames in `$HASS_CONFIG_DIR/www/workspace` to register as Lovelace resources | Empty |
| `LOVELACE_REMOTE_FILES` | Space-separated list of full URLs for remotely served Lovelace resources (e.g. a local dev server) | Empty |
| `HASSFEST_REF` | Home Assistant git tag or branch that `hassfest` validates against | The Home Assistant version installed in the image |
| `HASSFEST_WORKSPACE` | Repository root that `hassfest` discovers integrations in | `$HASS_CONFIG_DIR/www/workspace` |
| `HASSFEST_CORE_PATH` | Where the Home Assistant source for `hassfest` is cloned | `/usr/src/homeassistant` |

### HASS_CONFIG_DIR

Point Home Assistant at a config directory inside your workspace instead of `/config`. This avoids bind-mounting a config folder, so the devcontainer also works with **Dev Containers: Clone Repository in Container Volume**, where `${localWorkspaceFolder}` is not a path on the host.

```json
"containerEnv": {
  "HASS_CONFIG_DIR": "${containerWorkspaceFolder}/.devcontainer/config"
}
```

### LOVELACE_LOCAL_FILES

Use this for the card file(s) you are actively developing. The files must be present in your workspace, which is mounted at `$HASS_CONFIG_DIR/www/workspace` (`/config/www/workspace` by default).

```
LOVELACE_LOCAL_FILES="my-card.js other-card.js"
```

### LOVELACE_REMOTE_FILES

Use this for resources served by a separate process (e.g. a Webpack or Rollup dev server). Provide full URLs including host and port.

```
LOVELACE_REMOTE_FILES="http://localhost:5000/my-card.js http://localhost:5001/other-card.js"
```

## Container Script

| Command | Description |
|---------|-------------|
| `container` | Set up Home Assistant and launch it |
| `container setup` | Perform setup (config, user, Lovelace resources) without launching |
| `container launch` | Launch Home Assistant with `hass -c $HASS_CONFIG_DIR -v` |

## hassfest

If you are also developing a custom integration, you can validate it with:

```bash
hassfest
```

This clones the Home Assistant source on first run (into `/usr/src/homeassistant`), installs the `hassfest` package and its CI-only dependencies into the Home Assistant venv, and validates the integrations it finds. It looks in the same places as the official action: a workspace root that is an integration, and `custom_components/<domain>/manifest.json` in both the workspace and `$HASS_CONFIG_DIR`.

It validates against the Home Assistant version in the image, so a core branch that has moved on does not fail an integration you released against an older version. Set `HASSFEST_REF` to use another tag or branch; the source is re-cloned when the ref changes. Nothing is cloned when there is nothing to validate.

In CI, prefer the official [hassfest action](https://github.com/home-assistant/actions/tree/master/hassfest). The Marketplace catalog requires it for integrations, together with the HACS action:

```yaml
- uses: home-assistant/actions/hassfest@master
```

## Testing

`test/smoke.sh <image>` runs the smoke tests against a built image (Python and Home Assistant versions, built-in Marketplace, `container setup`, and configuration validation). The build and release workflows run it before an image is published.
