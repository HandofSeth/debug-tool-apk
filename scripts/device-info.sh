#!/bin/bash

###############################################################################
# Script d'affichage des informations de l'appareil Android
#
# Usage: ./device-info.sh [-v]
#   -v    Mode verbose (affiche plus d'informations)
###############################################################################

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
section() { echo -e "${CYAN}═══ $1 ═══${NC}"; }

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

# Variables
VERBOSE=false

# Parser les arguments
while getopts "vh" opt; do
    case $opt in
        v) VERBOSE=true ;;
        h)
            echo "Usage: $0 [-v]"
            echo "  -v    Mode verbose"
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

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║         INFORMATIONS DE L'APPAREIL ANDROID                     ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# Informations générales
section "APPAREIL"
echo "  Identifiant       : $DEVICE"
echo "  Fabricant         : $(adb $DEVICE_OPT shell getprop ro.product.manufacturer)"
echo "  Modèle            : $(adb $DEVICE_OPT shell getprop ro.product.model)"
echo "  Nom de l'appareil : $(adb $DEVICE_OPT shell getprop ro.product.name)"
echo "  Type              : $(adb $DEVICE_OPT shell getprop ro.build.characteristics)"
echo ""

# Système
section "SYSTÈME"
echo "  Android           : $(adb $DEVICE_OPT shell getprop ro.build.version.release)"
echo "  API Level         : $(adb $DEVICE_OPT shell getprop ro.build.version.sdk)"
echo "  Build ID          : $(adb $DEVICE_OPT shell getprop ro.build.id)"
echo "  Version incr.     : $(adb $DEVICE_OPT shell getprop ro.build.version.incremental)"
echo "  Security patch    : $(adb $DEVICE_OPT shell getprop ro.build.version.security_patch)"
echo ""

# Matériel
section "MATÉRIEL"
CPU_ABI=$(adb $DEVICE_OPT shell getprop ro.product.cpu.abi)
echo "  CPU ABI           : $CPU_ABI"
echo "  CPU ABI2          : $(adb $DEVICE_OPT shell getprop ro.product.cpu.abilist)"
echo "  Board             : $(adb $DEVICE_OPT shell getprop ro.product.board)"
echo ""

# Écran
section "ÉCRAN"
SCREEN_DENSITY=$(adb $DEVICE_OPT shell wm density | grep "Physical density" | awk '{print $3}')
SCREEN_SIZE=$(adb $DEVICE_OPT shell wm size | grep "Physical size" | awk '{print $3}')
echo "  Résolution        : $SCREEN_SIZE"
echo "  Densité           : $SCREEN_DENSITY dpi"
echo ""

# Mémoire et Stockage
section "MÉMOIRE & STOCKAGE"
if [ "$VERBOSE" = true ]; then
    MEMINFO=$(adb $DEVICE_OPT shell cat /proc/meminfo | grep MemTotal | awk '{print $2}')
    MEMINFO_MB=$((MEMINFO / 1024))
    echo "  RAM totale        : $MEMINFO_MB MB"

    STORAGE=$(adb $DEVICE_OPT shell df /data | tail -n 1)
    STORAGE_TOTAL=$(echo "$STORAGE" | awk '{print $2}')
    STORAGE_USED=$(echo "$STORAGE" | awk '{print $3}')
    STORAGE_FREE=$(echo "$STORAGE" | awk '{print $4}')
    echo "  Stockage total    : $(($STORAGE_TOTAL / 1024)) MB"
    echo "  Stockage utilisé  : $(($STORAGE_USED / 1024)) MB"
    echo "  Stockage libre    : $(($STORAGE_FREE / 1024)) MB"
else
    echo "  (Utilisez -v pour voir les détails)"
fi
echo ""

# Réseau
section "RÉSEAU"
WIFI_STATUS=$(adb $DEVICE_OPT shell dumpsys wifi | grep "Wi-Fi is" | head -n 1)
IP_ADDR=$(adb $DEVICE_OPT shell ip addr show wlan0 2>/dev/null | grep "inet " | awk '{print $2}' | cut -d/ -f1)
if [ -z "$IP_ADDR" ]; then
    IP_ADDR="Non connecté"
fi
echo "  Wi-Fi             : $WIFI_STATUS"
echo "  Adresse IP        : $IP_ADDR"

# Proxy
PROXY=$(adb $DEVICE_OPT shell settings get global http_proxy)
if [ -n "$PROXY" ] && [ "$PROXY" != "null" ] && [ "$PROXY" != ":0" ]; then
    echo "  Proxy HTTP        : $PROXY"
else
    echo "  Proxy HTTP        : Non configuré"
fi
echo ""

# Batterie
section "BATTERIE"
BATTERY_LEVEL=$(adb $DEVICE_OPT shell dumpsys battery | grep level | awk '{print $2}')
BATTERY_STATUS=$(adb $DEVICE_OPT shell dumpsys battery | grep status | awk '{print $2}')
BATTERY_HEALTH=$(adb $DEVICE_OPT shell dumpsys battery | grep health | awk '{print $2}')
echo "  Niveau            : $BATTERY_LEVEL%"
echo "  Statut            : $BATTERY_STATUS (2=Charging, 3=Discharging, 5=Full)"
echo "  Santé             : $BATTERY_HEALTH (2=Good)"
echo ""

# Applications installées
section "APPLICATIONS"
APP_COUNT_TOTAL=$(adb $DEVICE_OPT shell pm list packages | wc -l)
APP_COUNT_USER=$(adb $DEVICE_OPT shell pm list packages -3 | wc -l)
APP_COUNT_SYSTEM=$(adb $DEVICE_OPT shell pm list packages -s | wc -l)
echo "  Total             : $APP_COUNT_TOTAL"
echo "  Utilisateur       : $APP_COUNT_USER"
echo "  Système           : $APP_COUNT_SYSTEM"
echo ""

# Informations supplémentaires en mode verbose
if [ "$VERBOSE" = true ]; then
    section "PROCESSUS EN COURS"
    RUNNING_APPS=$(adb $DEVICE_OPT shell ps | grep -v "^root" | grep -v "^system" | head -n 10)
    echo "$RUNNING_APPS" | awk '{print "  "$9}' | head -n 10
    echo ""

    section "APPLICATIONS RÉCENTES (dernières installées)"
    adb $DEVICE_OPT shell pm list packages -3 | sed 's/package://' | head -n 10 | while read pkg; do
        echo "  - $pkg"
    done
    echo ""

    section "PROPRIÉTÉS BUILD"
    echo "  Fingerprint       : $(adb $DEVICE_OPT shell getprop ro.build.fingerprint)"
    echo "  Build tags        : $(adb $DEVICE_OPT shell getprop ro.build.tags)"
    echo "  Build type        : $(adb $DEVICE_OPT shell getprop ro.build.type)"
    echo ""
fi

# État de l'émulateur (si applicable)
if echo "$DEVICE" | grep -q "emulator"; then
    section "ÉMULATEUR"
    AVD_NAME=$(adb $DEVICE_OPT emu avd name 2>/dev/null)
    if [ -n "$AVD_NAME" ]; then
        echo "  Nom AVD           : $AVD_NAME"
    fi
    echo "  Port              : $(echo $DEVICE | sed 's/emulator-//')"
    echo ""
fi

echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

log_info "Commandes utiles :"
echo "  - Redémarrer : adb reboot"
echo "  - Shell : adb shell"
echo "  - Screenshot : adb exec-out screencap -p > screen.png"
echo "  - Enregistrement : adb shell screenrecord /sdcard/video.mp4"
echo ""
