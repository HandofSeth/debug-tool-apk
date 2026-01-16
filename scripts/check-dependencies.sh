#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

MISSING=()

check_cmd() {
    if ! command -v "$1" &> /dev/null; then
        MISSING+=("$1")
        return 1
    fi
    return 0
}

echo "Vérification des dépendances..."

check_cmd "adb"
check_cmd "emulator"
check_cmd "avdmanager"
check_cmd "python3"
check_cmd "aapt"

# Vérifier mitmproxy dans le venv
if [ -f "$PROJECT_DIR/venv/bin/mitmproxy" ]; then
    echo "✓ mitmproxy (dans venv)"
else
    MISSING+=("mitmproxy")
fi

if [ ${#MISSING[@]} -gt 0 ]; then
    echo "❌ Dépendances manquantes: ${MISSING[*]}"
    echo "💡 Exécutez d'abord: ./setup.sh"
    exit 1
fi

# Vérifier que l'AVD existe
if ! avdmanager list avd 2>/dev/null | grep -q "Name: debug_device"; then
    echo "❌ L'émulateur 'debug_device' n'existe pas"
    echo "💡 Exécutez d'abord: ./setup.sh"
    exit 1
fi

echo "✓ Toutes les dépendances sont présentes"
exit 0
