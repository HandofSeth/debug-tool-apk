#!/bin/bash

###############################################################################
# Script de démarrage de mitmproxy pour intercepter le trafic HTTP/HTTPS
#
# Usage: ./start-proxy.sh [OPTIONS]
#   -p PORT       Port du proxy (défaut: 8080)
#   -w            Mode web interface (mitmweb)
#   -m            Mode console (mitmproxy)
#   -d            Mode dump (mitmdump, pas d'interface)
###############################################################################

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }

# Vérifier si mitmproxy est installé
if ! command -v mitmproxy &> /dev/null && ! command -v mitmweb &> /dev/null; then
    log_error "mitmproxy n'est pas installé"
    log_info "Installez-le avec : sudo apt install mitmproxy"
    exit 1
fi

# Vérifier si adb est installé
if ! command -v adb &> /dev/null; then
    log_error "ADB n'est pas installé ou pas dans le PATH"
    exit 1
fi

# Vérifier si un appareil est connecté
if ! adb devices | grep -E "emulator|device" | grep -v "List" | grep -q "device"; then
    log_error "Aucun appareil ou émulateur détecté"
    log_info "Démarrez un émulateur avec : ./start-emulator.sh"
    exit 1
fi

# Variables par défaut
PORT=8080
MODE="web"  # web, console, dump

# Parser les arguments
while getopts "p:wmdh" opt; do
    case $opt in
        p) PORT="$OPTARG" ;;
        w) MODE="web" ;;
        m) MODE="console" ;;
        d) MODE="dump" ;;
        h)
            echo "Usage: $0 [OPTIONS]"
            echo "  -p PORT    Port du proxy (défaut: 8080)"
            echo "  -w         Mode web interface (mitmweb)"
            echo "  -m         Mode console (mitmproxy)"
            echo "  -d         Mode dump (mitmdump)"
            exit 0
            ;;
        *)
            log_error "Option invalide"
            exit 1
            ;;
    esac
done

# Sélectionner l'appareil
DEVICES=$(adb devices | grep -E "emulator|device" | grep -v "List" | awk '{print $1}')
DEVICE_COUNT=$(echo "$DEVICES" | wc -l)

if [ "$DEVICE_COUNT" -gt 1 ]; then
    log_info "Plusieurs appareils détectés :"
    echo "$DEVICES" | nl
    echo ""
    read -p "Sélectionnez le numéro de l'appareil : " DEVICE_NUM
    DEVICE=$(echo "$DEVICES" | sed -n "${DEVICE_NUM}p")
    if [ -z "$DEVICE" ]; then
        log_error "Sélection invalide"
        exit 1
    fi
    DEVICE_OPT="-s $DEVICE"
else
    DEVICE=$(echo "$DEVICES" | head -n 1)
    DEVICE_OPT="-s $DEVICE"
fi

# Obtenir l'IP de l'hôte
HOST_IP=$(hostname -I | awk '{print $1}')
if [ -z "$HOST_IP" ]; then
    # Fallback pour les émulateurs Android
    HOST_IP="10.0.2.2"
    log_warning "Impossible de déterminer l'IP de l'hôte, utilisation de $HOST_IP (IP par défaut pour émulateurs)"
fi

log_info "=========================================="
log_info "Configuration de mitmproxy"
log_info "=========================================="
echo ""
log_info "Appareil : $DEVICE"
log_info "IP de l'hôte : $HOST_IP"
log_info "Port du proxy : $PORT"
log_info "Mode : $MODE"
echo ""

# Configurer le proxy sur l'appareil Android
log_info "Configuration du proxy sur l'appareil..."

# Redémarrer ADB en tant que root si possible (pour les émulateurs)
adb $DEVICE_OPT root &>/dev/null || log_warning "Impossible de redémarrer ADB en root (normal pour les appareils physiques)"

# Configurer le proxy global
adb $DEVICE_OPT shell settings put global http_proxy "$HOST_IP:$PORT"

log_success "Proxy configuré sur l'appareil : $HOST_IP:$PORT"

# Créer un répertoire pour les logs et certificats
MITM_DIR="$HOME/.mitmproxy"
mkdir -p "$MITM_DIR"

# Informations sur le certificat
log_info ""
log_warning "IMPORTANT : Configuration HTTPS"
echo ""
echo "Pour intercepter le trafic HTTPS, vous devez installer le certificat mitmproxy :"
echo ""
echo "1. Le certificat sera généré dans : $MITM_DIR/mitmproxy-ca-cert.pem"
echo "2. Pour l'installer sur l'émulateur :"
echo "   a. Démarrez mitmproxy (il va générer le certificat)"
echo "   b. Allez sur http://mitm.it depuis le navigateur de l'émulateur"
echo "   c. Téléchargez et installez le certificat Android"
echo ""
echo "   OU utilisez ces commandes :"
echo "   adb push $MITM_DIR/mitmproxy-ca-cert.pem /sdcard/"
echo "   Puis installez-le depuis Paramètres > Sécurité > Installer depuis stockage"
echo ""

read -p "Appuyez sur Entrée pour continuer..."
echo ""

# Préparer la commande mitmproxy
case $MODE in
    web)
        MITM_CMD="mitmweb --listen-port $PORT --web-host 0.0.0.0"
        log_info "Démarrage de mitmweb (interface web)..."
        log_info "Accédez à l'interface sur : http://localhost:8081"
        ;;
    console)
        MITM_CMD="mitmproxy --listen-port $PORT"
        log_info "Démarrage de mitmproxy (interface console)..."
        ;;
    dump)
        LOG_FILE="$MITM_DIR/traffic-$(date +%Y%m%d-%H%M%S).log"
        MITM_CMD="mitmdump --listen-port $PORT -w $LOG_FILE"
        log_info "Démarrage de mitmdump (mode dump)..."
        log_info "Les logs seront sauvegardés dans : $LOG_FILE"
        ;;
esac

echo ""
log_info "Commandes utiles :"
echo "  - Désactiver le proxy : adb shell settings put global http_proxy :0"
echo "  - Voir le proxy actuel : adb shell settings get global http_proxy"
echo "  - Certificat : $MITM_DIR/mitmproxy-ca-cert.pem"
echo ""
log_warning "Appuyez sur Ctrl+C pour arrêter le proxy"
echo ""
sleep 2

# Fonction de nettoyage à l'arrêt
cleanup() {
    echo ""
    log_info "Arrêt du proxy..."
    log_info "Désactivation du proxy sur l'appareil..."
    adb $DEVICE_OPT shell settings put global http_proxy :0
    log_success "Proxy désactivé"
    exit 0
}

# Capturer Ctrl+C
trap cleanup INT TERM

# Démarrer mitmproxy
log_success "Démarrage du proxy..."
echo ""

$MITM_CMD

# Si on arrive ici, c'est que mitmproxy s'est arrêté normalement
cleanup
