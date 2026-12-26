# Clover Server - login hint (live ISO and installed system)
if [ -t 1 ] && [ -r /etc/clover/edition ] && [ "$(cat /etc/clover/edition 2>/dev/null)" = "server" ]; then
    if [ -e /run/live ] || grep -q 'boot=live' /proc/cmdline 2>/dev/null; then
        printf 'Clover Server live: run "sudo clover-server-install" to install, or "clover-server --help".\n'
    else
        printf 'Clover Server: run "clover-server --help" (status, service, ssh, firewall, homelab, enterprise).\n'
    fi
fi
