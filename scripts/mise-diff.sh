#!/bin/sh
#
# Compares a file in this repo with the one in ~. Run from the repo.
#
# Usage: mise-diff.sh .config/foot/foot.ini

diff "$1" "$HOME/$1"
