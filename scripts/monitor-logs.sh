#!/bin/bash

###############################################################################
# Script de monitoring des logs Android avec filtres
#
# Usage: ./monitor-logs.sh [OPTIONS]
#   -p PACKAGE    Filtrer par nom de package
#   -t TAG        Filtrer par tag
#   -l LEVEL      Niveau de log (V|D|I|W|E|F)
#   -a            Afficher tout (pas de filtre API)
#   -c            Nettoyer les logs avant de commencer
###############################################################################

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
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

# Variables par défaut
PACKAGE=""
TAG=""
LEVEL=""
SHOW_ALL=false
CLEAR_LOGS=false
API_FILTER=true

# Parser les arguments
while getopts "p:t:l:ach" opt; do
    case $opt in
        p) PACKAGE="$OPTARG" ;;
        t) TAG="$OPTARG" ;;
        l) LEVEL="$OPTARG" ;;
        a) SHOW_ALL=true; API_FILTER=false ;;
        c) CLEAR_LOGS=true ;;
        h)
            echo "Usage: $0 [OPTIONS]"
            echo "  -p PACKAGE    Filtrer par nom de package"
            echo "  -t TAG        Filtrer par tag"
            echo "  -l LEVEL      Niveau de log (V|D|I|W|E|F)"
            echo "  -a            Afficher tout (pas de filtre API)"
            echo "  -c            Nettoyer les logs avant de commencer"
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

# Si aucun package n'est spécifié, proposer de sélectionner
if [ -z "$PACKAGE" ] && [ "$SHOW_ALL" = false ]; then
    echo ""
    log_info "Applications installées (hors système) :"
    PACKAGES=$(adb $DEVICE_OPT shell pm list packages -3 | sed 's/package://' | sort)

    if [ -z "$PACKAGES" ]; then
        log_warning "Aucune application tierce installée"
        read -p "Surveiller tous les logs ? (o/N) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Oo]$ ]]; then
            SHOW_ALL=true
        else
            exit 0
        fi
    else
        echo "$PACKAGES" | nl
        echo ""
        read -p "Sélectionnez une application (numéro) ou Entrée pour tout voir : " APP_NUM

        if [ -n "$APP_NUM" ]; then
            PACKAGE=$(echo "$PACKAGES" | sed -n "${APP_NUM}p")
            if [ -z "$PACKAGE" ]; then
                log_error "Sélection invalide"
                exit 1
            fi
        fi
    fi
fi

# Nettoyer les logs si demandé
if [ "$CLEAR_LOGS" = true ]; then
    log_info "Nettoyage des logs..."
    adb $DEVICE_OPT logcat -c
    log_success "Logs nettoyés"
fi

log_info "=========================================="
log_info "Monitoring des logs Android"
log_info "=========================================="
echo ""
log_info "Appareil : $DEVICE"
[ -n "$PACKAGE" ] && log_info "Package : $PACKAGE"
[ -n "$TAG" ] && log_info "Tag : $TAG"
[ -n "$LEVEL" ] && log_info "Niveau : $LEVEL"
echo ""
log_warning "Appuyez sur Ctrl+C pour arrêter"
echo ""

# Construction de la commande logcat
LOGCAT_CMD="adb $DEVICE_OPT logcat"

# Ajouter le filtre de niveau si spécifié
if [ -n "$LEVEL" ]; then
    LOGCAT_CMD="$LOGCAT_CMD *:$LEVEL"
fi

# Fonction pour coloriser les logs
colorize_logs() {
    while IFS= read -r line; do
        # Coloriser selon le niveau de log
        if echo "$line" | grep -q " E "; then
            echo -e "${RED}$line${NC}"
        elif echo "$line" | grep -q " W "; then
            echo -e "${YELLOW}$line${NC}"
        elif echo "$line" | grep -q " I "; then
            echo -e "${GREEN}$line${NC}"
        elif echo "$line" | grep -q " D "; then
            echo -e "${CYAN}$line${NC}"
        elif echo "$line" | grep -q " V "; then
            echo -e "${PURPLE}$line${NC}"
        else
            echo "$line"
        fi
    done
}

# Fonction pour filtrer les logs API
filter_api_logs() {
    grep -E "(http|https|HTTP|HTTPS|API|api|OkHttp|Retrofit|Request|Response|GET|POST|PUT|DELETE|PATCH|curl|fetch|ajax|XMLHttpRequest|RestClient|WebSocket|ws://|wss://)" --line-buffered
}

# Exécuter logcat avec les filtres appropriés
if [ "$SHOW_ALL" = true ]; then
    # Afficher tout
    if [ -n "$TAG" ]; then
        $LOGCAT_CMD | grep --line-buffered "$TAG" | colorize_logs
    else
        $LOGCAT_CMD | colorize_logs
    fi
elif [ -n "$PACKAGE" ]; then
    # Filtrer par package
    if [ "$API_FILTER" = true ]; then
        # Filtrer par package ET API
        if [ -n "$TAG" ]; then
            $LOGCAT_CMD | grep --line-buffered "$PACKAGE" | grep --line-buffered "$TAG" | filter_api_logs | colorize_logs
        else
            $LOGCAT_CMD | grep --line-buffered "$PACKAGE" | filter_api_logs | colorize_logs
        fi
    else
        # Filtrer seulement par package
        if [ -n "$TAG" ]; then
            $LOGCAT_CMD | grep --line-buffered "$PACKAGE" | grep --line-buffered "$TAG" | colorize_logs
        else
            $LOGCAT_CMD | grep --line-buffered "$PACKAGE" | colorize_logs
        fi
    fi
elif [ -n "$TAG" ]; then
    # Filtrer par tag
    if [ "$API_FILTER" = true ]; then
        $LOGCAT_CMD | grep --line-buffered "$TAG" | filter_api_logs | colorize_logs
    else
        $LOGCAT_CMD | grep --line-buffered "$TAG" | colorize_logs
    fi
elif [ "$API_FILTER" = true ]; then
    # Filtrer seulement les API calls
    $LOGCAT_CMD | filter_api_logs | colorize_logs
else
    # Tout afficher
    $LOGCAT_CMD | colorize_logs
fi
