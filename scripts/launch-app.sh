#!/bin/bash

PACKAGE_NAME="$1"

if [ -z "$PACKAGE_NAME" ]; then
    echo "Usage: $0 <package-name>" >&2
    exit 1
fi

echo "Lancement de l'application: $PACKAGE_NAME"

# Méthode 1: Utiliser monkey pour lancer l'activité principale
adb shell monkey -p "$PACKAGE_NAME" -c android.intent.category.LAUNCHER 1 2>&1 | grep -v "Monkey" || true

# Attendre un peu que l'app démarre
sleep 3

# Vérifier si l'app tourne
if adb shell "ps | grep $PACKAGE_NAME" &> /dev/null || adb shell "ps -A | grep $PACKAGE_NAME" &> /dev/null; then
    echo "✓ Application lancée"
    exit 0
else
    echo "⚠️  L'application peut ne pas s'être lancée correctement"
    echo "   Vérifiez manuellement sur l'émulateur"
    exit 0  # Ne pas échouer, l'app peut être lancée quand même
fi
