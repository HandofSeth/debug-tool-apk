#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
CERT_DIR="$HOME/.mitmproxy"
CERT_FILE="$CERT_DIR/mitmproxy-ca-cert.cer"

echo "🔐 Installation du certificat mitmproxy..."

# Générer le certificat si il n'existe pas
if [ ! -f "$CERT_FILE" ]; then
    echo "  Génération du certificat mitmproxy..."
    mkdir -p "$CERT_DIR"
    # Lancer mitmproxy depuis le venv pour générer le certificat
    cd "$PROJECT_DIR"
    source venv/bin/activate
    timeout 5 mitmdump &> /dev/null || true
    deactivate
    sleep 2
fi

if [ ! -f "$CERT_FILE" ]; then
    echo "❌ Impossible de générer le certificat mitmproxy"
    exit 1
fi

# Vérifier si le certificat est déjà installé sur l'émulateur
CERT_HASH=$(openssl x509 -inform PEM -subject_hash_old -in "$CERT_FILE" 2>/dev/null | head -1)
if adb shell "ls /system/etc/security/cacerts/ 2>/dev/null" | grep -q "$CERT_HASH"; then
    echo "✓ Certificat déjà installé"
    exit 0
fi

echo "  Installation du certificat sur l'émulateur..."
echo "  (Cela nécessite de redémarrer l'émulateur en mode writable)"

CERT_NAME="${CERT_HASH}.0"

# Sauvegarder l'état actuel
echo "  Arrêt de l'émulateur..."
adb emu kill 2>/dev/null || true
sleep 3

# Redémarrer l'émulateur en mode writable
echo "  Redémarrage en mode writable..."
emulator -avd debug_device -writable-system -no-snapshot -no-audio -no-boot-anim > logs/emulator.log 2>&1 &
sleep 15

adb wait-for-device
sleep 5

# Attendre le démarrage complet
while [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" != "1" ]; do
    printf "."
    sleep 2
done
echo ""

# Remonter /system en lecture/écriture
echo "  Configuration des permissions..."
adb root 2>/dev/null || true
sleep 2
adb remount 2>/dev/null || true
sleep 2

# Copier le certificat
echo "  Copie du certificat..."
adb push "$CERT_FILE" "/system/etc/security/cacerts/$CERT_NAME" 2>&1 | grep -v "bytes"
adb shell "chmod 644 /system/etc/security/cacerts/$CERT_NAME" 2>/dev/null

# Vérifier l'installation
if adb shell "ls /system/etc/security/cacerts/$CERT_NAME" &> /dev/null; then
    echo "✓ Certificat installé avec succès"
    echo ""
    echo "ℹ  Note: Le certificat est actif immédiatement, pas besoin de redémarrer"
else
    echo "❌ Erreur lors de l'installation du certificat"
    exit 1
fi

exit 0
