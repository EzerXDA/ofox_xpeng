#!/usr/bin/env bash
exec "$(dirname "$0")/prepare-ramdisk.sh" 5.4 "$@"
