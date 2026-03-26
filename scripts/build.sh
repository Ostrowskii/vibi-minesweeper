#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
bend src/main.bend --to-web --no-strict > index.html
printf '%s\n' 'Built index.html'
