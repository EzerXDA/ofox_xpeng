#!/usr/bin/env bash
exec "$(dirname "$0")/prepare-ramdisk.sh" 6.6 "$@"
