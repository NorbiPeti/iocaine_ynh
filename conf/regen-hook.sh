#!/bin/bash
# This hook takes the nginx domain configuration that YunoHost has generated and modifies it so everything goes through
# Iocaine first. The result is treated as the expected configuration, so YunoHost will continue to update it. Does not
# work with manually modified files.

set -euo pipefail

# We can't let the script fail because YunoHost doesn't automatically recover (doesn't delete the temp dir)
python __INSTALL_DIR__/regen-hook.py "$@" || exit 0
exit 0
