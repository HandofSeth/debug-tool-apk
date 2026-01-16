#!/bin/bash

###############################################################################
# Script d'installation d'APK sur l'émulateur Android
#
# Usage: ./install-apk.sh [chemin_vers_apk]
# Si aucun chemin n'est fourni, demande interactivement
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

# Obtenir le chemin de l'APK
if [ -n "$1" ]; then
    APK_PATH="$1"
else
    echo ""
    read -p "Chemin vers l'APK : " APK_PATH
    APK_PATH="${APK_PATH//\'/}"  # Supprimer les quotes simples
    APK_PATH="${APK_PATH//\"/}"  # Supprimer les quotes doubles
fi

# Vérifier si le fichier existe
if [ ! -f "$APK_PATH" ]; then
    log_error "Fichier introuvable : $APK_PATH"
    exit 1
fi

# Vérifier l'extension
if [[ ! "$APK_PATH" =~ \.apk$ ]]; then
    log_error "Le fichier n'est pas un APK : $APK_PATH"
    exit 1
fi

# Obtenir le nom du package depuis l'APK
log_info "Analyse de l'APK..."
if command -v aapt &> /dev/null; then
    PACKAGE_NAME=$(aapt dump badging "$APK_PATH" 2>/dev/null | grep "package: name" | sed "s/.*name='\([^']*\)'.*/\1/")
    APP_NAME=$(aapt dump badging "$APK_PATH" 2>/dev/null | grep "application-label:" | sed "s/.*application-label:'\([^']*\)'.*/\1/")
else
    log_warning "aapt non disponible, impossible d'extraire le nom du package"
    PACKAGE_NAME="unknown"
    APP_NAME="unknown"
fi

log_info "=========================================="
log_info "Installation d'APK"
log_info "=========================================="
echo ""
log_info "Fichier APK : $APK_PATH"
if [ "$PACKAGE_NAME" != "unknown" ]; then
    log_info "Package : $PACKAGE_NAME"
    log_info "Application : $APP_NAME"
fi
echo ""

# Sélectionner l'appareil si plusieurs sont connectés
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

log_info "Appareil cible : $DEVICE"

# Vérifier si l'application est déjà installée
if [ "$PACKAGE_NAME" != "unknown" ]; then
    if adb $DEVICE_OPT shell pm list packages | grep -q "package:$PACKAGE_NAME"; then
        log_warning "L'application $PACKAGE_NAME est déjà installée"
        read -p "Voulez-vous la réinstaller ? (o/N) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Oo]$ ]]; then
            log_info "Désinstallation de l'ancienne version..."
            adb $DEVICE_OPT uninstall "$PACKAGE_NAME"
            REINSTALL=true
        else
            log_info "Installation annulée"
            exit 0
        fi
    fi
fi

# Installer l'APK
log_info "Installation en cours..."
if adb $DEVICE_OPT install -r "$APK_PATH"; then
    log_success "Installation réussie !"
    echo ""

    # Afficher des informations supplémentaires
    if [ "$PACKAGE_NAME" != "unknown" ]; then
        log_info "Informations de l'application :"
        echo "  Package : $PACKAGE_NAME"

        # Obtenir la version
        VERSION=$(adb $DEVICE_OPT shell dumpsys package "$PACKAGE_NAME" 2>/dev/null | grep versionName | head -n 1 | sed 's/.*versionName=\([^ ]*\).*/\1/')
        if [ -n "$VERSION" ]; then
            echo "  Version : $VERSION"
        fi

        # Obtenir le chemin de l'APK sur l'appareil
        APK_PATH_DEVICE=$(adb $DEVICE_OPT shell pm path "$PACKAGE_NAME" 2>/dev/null | sed 's/package://')
        if [ -n "$APK_PATH_DEVICE" ]; then
            echo "  Chemin : $APK_PATH_DEVICE"
        fi

        # Obtenir l'activité principale
        MAIN_ACTIVITY=$(aapt dump badging "$APK_PATH" 2>/dev/null | grep "launchable-activity" | sed "s/.*name='\([^']*\)'.*/\1/")
        if [ -n "$MAIN_ACTIVITY" ]; then
            echo "  Activité principale : $MAIN_ACTIVITY"
            echo ""
            read -p "Voulez-vous lancer l'application ? (o/N) " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Oo]$ ]]; then
                log_info "Lancement de l'application..."
                adb $DEVICE_OPT shell am start -n "$PACKAGE_NAME/$MAIN_ACTIVITY"
                log_success "Application lancée !"
            fi
        fi
    fi

    echo ""
    log_info "Commandes utiles :"
    if [ "$PACKAGE_NAME" != "unknown" ]; then
        echo "  - Lancer l'app : adb shell monkey -p $PACKAGE_NAME 1"
        echo "  - Désinstaller : adb uninstall $PACKAGE_NAME"
        echo "  - Voir les logs : adb logcat | grep $PACKAGE_NAME"
        echo "  - Forcer l'arrêt : adb shell am force-stop $PACKAGE_NAME"
    fi

else
    log_error "Échec de l'installation"
    exit 1
fi
