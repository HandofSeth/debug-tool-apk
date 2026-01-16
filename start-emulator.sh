#!/bin/bash

AVD_NAME="debug_device"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "🚀 Démarrage de l'émulateur $AVD_NAME..."

# Vérifier si l'émulateur est déjà lancé
if adb devices 2>/dev/null | grep -q "emulator"; then
    echo "✓ Un émulateur est déjà en cours d'exécution"
    exit 0
fi

# Démarrer l'émulateur en arrière-plan
# Utiliser KVM si disponible pour accélération matérielle
emulator -avd "$AVD_NAME" \
    -no-snapshot \
    -no-audio \
    -no-boot-anim \
    -gpu auto \
    -memory 2048 \
    -accel auto \
    > "$SCRIPT_DIR/logs/emulator.log" 2>&1 &

echo "⏳ Attente du démarrage de l'émulateur..."

# Attendre que l'émulateur soit détecté
adb wait-for-device

# Attendre que le système soit complètement démarré
while [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" != "1" ]; do
    printf "."
    sleep 2
done

echo ""
echo "✓ Émulateur prêt"
