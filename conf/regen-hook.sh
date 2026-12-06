#!/bin/bash
# This hook takes the nginx domain configuration that YunoHost has generated and modifies it so everything goes through
# Iocaine first. The result is treated as the expected configuration, so YunoHost will continue to update it. Does not
# work with manually modified files.

set -euo pipefail

action=${1:-}
pending_dir=${4:-}

[[ "$action" == "pre" ]] || exit 0
[[ -n "$pending_dir" ]] || exit 0

conf_dir="$(dirname "$pending_dir")/nginx/etc/nginx/conf.d"
[[ -d "$conf_dir" ]] || exit 0

# Make sure the necessary files exist and nginx can load
[[ -r /etc/nginx/iocaine/server.inc ]] || exit 0
[[ -r /etc/nginx/conf.d/iocaine.conf ]] || exit 0

# Install the configuration to each server block
shopt -s nullglob
for conf in "$conf_dir"/*.conf; do
    grep -qF '# Iocaine begin' "$conf" && continue
    sed -i -E 's@^([[:space:]]*)(include /etc/nginx/conf\.d/[^/[:space:]]+\.d/\*\.conf;)@\1# Iocaine begin\n\1include /etc/nginx/iocaine/server.inc;\n\1# Iocaine end\n\1\2@' "$conf"
done
