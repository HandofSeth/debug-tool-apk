# 🚀 Android Debug Toolkit

**Système complet de debugging Android** qui permet d'intercepter toutes les requêtes HTTP/HTTPS d'une APK en temps réel avec **UNE SEULE COMMANDE**.

## 🎯 Fonctionnalités

- ✅ **Installation automatique** de l'environnement Android complet
- ✅ **Émulateur Android** intégré et préconfiguré
- ✅ **Interception HTTPS** avec certificat mitmproxy automatique
- ✅ **Affichage en temps réel** des requêtes/réponses formatées
- ✅ **Logs détaillés** avec formatage JSON et masquage des données sensibles
- ✅ **Une seule commande** pour tout déboguer

## 📋 Prérequis

- **OS**: Debian ou Ubuntu (20.04+)
- **Espace disque**: Minimum 15 GB libres
- **RAM**: Minimum 8 GB recommandés
- **CPU**: Support de la virtualisation (KVM recommandé)
- **Connexion Internet**: Requise pour l'installation

## 🚀 Installation

### 1. Télécharger ou cloner le projet

```bash
cd ~/debug-apk/android-debug-toolkit
```

### 2. Lancer l'installation

```bash
./setup.sh
```

L'installation prend environ 10-15 minutes et installe automatiquement :
- Android SDK et émulateur
- ADB (Android Debug Bridge)
- mitmproxy avec addon personnalisé
- Toutes les dépendances nécessaires

### 3. Redémarrer le terminal

```bash
source ~/.bashrc
# OU fermez et rouvrez votre terminal
```

**Important** : Si vous avez été ajouté au groupe `kvm`, déconnectez-vous et reconnectez-vous pour appliquer les changements.

## 📱 Utilisation

### Déboguer une APK (COMMANDE UNIQUE)

```bash
# 1. Placez votre APK dans le dossier
cp /chemin/vers/app.apk ~/debug-apk/android-debug-toolkit/

# 2. Lancez le debugging en UNE SEULE COMMANDE
./debug-app.sh app.apk
```

### Ce qui se passe automatiquement

1. ✓ L'émulateur Android démarre (si pas déjà lancé)
2. ✓ Le certificat mitmproxy est installé (première fois uniquement)
3. ✓ Le proxy est configuré (10.0.2.2:8080)
4. ✓ L'APK est installée et lancée
5. ✓ Toutes les requêtes HTTP/HTTPS sont interceptées et affichées

### Exemple d'output

```
🚀 Android Debug Toolkit
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

ℹ Vérification des dépendances...
✓ Dépendances OK

ℹ Vérification de l'émulateur...
✓ Émulateur déjà lancé

✓ Émulateur prêt

✓ Certificat déjà installé

ℹ Configuration du proxy (10.0.2.2:8080)...
✓ Proxy configuré: 10.0.2.2:8080

ℹ Installation de l'APK...
✓ APK installé

✓ Package: com.example.myapp

ℹ Démarrage de mitmproxy...
✓ Mitmproxy démarré (PID: 12345)

ℹ Lancement de l'application...
✓ Application lancée

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📡 INTERCEPTION DES REQUÊTES HTTP/HTTPS
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[14:23:15] 🔵 GET https://api.example.com/v1/users
           ├─ Headers:
           │  └─ Authorization: Bearer eyJ0eXAi...
           │  └─ Content-Type: application/json
           ├─ Status: ✓ 200 OK (125ms)
           └─ Response:
              {
                "users": [
                  {"id": 1, "name": "John Doe"},
                  {"id": 2, "name": "Jane Smith"}
                ]
              }

[14:23:17] 🟢 POST https://api.example.com/v1/auth/login
           ├─ Body:
           │  {
           │    "email": "user@test.com",
           │    "password": "********"
           │  }
           ├─ Status: ✓ 200 OK (234ms)
           └─ Response:
              {
                "token": "abc123def456...",
                "user": {"id": 42, "email": "user@test.com"}
              }

[14:23:19] 🔴 GET https://api.example.com/v1/profile
           ├─ Headers:
           │  └─ Authorization: Bearer invalid_token
           ├─ Status: ⚠ 401 Unauthorized (89ms)
           └─ Error:
              {
                "error": "Invalid or expired token"
              }

Appuyez sur CTRL+C pour arrêter le debugging...
```

## 🛠️ Commandes disponibles

```bash
# Déboguer une APK (commande principale)
./debug-app.sh app.apk

# Démarrer juste l'émulateur
./start-emulator.sh

# Arrêter tout proprement
./stop-all.sh

# Nettoyer les logs
./clean.sh
```

## 📂 Structure du projet

```
android-debug-toolkit/
├── README.md                   # Cette documentation
├── setup.sh                    # ⭐ Installation (1 fois)
├── debug-app.sh                # ⭐ SCRIPT PRINCIPAL
├── start-emulator.sh           # Démarrer l'émulateur seul
├── stop-all.sh                 # Arrêter tout
├── clean.sh                    # Nettoyer les logs
│
├── scripts/                    # Scripts utilitaires
│   ├── check-dependencies.sh   # Vérifier les dépendances
│   ├── wait-for-device.sh      # Attendre l'émulateur
│   ├── install-mitm-cert.sh    # Installer le certificat
│   ├── setup-proxy.sh          # Configurer le proxy
│   ├── remove-proxy.sh         # Supprimer le proxy
│   ├── get-package-name.sh     # Extraire le package name
│   └── launch-app.sh           # Lancer l'application
│
├── python/                     # Scripts Python
│   └── mitm-addon.py           # Addon mitmproxy
│
├── config/                     # Configuration
│   └── emulator-config.ini     # Config émulateur
│
├── logs/                       # Logs
│   ├── requests.log            # Requêtes interceptées
│   ├── mitmproxy.log           # Logs mitmproxy
│   └── emulator.log            # Logs émulateur
│
└── venv/                       # Environnement Python
```

## 🔧 Troubleshooting

### L'émulateur ne démarre pas

```bash
# Vérifier la virtualisation KVM
kvm-ok

# Si KVM n'est pas activé
sudo apt install cpu-checker
kvm-ok

# Vérifier que vous êtes dans le groupe kvm
groups | grep kvm

# Si non, reconnectez-vous après setup.sh
```

### Erreur de certificat HTTPS

```bash
# Réinstaller le certificat
./scripts/install-mitm-cert.sh

# Vérifier que le certificat est installé
adb shell "ls /system/etc/security/cacerts/" | grep $(openssl x509 -inform PEM -subject_hash_old -in ~/.mitmproxy/mitmproxy-ca-cert.cer | head -1)
```

### L'application ne se lance pas

```bash
# Vérifier les logs Android
adb logcat | grep -i error

# Réinstaller l'APK manuellement
adb install -r app.apk

# Lancer manuellement
adb shell monkey -p com.votre.package 1
```

### Aucune requête interceptée

```bash
# Vérifier que le proxy est configuré
adb shell settings get global http_proxy
# Devrait afficher: 10.0.2.2:8080

# Reconfigurer le proxy
./scripts/setup-proxy.sh

# Vérifier que mitmproxy tourne
ps aux | grep mitmdump
```

### Problème d'espace disque

```bash
# Nettoyer les logs
./clean.sh

# Supprimer des images système inutilisées
sdkmanager --list_installed
sdkmanager --uninstall "system-images;android-XX;..."
```

### L'installation échoue

```bash
# Vérifier les dépendances manquantes
./scripts/check-dependencies.sh

# Réinstaller les packages système
sudo apt install -y adb aapt openjdk-17-jdk python3 python3-pip

# Vérifier que le SDK est correctement installé
ls -la ~/android-sdk
source ~/.bashrc
which emulator
```

## 📊 Logs et Monitoring

### Voir les logs sauvegardés

```bash
# Logs des requêtes interceptées
cat logs/requests.log
tail -f logs/requests.log

# Logs Android de l'application
adb logcat

# Logs de l'émulateur
cat logs/emulator.log
```

### Analyser les requêtes

Toutes les requêtes sont sauvegardées dans `logs/requests.log` avec:
- ⏰ Timestamp précis
- 🎯 Méthode HTTP (GET/POST/PUT/DELETE)
- 🔗 URL complète
- 📋 Headers importants (Authorization, Content-Type, etc.)
- 📦 Body des requêtes (avec masquage des mots de passe)
- ✅ Code de réponse HTTP
- ⏱️ Temps de réponse en millisecondes
- 📄 Contenu JSON formaté

## 🔐 Sécurité et Confidentialité

- 🔒 Les mots de passe sont automatiquement masqués (`********`)
- 🔑 Les tokens sont tronqués (20 premiers caractères seulement)
- 📁 Les certificats sont stockés localement uniquement
- 🚫 Aucune donnée n'est envoyée à l'extérieur
- 🗑️ Utilisez `./clean.sh` pour effacer les logs sensibles

## 💡 Astuces

### Déboguer rapidement

```bash
# Tout en une commande
./debug-app.sh mon-app.apk
```

### Utiliser un appareil physique

```bash
# Connectez votre appareil en USB avec le debugging activé
adb devices

# Puis utilisez debug-app.sh normalement
./debug-app.sh app.apk
```

### Filtrer les logs

```bash
# Voir seulement les erreurs HTTP
tail -f logs/requests.log | grep -E "(40[0-9]|50[0-9])"

# Voir seulement les POST
tail -f logs/requests.log | grep "POST"
```

### Personnaliser l'émulateur

Éditez `~/.android/avd/debug_device.avd/config.ini` :

```ini
hw.ramSize=2048      # Réduire la RAM
hw.gpu.mode=guest    # Changer le mode GPU
```

## ❓ FAQ

**Q: Puis-je déboguer plusieurs APKs en même temps?**
R: Non, utilisez `./stop-all.sh` puis relancez avec une autre APK.

**Q: L'émulateur consomme trop de ressources**
R: Réduisez la RAM dans `~/.android/avd/debug_device.avd/config.ini`

**Q: Comment arrêter proprement?**
R: Appuyez sur `CTRL+C` ou utilisez `./stop-all.sh`

**Q: Les logs sont trop volumineux**
R: Utilisez `./clean.sh` pour nettoyer régulièrement

**Q: Puis-je utiliser mon propre émulateur?**
R: Oui, modifiez `AVD_NAME` dans `start-emulator.sh`

## 🤝 Contribution

Pour améliorer ce toolkit:
1. Signaler des bugs via issues
2. Proposer des améliorations
3. Améliorer la documentation

## 📝 Licence

MIT License - Libre d'utilisation pour le développement et le testing.

## ⚠️ Avertissement

Ce toolkit est destiné **uniquement** à des fins de:
- Développement d'applications
- Testing et debugging
- Analyse de sécurité autorisée

N'utilisez pas cet outil pour analyser des applications sans autorisation appropriée.

## 🔗 Ressources utiles

- [Documentation Android SDK](https://developer.android.com/studio/command-line)
- [Documentation ADB](https://developer.android.com/studio/command-line/adb)
- [Documentation mitmproxy](https://docs.mitmproxy.org/)
- [Guide AVD Manager](https://developer.android.com/studio/run/managing-avds)

---




