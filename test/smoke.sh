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

run() {
    docker run --rm --entrypoint bash "${IMAGE}" -lc "$1"
}

echo "==> Python 3.14"
run 'python3 --version' | grep -qE '^Python 3\.14\.' || fail "expected Python 3.14"

echo "==> Home Assistant >= ${MIN_HA_VERSION}"
run "python3 - <<'PY'
import sys
from awesomeversion import AwesomeVersion
from homeassistant.const import __version__

if AwesomeVersion(__version__) < AwesomeVersion('${MIN_HA_VERSION}'):
    print(f'Home Assistant {__version__} is older than ${MIN_HA_VERSION}')
    sys.exit(1)
print(f'Home Assistant {__version__}')
PY" || fail "Home Assistant is older than ${MIN_HA_VERSION}"

echo "==> Marketplace ships with Home Assistant"
run 'test -d "$(python3 -c "import homeassistant, os; print(os.path.dirname(homeassistant.__file__))")/components/marketplace"' \
    || fail "built-in Marketplace integration not found"

echo "==> Node.js and go2rtc"
run 'node --version' | grep -qE '^v[0-9]+\.' || fail "node not on PATH"
run 'command -v go2rtc >/dev/null' || fail "go2rtc missing"

echo "==> Scripts are valid"
run 'bash -n /usr/local/bin/container && bash -n /usr/local/bin/hassfest' || fail "script syntax"

echo "==> container setup"
run 'set -euo pipefail
export HASS_CONFIG_DIR=/tmp/ha
export LOVELACE_LOCAL_FILES="my-card.js"
container setup
test -f "${HASS_CONFIG_DIR}/.storage/onboarding"
test -f "${HASS_CONFIG_DIR}/.storage/lovelace_resources"
test ! -d "${HASS_CONFIG_DIR}/custom_components/hacs"
hass --script check_config -c "${HASS_CONFIG_DIR}" >/dev/null
echo "setup OK"' || fail "container setup"

echo "All smoke tests passed"
