#!/bin/bash

echo "⏳ Attente que l'émulateur soit prêt..."

# Attendre que le device soit détecté
adb wait-for-device

# Attendre que le système soit complètement démarré
timeout=120
elapsed=0

while [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" != "1" ]; do
    if [ $elapsed -ge $timeout ]; then
        echo "❌ Timeout: l'émulateur n'a pas démarré dans les $timeout secondes"
        exit 1
    fi
    printf "."
    sleep 2
    elapsed=$((elapsed + 2))
done

# Attendre encore un peu pour que tout soit stable
sleep 5

echo ""
echo "✓ Émulateur prêt"
exit 0
