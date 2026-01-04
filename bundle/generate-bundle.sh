#!/bin/bash

# Exit immediately if anything fails
set -e

# Preconditions:
#   already logged in to the docker registry that will be used

# Jenkins is assumed to set the version to its build number.

# Usage example:
# ./generate-bundle.sh
#   --iteration sparrow
#   --version 42 [defaults to 0]
#   --branch develop [defaults to "unknown"]
#   --commit-sha 15c3d108-8c85-4345-9eda-b0de6abe0f01 [defaults to "unknown"]
#   --author "Daniele Repici" [defaults to "unknown"]
#   --output-file mata-42.run [defaults to "mata-<version>.run"]
#   --registry vmregistry.srt-development.network (MANDATORY)
usage() {
  echo "Usage: $0" \
    "[-i|--iteration <iteration>]" \
    "[-v|--version <version>]" \
    "[-b|--branch <branch>]" \
    "[-c|--commit <commit>]" \
    "[-a|--author <author>]" \
    "[-o|--output-file <output-file>]" \
    "[--no-images] (only useful for debugging)" \
    "-r|--registry <docker-registry>"
  exit 1
}



SCRIPTDIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd )"
BASEDIR=$(dirname "$SCRIPTDIR")



####################
# HANDLE ARGUMENTS #
####################

# Default values
ITERATION="unknown"
VERSION=0
BRANCH="unknown"
COMMIT="unknown"
AUTHOR="unknown"
OUTPUT_FILE="mata-$VERSION.run"
REGISTRY=""
DUMP_IMAGES=1

USER_SPECIFIED_OUTPUT_FILE=false

while [[ $# -gt 0 ]];do
  case "$1" in
    -i|--iteration)
      ITERATION=$2
      shift 2
      ;;
    -v|--version)
      VERSION=$2
      shift 2
      ;;
    -b|--branch)
      BRANCH=$2
      shift 2
      ;;
    -c|--commit)
      COMMIT=$2
      shift 2
      ;;
    -a|--author)
      AUTHOR=$2
      shift 2
      ;;
    -o|--output-file)
      OUTPUT_FILE=$2
      USER_SPECIFIED_OUTPUT_FILE=true
      shift 2
      ;;
    -r|--registry)
      REGISTRY=$2
      shift 2
      ;;
    --no-images)
      DUMP_IMAGES=0
      shift 1
      ;;
    *)
      echo "ERROR: Unknown option: $1 or incorrect usage"
      usage
      ;;
  esac
done

if [ -z "$REGISTRY" ]; then
  echo "ERROR: -r|--registry <docker-registry> is required."
  usage
fi

if  [ "$USER_SPECIFIED_OUTPUT_FILE" = false ]; then
  OUTPUT_FILE="mata-$VERSION.run"
fi

# Display the parsed values
echo
echo "Iteration: $ITERATION"
echo "Version: $VERSION"
echo "Branch: $BRANCH"
echo "Commit: $COMMIT"
echo "Author: $AUTHOR"
echo "Output File: $OUTPUT_FILE"
echo "Docker Registry: $REGISTRY"



######################
# COPYING BASE FILES #
######################

# Copy these and ONLY these files
mapfile -t FILELIST < "$BASEDIR"/filelist.deploy
FILELIST=(
  "filelist.deploy"
  "${FILELIST[@]}"
)

# Copy all base files
ARCHIVEDIR="$SCRIPTDIR/mata-$VERSION"
mkdir "$ARCHIVEDIR"
echo
for file in "${FILELIST[@]}"; do
  echo "Adding $file to bundle..."
  dir_structure=$(dirname "$file")
  mkdir -p "$ARCHIVEDIR/$dir_structure"
  cp -a "$file" "$ARCHIVEDIR/$dir_structure"
done

# Also copy setup.sh as-is
cp "$SCRIPTDIR/setup.sh" "$ARCHIVEDIR"

# Also generate build.info and copy it
BUILD_INFO_FILE="$ARCHIVEDIR/build.info"
touch "$BUILD_INFO_FILE"
echo "Iteration: $ITERATION" >> "$BUILD_INFO_FILE"
echo "Version: $VERSION" >> "$BUILD_INFO_FILE"
echo "Git branch: $BRANCH" >> "$BUILD_INFO_FILE"
echo "Git commit SHA: $COMMIT" >> "$BUILD_INFO_FILE"
echo "Bundled date: $(date +'%Y-%m-%d %H:%M')" >> "$BUILD_INFO_FILE"
echo "Bundled by: $AUTHOR" >> "$BUILD_INFO_FILE"

# Log
echo
echo "Build Info:"
cat "$BUILD_INFO_FILE"



#################
# ADDING IMAGES #
#################

# TODO: Add images!
# To retrieve, use: docker compose config --images
# force DOCKER_REGISTRY to an empty string and image tags to be the same as in bom

BUNDLE_ENV="$BASEDIR/bundle.env"
IMAGES_LIST_FILE="$ARCHIVEDIR/images.list"
IMAGES_ARCHIVE_FILE="$ARCHIVEDIR/images.tar"

# Generate env file for custom docker compose
"$BASEDIR/tools/generate-env.sh"
cp "$BASEDIR/.env" "$BUNDLE_ENV"

# Override to not use any docker registry. Make sure we use bom.env.
# Then populate all mandatory variables.
echo "DOCKER_REGISTRY=" >> "$BUNDLE_ENV"
(cat "$BASEDIR/deploy/bom.env"; echo) >> "$BUNDLE_ENV"
(cat "$BASEDIR/deploy/mock.env"; echo) >> "$BUNDLE_ENV"

# Images that need to be in the bundle
docker compose -f "$BASEDIR/compose.yaml" --env-file "$BUNDLE_ENV" config --images > "$IMAGES_LIST_FILE"
rm "$BUNDLE_ENV"

if [ $DUMP_IMAGES -eq 1 ]; then
  # Print info
  echo
  echo "The following docker images will be added to the bundle:"
  cat "$IMAGES_LIST_FILE"
  echo
  
  # Pull all images from the specified registry, and retag them to strip off the registry itself
  while IFS= read -r img; do
    docker pull "$REGISTRY/$img"
    docker tag "$REGISTRY/$img" "$img"
  done < "$IMAGES_LIST_FILE"
  
  IMAGES_LIST_STRING=$(cat "$IMAGES_LIST_FILE" | tr '\n' ' ')
  
  docker save -o "$IMAGES_ARCHIVE_FILE" $IMAGES_LIST_STRING
else
  # Fake image dump (debugging purpose)
  touch "$IMAGES_ARCHIVE_FILE"
fi



#####################
# COMPLETING BUNDLE #
#####################

echo "Bundle content:"
tree "$ARCHIVEDIR"

# Run Makeself
"$SCRIPTDIR/makeself-dist/makeself.sh" --keep-umask \
  "$ARCHIVEDIR" \
  "$OUTPUT_FILE" \
  "MATA - Enteprise Monitoring System for GeoVS" \
  ./setup.sh

# Finally clean up
rm -rf "$ARCHIVEDIR"
