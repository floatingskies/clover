# Clover Netinstall - login hint (live ISO only)
if [ -t 1 ] && [ -r /etc/clover/edition ] && [ "$(cat /etc/clover/edition 2>/dev/null)" = "netinstall" ]; then
    if [ -e /run/live ] || grep -q 'boot=live' /proc/cmdline 2>/dev/null; then
        printf 'Clover Netinstall live: login clover / password clover. Run "sudo clover-netinstall" to open the Calamares installer.\n'
    fi
fi
