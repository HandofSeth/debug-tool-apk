#!/bin/bash

# L'adresse 10.0.2.2 est l'IP du host depuis l'émulateur Android
PROXY_HOST="10.0.2.2"
PROXY_PORT="8080"

echo "Configuration du proxy sur l'émulateur..."

# Configurer le proxy global
adb shell settings put global http_proxy "$PROXY_HOST:$PROXY_PORT"

# Vérifier la configuration
CURRENT_PROXY=$(adb shell settings get global http_proxy 2>/dev/null | tr -d '\r')

if [ "$CURRENT_PROXY" == "$PROXY_HOST:$PROXY_PORT" ]; then
    echo "✓ Proxy configuré: $PROXY_HOST:$PROXY_PORT"
    exit 0
else
    echo "❌ Erreur lors de la configuration du proxy"
    exit 1
fi
