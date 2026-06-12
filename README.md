# brews-ready
Checks whether there are brew packages that are ready to be upgraded.

Set terminal to run `check.sh` on opening new shell _*)_. The script will check if it has been more than the set
interval since the previous check. If the set hourly interval has passed, it will show what brew packages are ready to
be upgraded, if any.

_*)_ In Apple's _Terminal_ app go to **Settings** > **Profiles** > **Shell** and provide the path to `check.sh` (e.g.
`~/brews-ready/check.sh`) at **Startup** > **Run command**.

## Options
Hourly interval, greedyness and whether or not to ask for confirmation can be adjusted by creating a copy of
`options.sh.dist` called `options.sh` and setting the options you want there.