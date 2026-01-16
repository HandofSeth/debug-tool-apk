#!/bin/bash
set -e

# Couleurs pour l'affichage
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Répertoire du script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Fonctions d'affichage
print_header() {
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# Vérifier qu'un APK est fourni
if [ $# -eq 0 ]; then
    print_error "Usage: ./debug-app.sh <chemin-vers-apk>"
    echo ""
    echo "Exemple:"
    echo "  ./debug-app.sh mon-app.apk"
    exit 1
fi

APK_PATH="$1"

# Vérifier que l'APK existe
if [ ! -f "$APK_PATH" ]; then
    print_error "Le fichier APK n'existe pas: $APK_PATH"
    exit 1
fi

print_header "🚀 Android Debug Toolkit"
echo ""

# 1. VÉRIFIER LES DÉPENDANCES
print_info "Vérification des dépendances..."
bash scripts/check-dependencies.sh || exit 1
print_success "Dépendances OK"
echo ""

# 2. VÉRIFIER SI L'ÉMULATEUR EST DÉJÀ LANCÉ
print_info "Vérification de l'émulateur..."
if adb devices 2>/dev/null | grep -q "emulator"; then
    print_success "Émulateur déjà lancé"
else
    print_info "Démarrage de l'émulateur..."
    bash start-emulator.sh
fi
echo ""

# 3. ATTENDRE QUE L'ÉMULATEUR SOIT PRÊT
bash scripts/wait-for-device.sh
echo ""

# 4. INSTALLER LE CERTIFICAT MITMPROXY (si pas déjà fait)
print_info "Vérification du certificat mitmproxy..."

# Vérifier si le certificat existe déjà sur l'émulateur
CERT_INSTALLED=false
if [ -f "$HOME/.mitmproxy/mitmproxy-ca-cert.cer" ]; then
    CERT_HASH=$(openssl x509 -inform PEM -subject_hash_old -in "$HOME/.mitmproxy/mitmproxy-ca-cert.cer" 2>/dev/null | head -1)
    if adb shell "ls /system/etc/security/cacerts/${CERT_HASH}.0" &> /dev/null; then
        CERT_INSTALLED=true
    fi
fi

if [ "$CERT_INSTALLED" = true ]; then
    print_success "Certificat déjà installé"
else
    print_info "Installation du certificat (redémarre l'émulateur)..."
    bash scripts/install-mitm-cert.sh
    print_success "Certificat installé"
fi
echo ""

# 5. CONFIGURER LE PROXY
print_info "Configuration du proxy (10.0.2.2:8080)..."
bash scripts/setup-proxy.sh
echo ""

# 6. INSTALLER L'APK
print_info "Installation de l'APK..."
adb install -r "$APK_PATH" 2>&1 | grep -E "(Success|Performing)" || true
print_success "APK installé"
echo ""

# 7. EXTRAIRE LE PACKAGE NAME
PACKAGE_NAME=$(bash scripts/get-package-name.sh "$APK_PATH")
print_success "Package: $PACKAGE_NAME"
echo ""

# 8. DÉMARRER MITMPROXY EN ARRIÈRE-PLAN
print_info "Démarrage de mitmproxy..."

# Activer l'environnement virtuel
source venv/bin/activate

# Lancer mitmproxy avec l'addon personnalisé
mitmdump -s python/mitm-addon.py --set block_global=false > logs/mitmproxy.log 2>&1 &
MITM_PID=$!
sleep 3

if ps -p $MITM_PID > /dev/null; then
    print_success "Mitmproxy démarré (PID: $MITM_PID)"
else
    print_error "Mitmproxy n'a pas démarré correctement"
    print_info "Vérifiez les logs dans logs/mitmproxy.log"
    exit 1
fi
echo ""

# 9. LANCER L'APPLICATION
print_info "Lancement de l'application..."
bash scripts/launch-app.sh "$PACKAGE_NAME"
echo ""

# 10. AFFICHER L'INTERFACE DE MONITORING
print_header "📡 INTERCEPTION DES REQUÊTES HTTP/HTTPS"
echo ""
print_info "L'application tourne, toutes les requêtes réseau seront affichées ci-dessous"
echo -e "${YELLOW}Appuyez sur CTRL+C pour arrêter le debugging${NC}"
echo ""

# 11. AFFICHER LES LOGS EN TEMPS RÉEL
# Fonction de nettoyage à l'arrêt
cleanup() {
    echo ""
    echo ""
    print_info "Arrêt du debugging..."
    kill $MITM_PID 2>/dev/null || true
    bash scripts/remove-proxy.sh 2>/dev/null || true
    print_success "Debugging arrêté proprement"
    echo ""
    print_info "Les logs ont été sauvegardés dans:"
    echo "  - logs/requests.log   (requêtes HTTP/HTTPS)"
    echo "  - logs/mitmproxy.log  (logs mitmproxy)"
    echo ""
    exit 0
}

trap cleanup INT TERM

# Suivre les logs de mitmproxy (afficher les requêtes en temps réel)
tail -f logs/requests.log 2>/dev/null || \
tail -f logs/mitmproxy.log 2>/dev/null || \
echo "En attente des requêtes..."
