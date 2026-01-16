#!/bin/bash

###############################################################################
# Android Debug Toolkit - Menu Interactif Principal
#
# Ce script fournit une interface interactive pour toutes les
# fonctionnalités de debugging Android
###############################################################################

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m'

# Répertoire du script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="$SCRIPT_DIR/scripts"

# Fonction pour afficher le header
show_header() {
    clear
    echo -e "${CYAN}"
    cat << "EOF"
╔══════════════════════════════════════════════════════════════════╗
║                                                                  ║
║           █████╗ ███╗   ██╗██████╗ ██████╗  ██████╗ ██╗██████╗  ║
║          ██╔══██╗████╗  ██║██╔══██╗██╔══██╗██╔═══██╗██║██╔══██╗ ║
║          ███████║██╔██╗ ██║██║  ██║██████╔╝██║   ██║██║██║  ██║ ║
║          ██╔══██║██║╚██╗██║██║  ██║██╔══██╗██║   ██║██║██║  ██║ ║
║          ██║  ██║██║ ╚████║██████╔╝██║  ██║╚██████╔╝██║██████╔╝ ║
║          ╚═╝  ╚═╝╚═╝  ╚═══╝╚═════╝ ╚═╝  ╚═╝ ╚═════╝ ╚═╝╚═════╝  ║
║                                                                  ║
║                    DEBUG TOOLKIT v1.0                            ║
║                  Debugging Android APK Tool                      ║
║                                                                  ║
╚══════════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
}

# Fonction pour afficher le menu
show_menu() {
    echo -e "${WHITE}════════════════════ MENU PRINCIPAL ═════════════════════${NC}"
    echo ""
    echo -e "  ${GREEN}1.${NC} Démarrer l'émulateur Android"
    echo -e "  ${GREEN}2.${NC} Installer une APK"
    echo -e "  ${GREEN}3.${NC} Voir les logs en temps réel"
    echo -e "  ${GREEN}4.${NC} Démarrer mitmproxy (interception API)"
    echo -e "  ${GREEN}5.${NC} Afficher les informations de l'appareil"
    echo -e "  ${GREEN}6.${NC} Désinstaller une application"
    echo -e "  ${GREEN}7.${NC} Gérer les appareils connectés"
    echo -e "  ${GREEN}8.${NC} Outils avancés"
    echo -e "  ${RED}0.${NC} Quitter"
    echo ""
    echo -e "${WHITE}═════════════════════════════════════════════════════════${NC}"
    echo ""
}

# Fonction pour afficher le sous-menu des outils avancés
show_advanced_menu() {
    clear
    show_header
    echo -e "${WHITE}═══════════════════ OUTILS AVANCÉS ══════════════════════${NC}"
    echo ""
    echo -e "  ${CYAN}1.${NC} Prendre un screenshot"
    echo -e "  ${CYAN}2.${NC} Enregistrer l'écran (screenrecord)"
    echo -e "  ${CYAN}3.${NC} Ouvrir un shell ADB"
    echo -e "  ${CYAN}4.${NC} Nettoyer les logs"
    echo -e "  ${CYAN}5.${NC} Redémarrer l'appareil"
    echo -e "  ${CYAN}6.${NC} Liste des packages installés"
    echo -e "  ${CYAN}7.${NC} Configurer le proxy manuellement"
    echo -e "  ${RED}0.${NC} Retour au menu principal"
    echo ""
    echo -e "${WHITE}═════════════════════════════════════════════════════════${NC}"
    echo ""
}

# Fonction pour attendre une touche
wait_key() {
    echo ""
    read -p "Appuyez sur Entrée pour continuer..." -r
}

# Fonction pour vérifier si ADB est disponible
check_adb() {
    if ! command -v adb &> /dev/null; then
        echo -e "${RED}[ERROR]${NC} ADB n'est pas installé ou pas dans le PATH"
        echo "Exécutez setup.sh pour l'installer"
        wait_key
        return 1
    fi
    return 0
}

# 1. Démarrer l'émulateur
start_emulator() {
    clear
    show_header
    echo -e "${BLUE}[INFO]${NC} Démarrage de l'émulateur..."
    echo ""
    bash "$SCRIPTS_DIR/start-emulator.sh"
    wait_key
}

# 2. Installer une APK
install_apk() {
    clear
    show_header
    check_adb || return
    echo -e "${BLUE}[INFO]${NC} Installation d'une APK"
    echo ""
    bash "$SCRIPTS_DIR/install-apk.sh"
    wait_key
}

# 3. Voir les logs
monitor_logs() {
    clear
    show_header
    check_adb || return
    echo -e "${BLUE}[INFO]${NC} Monitoring des logs Android"
    echo ""
    echo "Options de filtrage :"
    echo "  1. Filtrer par package (avec filtres API)"
    echo "  2. Tout afficher"
    echo "  3. Personnalisé"
    echo ""
    read -p "Votre choix : " LOG_CHOICE

    case $LOG_CHOICE in
        1)
            bash "$SCRIPTS_DIR/monitor-logs.sh"
            ;;
        2)
            bash "$SCRIPTS_DIR/monitor-logs.sh" -a
            ;;
        3)
            echo ""
            read -p "Tag à filtrer (ou vide) : " TAG
            read -p "Niveau (V|D|I|W|E|F ou vide) : " LEVEL

            OPTS=""
            [ -n "$TAG" ] && OPTS="$OPTS -t $TAG"
            [ -n "$LEVEL" ] && OPTS="$OPTS -l $LEVEL"

            bash "$SCRIPTS_DIR/monitor-logs.sh" $OPTS
            ;;
        *)
            echo -e "${RED}[ERROR]${NC} Choix invalide"
            wait_key
            return
            ;;
    esac
    wait_key
}

# 4. Démarrer mitmproxy
start_proxy() {
    clear
    show_header
    check_adb || return
    echo -e "${BLUE}[INFO]${NC} Démarrage de mitmproxy"
    echo ""
    echo "Mode d'interface :"
    echo "  1. Web (mitmweb) - Recommandé"
    echo "  2. Console (mitmproxy)"
    echo "  3. Dump (mitmdump)"
    echo ""
    read -p "Votre choix : " PROXY_CHOICE

    case $PROXY_CHOICE in
        1)
            bash "$SCRIPTS_DIR/start-proxy.sh" -w
            ;;
        2)
            bash "$SCRIPTS_DIR/start-proxy.sh" -m
            ;;
        3)
            bash "$SCRIPTS_DIR/start-proxy.sh" -d
            ;;
        *)
            echo -e "${RED}[ERROR]${NC} Choix invalide"
            wait_key
            return
            ;;
    esac
    wait_key
}

# 5. Afficher les informations de l'appareil
device_info() {
    clear
    show_header
    check_adb || return
    bash "$SCRIPTS_DIR/device-info.sh" -v
    wait_key
}

# 6. Désinstaller une application
uninstall_app() {
    clear
    show_header
    check_adb || return

    if ! adb devices | grep -E "emulator|device" | grep -v "List" | grep -q "device"; then
        echo -e "${RED}[ERROR]${NC} Aucun appareil ou émulateur détecté"
        wait_key
        return
    fi

    echo -e "${BLUE}[INFO]${NC} Applications installées (hors système) :"
    echo ""
    PACKAGES=$(adb shell pm list packages -3 | sed 's/package://' | sort)
    echo "$PACKAGES" | nl
    echo ""
    read -p "Sélectionnez le numéro de l'app à désinstaller : " APP_NUM

    PACKAGE=$(echo "$PACKAGES" | sed -n "${APP_NUM}p")
    if [ -z "$PACKAGE" ]; then
        echo -e "${RED}[ERROR]${NC} Sélection invalide"
        wait_key
        return
    fi

    echo ""
    echo -e "${YELLOW}[WARNING]${NC} Désinstallation de : $PACKAGE"
    read -p "Confirmer ? (o/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Oo]$ ]]; then
        if adb uninstall "$PACKAGE"; then
            echo -e "${GREEN}[SUCCESS]${NC} Application désinstallée"
        else
            echo -e "${RED}[ERROR]${NC} Échec de la désinstallation"
        fi
    else
        echo "Désinstallation annulée"
    fi
    wait_key
}

# 7. Gérer les appareils
manage_devices() {
    clear
    show_header
    check_adb || return

    echo -e "${BLUE}[INFO]${NC} Appareils connectés :"
    echo ""
    adb devices -l
    echo ""
    echo "Actions :"
    echo "  1. Redémarrer le serveur ADB"
    echo "  2. Rafraîchir la liste"
    echo "  0. Retour"
    echo ""
    read -p "Votre choix : " DEV_CHOICE

    case $DEV_CHOICE in
        1)
            echo ""
            echo -e "${BLUE}[INFO]${NC} Redémarrage du serveur ADB..."
            adb kill-server
            sleep 1
            adb start-server
            echo -e "${GREEN}[SUCCESS]${NC} Serveur ADB redémarré"
            wait_key
            ;;
        2)
            manage_devices
            ;;
        0)
            return
            ;;
        *)
            echo -e "${RED}[ERROR]${NC} Choix invalide"
            wait_key
            ;;
    esac
}

# 8. Outils avancés
advanced_tools() {
    while true; do
        show_advanced_menu
        read -p "Votre choix : " ADV_CHOICE

        case $ADV_CHOICE in
            1)
                # Screenshot
                check_adb || continue
                echo ""
                FILENAME="screenshot-$(date +%Y%m%d-%H%M%S).png"
                echo -e "${BLUE}[INFO]${NC} Capture d'écran en cours..."
                if adb exec-out screencap -p > "$FILENAME"; then
                    echo -e "${GREEN}[SUCCESS]${NC} Screenshot sauvegardé : $FILENAME"
                else
                    echo -e "${RED}[ERROR]${NC} Échec de la capture"
                fi
                wait_key
                ;;
            2)
                # Screen record
                check_adb || continue
                echo ""
                echo -e "${BLUE}[INFO]${NC} Enregistrement de l'écran..."
                echo "Appuyez sur Ctrl+C pour arrêter"
                echo ""
                REMOTE_FILE="/sdcard/screenrecord-$(date +%Y%m%d-%H%M%S).mp4"
                LOCAL_FILE="screenrecord-$(date +%Y%m%d-%H%M%S).mp4"

                adb shell screenrecord "$REMOTE_FILE"
                echo ""
                echo -e "${BLUE}[INFO]${NC} Téléchargement de la vidéo..."
                adb pull "$REMOTE_FILE" "$LOCAL_FILE"
                adb shell rm "$REMOTE_FILE"
                echo -e "${GREEN}[SUCCESS]${NC} Vidéo sauvegardée : $LOCAL_FILE"
                wait_key
                ;;
            3)
                # Shell ADB
                check_adb || continue
                echo ""
                echo -e "${BLUE}[INFO]${NC} Ouverture du shell ADB..."
                echo "Tapez 'exit' pour revenir au menu"
                echo ""
                adb shell
                wait_key
                ;;
            4)
                # Nettoyer les logs
                check_adb || continue
                echo ""
                echo -e "${BLUE}[INFO]${NC} Nettoyage des logs..."
                adb logcat -c
                echo -e "${GREEN}[SUCCESS]${NC} Logs nettoyés"
                wait_key
                ;;
            5)
                # Redémarrer
                check_adb || continue
                echo ""
                echo -e "${YELLOW}[WARNING]${NC} Redémarrage de l'appareil..."
                read -p "Confirmer ? (o/N) " -n 1 -r
                echo
                if [[ $REPLY =~ ^[Oo]$ ]]; then
                    adb reboot
                    echo -e "${GREEN}[SUCCESS]${NC} Redémarrage en cours..."
                fi
                wait_key
                ;;
            6)
                # Liste des packages
                check_adb || continue
                echo ""
                echo -e "${BLUE}[INFO]${NC} Packages installés :"
                echo ""
                echo "Type :"
                echo "  1. Toutes les applications"
                echo "  2. Applications utilisateur uniquement"
                echo "  3. Applications système"
                echo ""
                read -p "Votre choix : " PKG_TYPE

                case $PKG_TYPE in
                    1) adb shell pm list packages | sed 's/package://' | sort | less ;;
                    2) adb shell pm list packages -3 | sed 's/package://' | sort | less ;;
                    3) adb shell pm list packages -s | sed 's/package://' | sort | less ;;
                    *) echo -e "${RED}[ERROR]${NC} Choix invalide" ;;
                esac
                wait_key
                ;;
            7)
                # Configurer le proxy
                check_adb || continue
                echo ""
                echo -e "${BLUE}[INFO]${NC} Configuration du proxy"
                echo ""
                echo "  1. Activer le proxy"
                echo "  2. Désactiver le proxy"
                echo "  3. Voir le proxy actuel"
                echo ""
                read -p "Votre choix : " PROXY_CONF

                case $PROXY_CONF in
                    1)
                        read -p "IP du proxy : " PROXY_IP
                        read -p "Port du proxy : " PROXY_PORT
                        adb shell settings put global http_proxy "$PROXY_IP:$PROXY_PORT"
                        echo -e "${GREEN}[SUCCESS]${NC} Proxy configuré : $PROXY_IP:$PROXY_PORT"
                        ;;
                    2)
                        adb shell settings put global http_proxy :0
                        echo -e "${GREEN}[SUCCESS]${NC} Proxy désactivé"
                        ;;
                    3)
                        CURRENT_PROXY=$(adb shell settings get global http_proxy)
                        echo "Proxy actuel : $CURRENT_PROXY"
                        ;;
                    *)
                        echo -e "${RED}[ERROR]${NC} Choix invalide"
                        ;;
                esac
                wait_key
                ;;
            0)
                return
                ;;
            *)
                echo -e "${RED}[ERROR]${NC} Choix invalide"
                wait_key
                ;;
        esac
    done
}

# Boucle principale
main() {
    while true; do
        show_header
        show_menu
        read -p "Votre choix : " CHOICE

        case $CHOICE in
            1) start_emulator ;;
            2) install_apk ;;
            3) monitor_logs ;;
            4) start_proxy ;;
            5) device_info ;;
            6) uninstall_app ;;
            7) manage_devices ;;
            8) advanced_tools ;;
            0)
                clear
                echo -e "${GREEN}Au revoir !${NC}"
                echo ""
                exit 0
                ;;
            *)
                echo -e "${RED}[ERROR]${NC} Choix invalide"
                wait_key
                ;;
        esac
    done
}

# Lancer le menu principal
main
