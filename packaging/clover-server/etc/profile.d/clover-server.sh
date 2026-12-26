# Clover Server / Clover Netinstall - login hint (live ISO and installed system)
if [ -t 1 ]; then
    edition="$(cat /etc/clover/edition 2>/dev/null || true)"
    if [ -e /run/live ] || grep -q 'boot=live' /proc/cmdline 2>/dev/null; then
        case "$edition" in
            server)
                printf 'Clover Server live: login clover / password clover. Run "sudo clover-server-install" to install, or "clover-server --help".\n'
                ;;
            netinstall)
                printf 'Clover Netinstall live: login clover / password clover. Run "sudo clover-server-install" to open the Calamares installer.\n'
                ;;
        esac
    else
        case "$edition" in
            server)
                printf 'Clover Server: run "clover-server --help" (status, service, ssh, firewall, homelab, enterprise).\n'
                ;;
        esac
    fi
fi
