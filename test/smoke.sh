#!/bin/bash
# Smoke tests for the custom-card-devcontainer image.
# Usage: test/smoke.sh <image>

set -euo pipefail

IMAGE="${1:?usage: smoke.sh <image>}"
MIN_HA_VERSION="2026.11"

fail() {
    echo "FAIL: $*" >&2
    exit 1
}

# A login shell resets PATH and hides the Home Assistant venv, so use a plain
# shell and put the venv first explicitly.
run() {
    docker run --rm --entrypoint bash "${IMAGE}" -c "set -euo pipefail
export PATH=\"\${VIRTUAL_ENV:-/home/vscode/.local/ha-venv}/bin:\${PATH}\"
$1"
}

echo "==> Python 3.14"
run 'python3 --version' | grep -qE '^Python 3\.14\.' || fail "expected Python 3.14"

echo "==> Home Assistant >= ${MIN_HA_VERSION}"
run "python3 - '${MIN_HA_VERSION}' <<'PY'
import sys
from awesomeversion import AwesomeVersion
from homeassistant.const import __version__

minimum = AwesomeVersion(sys.argv[1])
current = AwesomeVersion(__version__)
print(f'Home Assistant {current}')
sys.exit(0 if current >= minimum else 1)
PY" || fail "Home Assistant is older than ${MIN_HA_VERSION}"

echo "==> Marketplace ships with Home Assistant"
run 'test -d "$(python3 -c "import homeassistant, os; print(os.path.dirname(homeassistant.__file__))")/components/marketplace"' \
    || fail "built-in Marketplace integration not found"

echo "==> Node.js, npm and go2rtc"
run 'node --version' | grep -qE '^v26\.' || fail "expected Node.js 26"
run 'npm --version' | grep -qE '^12\.' || fail "expected npm 12"
run 'command -v go2rtc >/dev/null' || fail "go2rtc missing"

echo "==> Scripts are valid"
run 'bash -n /usr/local/bin/container && bash -n /usr/local/bin/hassfest' || fail "script syntax"

echo "==> container setup"
run 'export HASS_CONFIG_DIR=/tmp/ha
export LOVELACE_LOCAL_FILES="my-card.js"
container setup
test -f "${HASS_CONFIG_DIR}/.storage/onboarding"
test -f "${HASS_CONFIG_DIR}/.storage/lovelace_resources"
test ! -d "${HASS_CONFIG_DIR}/custom_components/hacs"
hass --script check_config -c "${HASS_CONFIG_DIR}" >/dev/null
echo "setup OK"' || fail "container setup"

echo "All smoke tests passed"
