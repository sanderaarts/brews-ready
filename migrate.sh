#!/bin/sh

# Migrates an options.sh that still uses the BREW_READY_ prefix. Usage: migrate.sh <path to options.sh>
# Comments and default values that were never changed are taken from options.sh.dist, everything else is kept.

set -e

DIST=$(dirname -- "$0")/options.sh.dist
[ -r "$DIST" ]
OPTIONS=$(readlink -f "$1")
NEW_OPTIONS=$(mktemp "$OPTIONS.XXXXXX")
trap 'rm -f "$NEW_OPTIONS"' EXIT
# copy first, so the new file gets the same permissions
cp -p "$OPTIONS" "$NEW_OPTIONS"

# an opening quote, a closing quote or nothing
Q="[\"']?"
# what may follow a value
END='([[:space:];#]|$)'

# drop the prefix and translate the greediness values, leaving comment lines alone
RENAMED=$(sed -E \
  -e '/^[[:space:]]*#/b' \
  -e 's/BREW_READY_//g' \
  -e "s/(^|[[:space:];])GREEDY=$Q--greedy$Q$END/\1GREEDY=true\2/" \
  -e "s/(^|[[:space:];])GREEDY=$Q--greedy-([a-z-]+)$Q$END/\1GREEDY=\2\3/" \
  "$OPTIONS")

# take unchanged comments and empty values from options.sh.dist
printf '%s\n' "$RENAMED" | awk '
  BEGIN {
    # the comments as they were in the old options.sh.dist, including the spelling of "greedyness"
    old["GREEDY"] = "# brew upgrade\047s greedyness. One of \047--greedy\047|\047--greedy-latest\047|" \
      "\047--greedy-auto-updates\047|\047\047. Default: \047\047"
    old["MIN_INTERVAL_HOURS"] = "# Minimal interval between checks. Default: 24"
    old["SKIP_CONFIRMATION"] = "# Whether to skip confirmation before downloading and upgrading. Default: false"
  }

  # first file: options.sh.dist
  NR == FNR {
    if (/^#/) {
      comment = $0
    } else if (match($0, /^[A-Z_]+=/)) {
      name = substr($0, 1, RLENGTH - 1)
      value[name] = substr($0, RLENGTH + 1)
      if (name in old) {
        new_comment[old[name]] = comment
      }
    }
    next
  }

  # second file: the renamed options.sh
  $0 in new_comment {
    print new_comment[$0]
    next
  }

  match($0, /^(export )?[A-Z_]+=/) {
    assignment = substr($0, 1, RLENGTH)
    rest = substr($0, RLENGTH + 1)
    name = assignment
    sub(/^export /, "", name)
    sub(/=$/, "", name)
    # empty: nothing, or a pair of quotes, optionally followed by a comment
    if (name in value && rest ~ /^(\047\047|"")?([[:space:]]+(#.*)?)?$/) {
      sub(/^(\047\047|"")/, "", rest)
      print assignment value[name] rest
      next
    }
  }

  { print }
' "$DIST" - > "$NEW_OPTIONS"

mv "$NEW_OPTIONS" "$OPTIONS"
