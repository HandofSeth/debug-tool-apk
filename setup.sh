#!/bin/bash
set -e  # Arrêter en cas d'erreur

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🚀 Installation Android Debug Toolkit"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 1. VÉRIFICATIONS PRÉALABLES
echo "📋 Vérifications préalables..."

# Demander sudo au début pour éviter les interruptions
echo "  Vérification des permissions sudo..."
if ! sudo -v; then
    echo -e "${RED}✗${NC} Permissions sudo requises"
    exit 1
fi

# Vérifier OS
if [ ! -f /etc/debian_version ] && [ ! -f /etc/lsb-release ]; then
    echo -e "${RED}✗${NC} Ce script est conçu pour Debian/Ubuntu uniquement"
    exit 1
fi

# Vérifier espace disque (minimum 15GB)
AVAILABLE_SPACE=$(df -BG "$HOME" | tail -1 | awk '{print $4}' | sed 's/G//')
if [ "$AVAILABLE_SPACE" -lt 15 ]; then
    echo -e "${YELLOW}⚠${NC}  Espace disque faible: ${AVAILABLE_SPACE}GB (minimum 15GB recommandé)"
    read -p "Continuer quand même ? (o/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Oo]$ ]]; then
        exit 1
    fi
fi

# Vérifier connexion internet
if ! ping -c 1 google.com &> /dev/null; then
    echo -e "${RED}✗${NC} Pas de connexion internet"
    exit 1
fi

echo -e "${GREEN}✓${NC} Vérifications OK"
echo ""

# 2. MISE À JOUR DU SYSTÈME
echo "📦 Mise à jour du système..."
sudo apt update
echo -e "${GREEN}✓${NC} Système à jour"
echo ""

# 3. INSTALLATION DES DÉPENDANCES SYSTÈME
echo "🔧 Installation des dépendances système..."

# Activer l'architecture i386 si nécessaire
if ! dpkg --print-foreign-architectures | grep -q "i386"; then
    echo "  Activation de l'architecture i386..."
    sudo dpkg --add-architecture i386
    sudo apt update
fi

sudo apt install -y \
    openjdk-17-jdk \
    wget \
    unzip \
    curl \
    git \
    python3 \
    python3-pip \
    python3-venv \
    qemu-system-x86 \
    libvirt-daemon-system \
    libvirt-clients \
    bridge-utils \
    cpu-checker \
    adb \
    aapt

echo -e "${GREEN}✓${NC} Dépendances système installées"
echo ""

# 4. VÉRIFIER LA VIRTUALISATION
echo "🖥️  Vérification de la virtualisation KVM..."
if kvm-ok &> /dev/null; then
    echo -e "${GREEN}✓${NC} KVM activé"
    # Ajouter l'utilisateur au groupe kvm
    sudo usermod -aG kvm "$USER" 2>/dev/null || true
else
    echo -e "${YELLOW}⚠${NC}  KVM n'est pas activé. L'émulateur sera plus lent."
    echo "     Pour activer KVM, vérifiez les paramètres du BIOS."
fi
echo ""

# 5. INSTALLATION ANDROID SDK COMMAND LINE TOOLS
ANDROID_SDK_ROOT="$HOME/android-sdk"
echo "📲 Installation Android SDK dans $ANDROID_SDK_ROOT..."

if [ -d "$ANDROID_SDK_ROOT" ]; then
    echo -e "${YELLOW}⚠${NC}  Android SDK déjà présent, passage..."
else
    mkdir -p "$ANDROID_SDK_ROOT"
    cd "$ANDROID_SDK_ROOT"

    # Télécharger Command Line Tools
    echo "  Téléchargement des Command Line Tools..."
    wget -q --show-progress https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip

    echo "  Extraction..."
    unzip -q commandlinetools-*.zip
    # Renommer le dossier extrait temporairement
    mv cmdline-tools latest
    # Créer la structure correcte
    mkdir -p cmdline-tools
    mv latest cmdline-tools/
    rm commandlinetools-*.zip

    cd - > /dev/null
fi

echo -e "${GREEN}✓${NC} Android SDK installé"
echo ""

# 6. CONFIGURER LES VARIABLES D'ENVIRONNEMENT
echo "⚙️  Configuration des variables d'environnement..."

# Supprimer les anciennes entrées si elles existent
sed -i '/ANDROID_HOME/d' ~/.bashrc 2>/dev/null || true
sed -i '/ANDROID_SDK_ROOT/d' ~/.bashrc 2>/dev/null || true
sed -i '/android-sdk/d' ~/.bashrc 2>/dev/null || true

# Ajouter les nouvelles
cat >> ~/.bashrc << 'EOF'

# Android SDK
export ANDROID_HOME=$HOME/android-sdk
export ANDROID_SDK_ROOT=$HOME/android-sdk
export PATH=$PATH:$ANDROID_SDK_ROOT/cmdline-tools/latest/bin
export PATH=$PATH:$ANDROID_SDK_ROOT/platform-tools
export PATH=$PATH:$ANDROID_SDK_ROOT/emulator
export PATH=$PATH:$HOME/.local/bin
EOF

# Charger les variables pour cette session
export ANDROID_HOME="$HOME/android-sdk"
export ANDROID_SDK_ROOT="$HOME/android-sdk"
export PATH="$PATH:$ANDROID_SDK_ROOT/cmdline-tools/latest/bin"
export PATH="$PATH:$ANDROID_SDK_ROOT/platform-tools"
export PATH="$PATH:$ANDROID_SDK_ROOT/emulator"
export PATH="$PATH:$HOME/.local/bin"

echo -e "${GREEN}✓${NC} Variables d'environnement configurées"
echo ""

# 7. ACCEPTER LES LICENCES ET INSTALLER LES PACKAGES ANDROID
echo "📥 Installation des packages Android SDK..."
echo "   (Cela peut prendre plusieurs minutes...)"
echo ""

yes | sdkmanager --licenses 2>&1 | grep -v "Warning" || true

echo "📦 Téléchargement et installation des packages..."
echo "   - platform-tools"
echo "   - platforms;android-33"
echo "   - system-images;android-33;google_apis;x86_64 (⚠️  ~800MB)"
echo "   - emulator"
echo "   - build-tools;33.0.2"
echo ""

sdkmanager --install \
    "platform-tools" \
    "platforms;android-33" \
    "system-images;android-33;google_apis;x86_64" \
    "emulator" \
    "build-tools;33.0.2" \
    "cmdline-tools;latest"

echo -e "${GREEN}✓${NC} Packages Android SDK installés"
echo ""

# 8. INSTALLATION DE MITMPROXY
echo "🔐 Installation de mitmproxy..."
pip3 install --user --upgrade mitmproxy 2>&1 | grep -E "(Successfully|already)" || true
echo -e "${GREEN}✓${NC} Mitmproxy installé"
echo ""

# 9. CRÉER L'ÉMULATEUR AVD
echo "📱 Création de l'émulateur Android (debug_device)..."
if avdmanager list avd 2>/dev/null | grep -q "Name: debug_device"; then
    echo -e "${YELLOW}⚠${NC}  L'émulateur 'debug_device' existe déjà"
else
    echo "no" | avdmanager create avd \
        -n "debug_device" \
        -k "system-images;android-33;google_apis;x86_64" \
        -d "pixel_5" \
        -f 2>&1 | grep -v "Warning" || true
    echo -e "${GREEN}✓${NC} Émulateur créé"
fi
echo ""

# 10. CONFIGURATION DE L'AVD
echo "⚙️  Configuration de l'émulateur..."
AVD_DIR="$HOME/.android/avd/debug_device.avd"
if [ -d "$AVD_DIR" ]; then
    # Supprimer les anciennes configurations
    sed -i '/hw.ramSize/d' "$AVD_DIR/config.ini" 2>/dev/null || true
    sed -i '/hw.gpu/d' "$AVD_DIR/config.ini" 2>/dev/null || true
    sed -i '/disk.dataPartition/d' "$AVD_DIR/config.ini" 2>/dev/null || true
    sed -i '/fastboot/d' "$AVD_DIR/config.ini" 2>/dev/null || true

    # Ajouter les nouvelles configurations
    cat >> "$AVD_DIR/config.ini" << 'EOF'
hw.ramSize=4096
hw.gpu.enabled=yes
hw.gpu.mode=auto
disk.dataPartition.size=4096M
fastboot.chosenSnapshotFile=
fastboot.forceChosenSnapshotBoot=no
fastboot.forceColdBoot=yes
EOF
    echo -e "${GREEN}✓${NC} Configuration optimisée"
fi
echo ""

# 11. CRÉER LA STRUCTURE DU PROJET
echo "📁 Création de la structure du projet..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"
mkdir -p scripts python config logs
echo -e "${GREEN}✓${NC} Structure créée"
echo ""

# 12. CRÉER UN ENVIRONNEMENT VIRTUEL PYTHON
echo "🐍 Création de l'environnement virtuel Python..."
python3 -m venv venv
source venv/bin/activate
pip install --upgrade pip --quiet
pip install mitmproxy colorama --quiet
deactivate
echo -e "${GREEN}✓${NC} Environnement virtuel Python créé"
echo ""

# 13. VÉRIFICATIONS FINALES
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ VÉRIFICATION DE L'INSTALLATION"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

check_command() {
    if command -v "$1" &> /dev/null; then
        echo -e "${GREEN}✓${NC} $1 installé"
        return 0
    else
        echo -e "${RED}✗${NC} $1 manquant"
        return 1
    fi
}

ALL_OK=true
check_command "adb" || ALL_OK=false
check_command "emulator" || ALL_OK=false
check_command "sdkmanager" || ALL_OK=false
check_command "avdmanager" || ALL_OK=false
check_command "aapt" || ALL_OK=false

# Vérifier mitmproxy dans le venv
if [ -f "$SCRIPT_DIR/venv/bin/mitmproxy" ]; then
    echo -e "${GREEN}✓${NC} mitmproxy installé (dans venv)"
else
    echo -e "${RED}✗${NC} mitmproxy manquant"
    ALL_OK=false
fi

if [ "$ALL_OK" = false ]; then
    echo ""
    echo -e "${RED}✗${NC} Certaines dépendances manquent. Relancez le script ou installez-les manuellement."
    exit 1
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🎉 Installation terminée avec succès !"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "💡 Prochaines étapes :"
echo "   1. Redémarrez votre terminal ou exécutez : source ~/.bashrc"
echo "   2. Placez votre APK dans ce dossier"
echo "   3. Lancez : ./debug-app.sh votre-app.apk"
echo ""
if groups | grep -q kvm; then
    :
else
    echo -e "${YELLOW}⚠${NC}  IMPORTANT : Vous avez été ajouté au groupe 'kvm'."
    echo "   Déconnectez-vous et reconnectez-vous pour que les changements prennent effet."
    echo ""
fi
