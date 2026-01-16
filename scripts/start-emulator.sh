#!/bin/bash

###############################################################################
# Script de démarrage de l'émulateur Android
#
# Usage: ./start-emulator.sh [AVD_NAME]
# Si aucun nom n'est fourni, liste les AVD disponibles et utilise le premier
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

# Vérifier si emulator est installé
if ! command -v emulator &> /dev/null; then
    log_error "L'émulateur Android n'est pas installé ou pas dans le PATH"
    log_info "Exécutez setup.sh pour l'installer"
    exit 1
fi

# Vérifier si adb est installé
if ! command -v adb &> /dev/null; then
    log_error "ADB n'est pas installé ou pas dans le PATH"
    exit 1
fi

# Lister les AVD disponibles
AVD_LIST=$(emulator -list-avds 2>/dev/null)

if [ -z "$AVD_LIST" ]; then
    log_error "Aucun émulateur Android (AVD) trouvé"
    log_info "Créez-en un avec : avdmanager create avd -n NOM -k 'system-images;android-34;google_apis;x86_64'"
    exit 1
fi

# Déterminer quel AVD utiliser
if [ -n "$1" ]; then
    AVD_NAME="$1"
    # Vérifier si l'AVD existe
    if ! echo "$AVD_LIST" | grep -q "^$AVD_NAME$"; then
        log_error "L'émulateur '$AVD_NAME' n'existe pas"
        log_info "Émulateurs disponibles :"
        echo "$AVD_LIST" | sed 's/^/  - /'
        exit 1
    fi
else
    # Utiliser le premier AVD disponible
    AVD_NAME=$(echo "$AVD_LIST" | head -n 1)
    log_info "Aucun émulateur spécifié, utilisation de : $AVD_NAME"
fi

log_info "=========================================="
log_info "Démarrage de l'émulateur Android"
log_info "=========================================="
echo ""

# Vérifier si l'émulateur est déjà en cours d'exécution
if adb devices | grep -q "emulator"; then
    log_warning "Un émulateur est déjà en cours d'exécution :"
    adb devices
    echo ""
    read -p "Voulez-vous le redémarrer ? (o/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Oo]$ ]]; then
        log_info "Arrêt de l'émulateur en cours..."
        adb -s $(adb devices | grep emulator | awk '{print $1}' | head -n 1) emu kill 2>/dev/null
        sleep 2
    else
        log_info "Utilisation de l'émulateur existant"
        exit 0
    fi
fi

# Options de l'émulateur
EMULATOR_OPTS=(
    "-avd" "$AVD_NAME"
    "-no-snapshot-save"          # Ne pas sauvegarder l'état à la fermeture
    "-wipe-data"                 # Démarrer avec des données propres (optionnel)
    "-gpu" "auto"                # Accélération GPU automatique
    "-skin" "1080x2400"          # Résolution d'écran
    "-memory" "4096"             # RAM allouée en MB
)

# Lire la configuration si elle existe
CONFIG_FILE="$(dirname "$0")/../config/emulator-config.ini"
if [ -f "$CONFIG_FILE" ]; then
    log_info "Chargement de la configuration depuis $CONFIG_FILE"
    source "$CONFIG_FILE"
fi

log_info "Démarrage de l'émulateur : $AVD_NAME"
log_info "Cela peut prendre 1-2 minutes..."
echo ""

# Démarrer l'émulateur en arrière-plan
emulator "${EMULATOR_OPTS[@]}" > /dev/null 2>&1 &
EMULATOR_PID=$!

log_info "Émulateur démarré (PID: $EMULATOR_PID)"
log_info "Attente du démarrage complet..."

# Attendre que l'émulateur soit prêt
TIMEOUT=180  # 3 minutes
ELAPSED=0
until adb shell getprop sys.boot_completed 2>/dev/null | grep -q "1"; do
    if [ $ELAPSED -ge $TIMEOUT ]; then
        log_error "Timeout : l'émulateur n'a pas démarré dans le temps imparti"
        exit 1
    fi

    if ! kill -0 $EMULATOR_PID 2>/dev/null; then
        log_error "L'émulateur s'est arrêté de manière inattendue"
        exit 1
    fi

    echo -n "."
    sleep 2
    ELAPSED=$((ELAPSED + 2))
done

echo ""
log_success "Émulateur prêt !"
echo ""

# Afficher les informations de l'appareil
log_info "Informations de l'appareil :"
DEVICE=$(adb devices | grep emulator | awk '{print $1}' | head -n 1)
echo "  Identifiant : $DEVICE"
echo "  Android : $(adb shell getprop ro.build.version.release)"
echo "  API Level : $(adb shell getprop ro.build.version.sdk)"
echo "  Modèle : $(adb shell getprop ro.product.model)"
echo ""

log_info "Commandes utiles :"
echo "  - Arrêter l'émulateur : adb -s $DEVICE emu kill"
echo "  - Ouvrir un shell : adb -s $DEVICE shell"
echo "  - Installer une APK : adb -s $DEVICE install app.apk"
echo ""

log_success "L'émulateur est prêt à être utilisé !"
