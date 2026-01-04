#!/bin/bash

# Searches:
#   - deploy/<hostname>.env
#   - local.env
# for a PROFILES variable (latter overrides former)
# then returns an array of all corresponding profile environment files (if found)
# prints not found profiles to stderr with a WARNING message

SCRIPTDIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd )"
BASEDIR=$(dirname "$SCRIPTDIR")

envcat "$BASEDIR"/deploy/known-hosts/$(hostname).env local.env \
| grep -o 'PROFILES=[^ ]*' \
| sed 's/PROFILES=//' \
| tr ',' '\n' \
| xargs -I % sh -c "[ -e \"$BASEDIR\"/deploy/profiles/%.env ] && echo % || (echo '! WARNING ! Env file not found for profile: %' >&2)" \
| sed "s~^~$BASEDIR/deploy/profiles/~" \
| sed 's/$/.env/'
