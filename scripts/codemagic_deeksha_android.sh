#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
if [[ ${DEEKSHA_PUBLISH_TO_PLAY:-false} == true ]]; then
  if [[ ${CM_BRANCH:-} != main ]]; then
    echo "Deeksha's Play upload workflow requires the main branch." >&2
    exit 1
  fi
  latest=$(google-play get-latest-build-number --package-name com.twilight.deeksha)
  if [[ ! $latest =~ ^[0-9]+$ ]]; then
    echo "Could not determine the existing Google Play version code." >&2
    exit 1
  fi
  export BUILD_NUMBER=$((latest + 1))
else
  # A build-only artifact does not reserve a Google Play version code.
  export BUILD_NUMBER=${DEEKSHA_PREVIEW_BUILD_NUMBER:-${BUILD_NUMBER:-1}}
fi

python3 - <<'PY'
import base64
import json
import os
from pathlib import Path

app = Path('apps/deeksha')
firebase = base64.b64decode(os.environ['DEEKSHA_GOOGLE_SERVICES_JSON_BASE64'].strip(), validate=True)
config = json.loads(firebase)
if not any(
    client.get('client_info', {}).get('android_client_info', {}).get('package_name')
    == 'com.twilight.deeksha'
    for client in config.get('client', [])
):
    raise SystemExit('Firebase configuration has no Deeksha Android client.')
(app / 'android/app/google-services.json').write_bytes(firebase)

signing = {
    'storeFile': os.environ['CM_KEYSTORE_PATH'],
    'storePassword': os.environ['CM_KEYSTORE_PASSWORD'],
    'keyAlias': os.environ['CM_KEY_ALIAS'],
    'keyPassword': os.environ['CM_KEY_PASSWORD'],
}
def property_value(value):
    units = value.encode('utf-16-be')
    return ''.join(f'\\u{units[i:i+2].hex()}' for i in range(0, len(units), 2))

(app / 'android/key.properties').write_text(
    ''.join(f'{key}={property_value(value)}\n' for key, value in signing.items())
)

token = os.environ['DEEKSHA_MIXPANEL_PROJECT_TOKEN']
if not token or any(character in token for character in '\r\n'):
    raise SystemExit('Expected a nonempty Deeksha Mixpanel project token.')
(app / '.env').write_text(
    f'DEEKSHA_MIXPANEL_PROJECT_TOKEN={token}\n'
    'DEEKSHA_MIXPANEL_SERVER_URL=https://api-eu.mixpanel.com\n'
)
PY

if [[ -n ${DEEKSHA_API_BASE_URL:-} ]]; then
  export API_BASE_URL=$DEEKSHA_API_BASE_URL
fi
FLUTTER_BIN=flutter make build-aab APP=deeksha
