#!/bin/bash

# This is the executable that will be run when the MATA self-executable tarball will be executed.
# Note: use $USER_PWD env variable to point to the directory where the bundle is being executed from
# (see Makeself docs).

TEMP_DIR=$(pwd)
APP_DIR="/opt/mata"

echo "Using temporary directory: $TEMP_DIR (will be deleted at the end of this script)."



####################
# HANDLE ARGUMENTS #
####################

# Whether we should run 'up' script at the end
RUN_UP=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --up)
      RUN_UP=1
      shift
      ;;
    *)
      shift
      ;;
  esac
done



##############################
# COPYING FILES TO /opt/mata #
##############################

mapfile -t FILELIST < filelist.deploy
FILELIST=(
  build.info
  "${FILELIST[@]}"
)
echo
echo "copying the following files to $APP_DIR..."
for file in "${FILELIST[@]}"; do
  echo "  $file"
  dir_structure=$(dirname "$file")
  mkdir -p $APP_DIR/$dir_structure
  cp -a $file $APP_DIR/$dir_structure
done



#########################################
# CONDITIONALLY SEND IMAGES TO REGISTRY #
#########################################

$APP_DIR/tools/generate-env.sh

source $APP_DIR/.env

echo
echo "Loading docker images..."
docker load -i images.tar

if [ -n "$DOCKER_REGISTRY" ]; then
  echo
  echo "Pushing the following images to registry $DOCKER_REGISTRY..."
  while IFS= read -r img; do
    echo
    echo "*  $DOCKER_REGISTRY$img"
    docker tag $img $DOCKER_REGISTRY$img
    docker push $DOCKER_REGISTRY$img
  done < images.list
fi



############################
# CONDITIONALLY START MATA #
############################

if [ "$RUN_UP" -eq 1 ]; then
  cd $APP_DIR
  ./up
  cd $TEMP_DIR
fi
