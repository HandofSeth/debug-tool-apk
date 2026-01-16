#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "🧹 Nettoyage des logs et cache..."
echo ""

# Nettoyer les logs
if [ -d "$SCRIPT_DIR/logs" ]; then
    rm -f "$SCRIPT_DIR/logs/"*.log
    echo "✓ Logs supprimés"
fi

# Nettoyer les caches Android
if command -v adb &> /dev/null; then
    if adb devices 2>/dev/null | grep -q "device"; then
        echo "  Nettoyage du cache de l'émulateur..."
        adb shell pm clear com.android.providers.downloads 2>/dev/null || true
    fi
fi

echo ""
echo "✅ Nettoyage terminé"
