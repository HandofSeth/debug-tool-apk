#!/bin/bash

echo "Suppression de la configuration proxy..."

# Supprimer le proxy
adb shell settings put global http_proxy :0 2>/dev/null || true

echo "✓ Proxy supprimé"
exit 0
