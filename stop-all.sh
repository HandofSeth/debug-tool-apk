#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "🛑 Arrêt de tous les services..."
echo ""

# Arrêter mitmproxy
pkill -f "mitmdump" 2>/dev/null || true
pkill -f "mitmproxy" 2>/dev/null || true
echo "✓ Mitmproxy arrêté"

# Supprimer la configuration proxy
bash "$SCRIPT_DIR/scripts/remove-proxy.sh" 2>/dev/null || true

# Arrêter l'émulateur
adb emu kill 2>/dev/null || true
echo "✓ Émulateur arrêté"

echo ""
echo "✅ Tout est arrêté proprement"
