# Clover GNU/Linux - put ~/.local/bin in PATH for login shells.
# AM (AppImage manager) and other local tools install launchers there; without
# this, AM shows "~/.local/bin is not in PATH" and local apps may not run.
if [ -n "${HOME:-}" ]; then
    case ":$PATH:" in
        *":$HOME/.local/bin:"*) ;;
        *) PATH="$HOME/.local/bin:$PATH"; export PATH ;;
    esac
fi
