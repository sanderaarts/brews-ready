#!/bin/sh

# config
DIR=$(dirname -- "$(readlink -f "${BASH_SOURCE[0]}")")
LAST_RUN=$DIR/.last-run
OPTIONS=$DIR/options.sh

if [ -f $LAST_RUN ]; then
  read THEN < $LAST_RUN
else
  THEN=0
fi
NOW=$(date +%s)

# Alway update last run timestamp to minimize changes that multiple shells will run the check in parallel
echo $NOW > $LAST_RUN

# options
source $OPTIONS
GREEDYNESS="${BREW_READY_GREEDY-}"
MIN_INTERVAL_HOURS="${BREW_READY_MIN_INTERVAL_HOURS:-24}"
if [ "${BREW_READY_SKIP_CONFIRMATION:-false}" == true ]; then
  SKIP_CONFIRMATION='--no-ask'
else
  SKIP_CONFIRMATION=''
fi

# command
COMMAND=(brew upgrade)
if [ -n GREEDYNESS ]; then
  COMMAND+=($GREEDYNESS)
fi
if [ "${BREW_READY_SKIP_CONFIRMATION:-false}" == true ]; then
  COMMAND+=(--no-ask)
fi
DRY_RUN_COMMAND=("${COMMAND[@]}")
DRY_RUN_COMMAND+=(--dry-run)

# run or reset timestamp
if [ $(( (NOW - THEN) / 3600 )) -ge $MIN_INTERVAL_HOURS ]; then
  printf 'Running `%s` to see if there are any outdated packages.\n' "${DRY_RUN_COMMAND[*]}"
  echo 'If so, run:\n'
  printf '%s\n' "${COMMAND[*]}"
  echo '\nIf a cask gives an error (unavailable/does not exist), then reinstall it: `brew reinstall FORMULA` or `brew reinstall --cask CASK`'
  "${DRY_RUN_COMMAND[@]}"

  # Update last run's timestamp
  echo $NOW > $LAST_RUN
else
  # Restore original timestamp
  echo $THEN > $LAST_RUN
fi
