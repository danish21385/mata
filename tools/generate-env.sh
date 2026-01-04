#!/bin/bash

SCRIPTDIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd )"
BASEDIR=$(dirname "$SCRIPTDIR")

envcat \
  "$BASEDIR/deploy/defaults.env" \
  "$BASEDIR/deploy/bom.env" \
  "$("$SCRIPTDIR/get-profiles.sh")" \
  "$BASEDIR/deploy/known-hosts/$(hostname).env" \
  "$BASEDIR/local.env" \
| "$BASEDIR/tools/sortenv.py" \
> "$BASEDIR/.env"

# Auto-generate PUBLIC_HOSTNAME
echo "PUBLIC_HOSTNAME=$(hostname)" >> .env

# Auto-generate COMPOSE_PROFILES from PROFILES
profiles=$(grep -E '^PROFILES=' "$BASEDIR/.env" | cut -d '=' -f 2-)
if [ -n "$profiles" ]; then
  echo "COMPOSE_PROFILES=$profiles" >> "$BASEDIR/.env"
fi
