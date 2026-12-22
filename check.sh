#!/bin/sh

# config
DIR=$(dirname -- "$(readlink -f "${BASH_SOURCE[0]}")")
LAST_RUN=$DIR/.last-run
OPTIONS=$DIR/options.sh

if [ -f "$LAST_RUN" ]; then
  read THEN < "$LAST_RUN"
else
  THEN=0
fi
NOW=$(date +%s)

# Alway update last run timestamp to minimize changes that multiple shells will run the check in parallel
echo $NOW > "$LAST_RUN"

# options
# Variables with the same names in the environment are ignored
unset GREEDY MIN_INTERVAL_HOURS SKIP_CONFIRMATION
# An options.sh that still uses the BREW_READY_ prefix is migrated first
if [ -f "$OPTIONS" ] && grep -Eq '^[^#]*BREW_READY_[A-Z_]+=' "$OPTIONS"; then
  if /bin/sh "$DIR/migrate.sh" "$OPTIONS"; then
    printf 'Migrated %s to the new variable names.\n' "$OPTIONS"
  elif mv "$OPTIONS" "$OPTIONS.bak"; then
    printf 'Could not migrate %s, so the default options are used. To migrate manually, see %s.bak\n' "$OPTIONS" "$OPTIONS"
  else
    printf 'Could not migrate %s, so the default options are used. Please migrate it manually.\n' "$OPTIONS"
  fi
fi
if [ -f "$OPTIONS" ]; then
  source "$OPTIONS"
fi
# Defaults for options that options.sh does not set or leaves empty
GREEDY="${GREEDY:-false}"
MIN_INTERVAL_HOURS="${MIN_INTERVAL_HOURS:-24}"
SKIP_CONFIRMATION="${SKIP_CONFIRMATION:-false}"

# command
COMMAND=(brew upgrade)
if [ "$SKIP_CONFIRMATION" == true ]; then
  COMMAND+=(--no-ask)
fi
case $GREEDY in
  false) ;;
  true) COMMAND+=(--greedy) ;;
  *) COMMAND+=("--greedy-$GREEDY") ;;
esac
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
  echo $NOW > "$LAST_RUN"
else
  # Restore original timestamp
  echo $THEN > "$LAST_RUN"
fi
