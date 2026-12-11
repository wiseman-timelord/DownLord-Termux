#!/data/data/com.termux/files/usr/bin/bash
# DownLord_Termux.sh - Termux-only launcher & installer menu for DownLord
# Special Termux edition (Android)

set -euo pipefail
trap 'echo "Error: Script failed at line $LINENO"; sleep 2; exit 1' ERR

TITLE="DownLord (Termux)"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR" || { echo "Cannot cd to $SCRIPT_DIR"; exit 1; }

VENV_DIR="$SCRIPT_DIR/.venv"
VENV_PYTHON="$VENV_DIR/bin/python"

# ---------- robust Python finder ----------
# Looks for python / python3 / python3.12 / python3.11 etc.
# Also checks $PREFIX/bin (standard Termux location).
find_python() {
    local candidates=()
    local c

    # Prefer versioned 3.12 first (what you installed), then others
    for c in python3.12 python3.13 python3.11 python3.10 python3 python; do
        if command -v "$c" >/dev/null 2>&1; then
            candidates+=("$(command -v "$c")")
        fi
        # Explicit Termux prefix check
        if [ -n "${PREFIX:-}" ] && [ -x "$PREFIX/bin/$c" ]; then
            candidates+=("$PREFIX/bin/$c")
        fi
    done

    # Also scan $PREFIX/bin/python3* if present
    if [ -n "${PREFIX:-}" ] && [ -d "$PREFIX/bin" ]; then
        for c in "$PREFIX"/bin/python3*; do
            if [ -x "$c" ] && [[ "$c" != *"-config" ]] && [[ "$c" != *"python3."*m ]]; then
                candidates+=("$c")
            fi
        done
    fi

    # Deduplicate while preserving order
    local seen="" found=""
    for c in "${candidates[@]}"; do
        case " $seen " in
            *" $c "*) continue ;;
        esac
        seen="$seen $c"
        # Prefer the first one that actually runs and reports 3.x
        if "$c" -c "import sys; raise SystemExit(0 if sys.version_info >= (3,9) else 1)" 2>/dev/null; then
            found="$c"
            break
        fi
    done

    echo "$found"
}

PYTHON_CMD=$(find_python)

separator() {
    # Fixed 50-character separator for consistent Termux layout
    printf '==================================================\n'
}

thin_separator() {
    printf '--------------------------------------------------\n'
}

clear_screen() {
    clear 2>/dev/null || printf '\033c'
}

display_header() {
    clear_screen
    separator
    echo "  $TITLE"
    separator
}

check_write() {
    if [ ! -w "$SCRIPT_DIR" ]; then
        echo "Error: No write permission in $SCRIPT_DIR"
        echo "Put DownLord in a directory you own, e.g. ~/DownLord"
        sleep 3
        exit 1
    fi
}

show_python_debug() {
    echo "----- Python detection debug -----"
    echo "PREFIX=${PREFIX:-<unset>}"
    echo "PATH=$PATH"
    echo
    echo "Looking for: python, python3, python3.12, python3.11, ..."
    for c in python3.12 python3.13 python3.11 python3 python; do
        if command -v "$c" >/dev/null 2>&1; then
            echo "  found: $(command -v "$c")  ->  $($c --version 2>&1 || true)"
        else
            echo "  missing: $c"
        fi
        if [ -n "${PREFIX:-}" ] && [ -x "$PREFIX/bin/$c" ]; then
            echo "  found in PREFIX: $PREFIX/bin/$c  ->  $($PREFIX/bin/$c --version 2>&1 || true)"
        fi
    done
    echo "--------------------------------------------------"
}

# ---------- actions ----------
run_installer() {
    display_header
    echo
    echo "Running installer..."
    echo

    # Re-detect in case environment changed
    PYTHON_CMD=$(find_python)

    if [ -z "$PYTHON_CMD" ]; then
        echo "Could not find a usable Python 3.9+ interpreter."
        echo
        show_python_debug
        echo
        echo "You said you already installed Python 3.12."
        echo "Please tell me the exact command that works, e.g.:"
        echo "  python3.12 --version"
        echo "  which python3.12"
        echo
        echo "Then we can hard-code it or fix the PATH."
        sleep 5
        return 1
    fi

    echo "Using Python: $PYTHON_CMD"
    "$PYTHON_CMD" --version
    echo

    if ! "$PYTHON_CMD" ./installer.py; then
        echo
        echo "Installer failed."
        read -n 1 -s -r -p "Press any key to continue..."
        return 1
    fi
    echo
    read -n 1 -s -r -p "Press any key to return to menu..."
}

launch() {
    display_header
    echo
    echo "Starting DownLord..."
    echo

    if [ ! -f "$SCRIPT_DIR/data/persistent.json" ]; then
        echo "Configuration missing. Run the installer first (option 2)."
        sleep 3
        return 1
    fi

    if [ ! -f "$VENV_PYTHON" ]; then
        echo "Virtual environment not found (.venv)."
        echo "Run the installer first (option 2)."
        sleep 3
        return 1
    fi

    echo "Tip: For long downloads run this first:"
    echo "     termux-wake-lock"
    echo "     (later: termux-wake-unlock)"
    echo
    sleep 1

    export PYTHONUNBUFFERED=1
    "$VENV_PYTHON" -u ./launcher.py
    local rc=$?
    unset PYTHONUNBUFFERED

    if [ $rc -ne 0 ]; then
        echo
        echo "DownLord exited with an error."
        sleep 2
    fi
    read -n 1 -s -r -p "Press any key to return to menu..."
}

show_help() {
    display_header
    echo
    echo "  Termux Tips"
    separator
    echo
    echo "  Current detected Python:"
    if [ -n "$PYTHON_CMD" ]; then
        echo "    $PYTHON_CMD"
        "$PYTHON_CMD" --version 2>/dev/null || true
    else
        echo "    (none detected)"
        show_python_debug
    fi
    echo
    echo "  Shared storage access:"
    echo "    termux-setup-storage"
    echo
    echo "  Keep phone awake during big downloads:"
    echo "    termux-wake-lock"
    echo "    # ... use DownLord ..."
    echo "    termux-wake-unlock"
    echo
    echo "  Recommended location for this folder:"
    echo "    ~/DownLord"
    echo
    echo "  After install you can change the download"
    echo "  folder in Setup (S) to e.g.:"
    echo "    ~/storage/shared/Download"
    echo
    separator
    read -n 1 -s -r -p "Press any key to return to menu..."
}

# ---------- main menu ----------
main_menu() {
    while true; do
        display_header
        echo
        if [ -n "$PYTHON_CMD" ]; then
            echo "  Python: $PYTHON_CMD"
            echo
        fi
        echo "  1. Launch DownLord"
        echo "  2. Install / Update Requirements  (creates .venv here)"
        echo "  3. Termux Help / Python debug"
        echo "  X. Exit"
        echo
        separator
        read -rp "Selection: " choice || { echo; exit 0; }

        case "${choice,,}" in
            1) launch ;;
            2) run_installer ;;
            3) show_help ;;
            x|q|exit)
                clear_screen
                echo "Bye."
                exit 0
                ;;
            *)
                echo "Invalid choice."
                sleep 1
                ;;
        esac
    done
}

# ---------- start ----------
echo "Initializing $TITLE ..."
check_write
# Pre-detect so the menu can show it
PYTHON_CMD=$(find_python)
main_menu
