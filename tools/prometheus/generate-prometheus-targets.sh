#!/bin/bash

SCRIPTDIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd )"
BASEDIR=$(dirname $(dirname "$SCRIPTDIR"))

# Either local.guestlist or <hostname>.guestlist will be copied into this file (or an empty guestlist will be used)
GUESTLIST_FILENAME="$BASEDIR/tools/prometheus/guestlist.libsonnet"

# File based discovery
PROMETHEUS_SD_FOLDER="/san/mata/prometheus-target-config"
JSONNET_SOURCE="$BASEDIR/tools/prometheus/targets.jsonnet"

# HTTP based discovery
JSONNET_HTTP_DISCOVERER_SOURCE="$BASEDIR/tools/prometheus/http-discoverer.jsonnet"
HTTP_DISOVERER_CONFIG="/san/mata/http-discoverer.json"

if [ -e "$BASEDIR/local.guestlist" ]; then
  cp "$BASEDIR/local.guestlist" $GUESTLIST_FILENAME
  echo "'local.guestlist' was used."
elif [ -e "$BASEDIR/deploy/known-hosts/$(hostname).guestlist" ]; then
  cp "$BASEDIR/deploy/known-hosts/$(hostname).guestlist" "$GUESTLIST_FILENAME"
  echo "No 'local.guestlist' file found. 'deploy/known-hosts/$(hostname).guestlist' was used."
else
  cp "$BASEDIR/tools/prometheus/empty.guestlist" "$GUESTLIST_FILENAME"
  echo "Neither 'local.guestlist' nor 'deploy/known-hosts/$(hostname).guestlist' found. Using an empty guestlist."
fi

# Now run Jsonnet to create actual Prometheus target files into the designated folder
jsonnet -m $PROMETHEUS_SD_FOLDER $JSONNET_SOURCE

# Now run Jsonnet to create http discoverer config
jsonnet --ext-str HOSTNAME=$(hostname) --ext-str PROFILES=${PROFILES} -o $HTTP_DISOVERER_CONFIG $JSONNET_HTTP_DISCOVERER_SOURCE 