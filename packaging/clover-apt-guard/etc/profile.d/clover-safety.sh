# Clover GNU/Linux - interactive shell safety guards.
# Blocks accidental rm -rf /, dd/mkfs on disks, chmod/chown -R / and sudo
# with those commands. Override on purpose: CLOVER_ALLOW_DESTRUCTIVE=1 cmd.
case $- in
    *i*) ;;
    *) return 0 2>/dev/null || exit 0 ;;
esac

if [ -n "${BASH_VERSION:-}" ] && [ -x /usr/local/bin/clover-safety ]; then
    rm() {
        /usr/local/bin/clover-safety check rm "$@" || return $?
        command /bin/rm "$@"
    }
    dd() {
        /usr/local/bin/clover-safety check dd "$@" || return $?
        command /bin/dd "$@"
    }
    chmod() {
        /usr/local/bin/clover-safety check chmod "$@" || return $?
        command /bin/chmod "$@"
    }
    chown() {
        /usr/local/bin/clover-safety check chown "$@" || return $?
        command /bin/chown "$@"
    }
    sudo() {
        /usr/local/bin/clover-safety check sudo "$@" || return $?
        command /usr/bin/sudo "$@"
    }
    mkfs() {
        /usr/local/bin/clover-safety check mkfs "$@" || return $?
        command mkfs "$@"
    }
    wipefs() {
        /usr/local/bin/clover-safety check wipefs "$@" || return $?
        command wipefs "$@"
    }
    fdisk() {
        /usr/local/bin/clover-safety check fdisk "$@" || return $?
        command fdisk "$@"
    }
    parted() {
        /usr/local/bin/clover-safety check parted "$@" || return $?
        command parted "$@"
    }
    sfdisk() {
        /usr/local/bin/clover-safety check sfdisk "$@" || return $?
        command sfdisk "$@"
    }
    sgdisk() {
        /usr/local/bin/clover-safety check sgdisk "$@" || return $?
        command sgdisk "$@"
    }
    shred() {
        /usr/local/bin/clover-safety check shred "$@" || return $?
        command shred "$@"
    }
    blkdiscard() {
        /usr/local/bin/clover-safety check blkdiscard "$@" || return $?
        command blkdiscard "$@"
    }
    cfdisk() {
        /usr/local/bin/clover-safety check cfdisk "$@" || return $?
        command cfdisk "$@"
    }
fi
