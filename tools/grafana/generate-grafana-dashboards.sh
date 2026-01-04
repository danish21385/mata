#!/bin/bash

SCRIPTDIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd )"
BASEDIR=$(dirname $(dirname "$SCRIPTDIR"))

GRAFANA_DASHBOARD_SOURCE="$SCRIPTDIR/dashboards"
GRAFANA_DASHBOARD_OPT_SOURCE="$SCRIPTDIR/dashboards-opt"
GRAFANA_DASHBOARD_PROVISIONING_FOLDER="/san/mata/grafana-dashboard-config"

# Prepare config from .env
DO_SCRATCH=true
OPT_IN=()
if [ -f "$BASEDIR/.env" ]; then
  source "$BASEDIR/.env"
  if [ "$MATA_GRAFANA_DASHBOARD_SCRATCH" = "0" ]; then
    DO_SCRATCH=false
  fi
  if [ ! -z "$MATA_GRAFANA_DASHBOARD_OPT_IN" ]; then
    IFS=',' read -r -a OPT_IN <<< "$MATA_GRAFANA_DASHBOARD_OPT_IN"
  fi
fi

# Conditionally erase current dashboard state in order to start from scratch
if [ "$DO_SCRATCH" = true ]; then
  echo "Erasing current dashboards before deploying new ones..."
  echo "To override this behaviour please set the environment variable" \
       "MATA_GRAFANA_DASHBOARD_SCRATCH to 0"
  rm -rf "$GRAFANA_DASHBOARD_PROVISIONING_FOLDER"/*
  if [ "$(ls -A "$GRAFANA_DASHBOARD_PROVISIONING_FOLDER"/)" ]; then
    echo "WARNING: Could not scratch all dashboard files because of permission issues:"
    tree -u "$GRAFANA_DASHBOARD_PROVISIONING_FOLDER"
  fi
fi

# Copy each IoC dashboard into the runtime provisioning folder
find "$GRAFANA_DASHBOARD_SOURCE" -type f -print0 | while IFS= read -r -d '' file; do
  relative_path="${file#$GRAFANA_DASHBOARD_SOURCE/}"
  destination_folder="$GRAFANA_DASHBOARD_PROVISIONING_FOLDER/$(dirname "$relative_path")"
  mkdir -p "$destination_folder"
  cp "$file" "$destination_folder/"
  echo "Copied dashboard $relative_path"
done

# Copy opt-in dashboards conditionally
for relative_path in "${OPT_IN[@]}"; do
  file="$GRAFANA_DASHBOARD_OPT_SOURCE/$relative_path"
  if [ -f "$file" ]; then
    destination_folder="$GRAFANA_DASHBOARD_PROVISIONING_FOLDER/$(dirname "$relative_path")"
    mkdir -p "$destination_folder"
    cp "$file" "$destination_folder/"
    echo "Copied opted-in dashboard $relative_path"
  else
    echo "[Warning] Opted-in dashboard file $relative_path not found in source."
  fi
done
