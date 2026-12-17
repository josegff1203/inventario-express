#!/bin/sh
set -eu
for stage in validate install test build image deploy; do
  echo ">>> $stage"
  sh scripts/stage.sh "$stage"
done
