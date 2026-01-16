#!/bin/bash

APK_PATH="$1"

if [ -z "$APK_PATH" ]; then
    echo "Usage: $0 <apk-path>" >&2
    exit 1
fi

if [ ! -f "$APK_PATH" ]; then
    echo "❌ Fichier APK introuvable: $APK_PATH" >&2
    exit 1
fi

# Utiliser aapt pour extraire le package name
PACKAGE_NAME=$(aapt dump badging "$APK_PATH" 2>/dev/null | grep "package:" | sed "s/.*name='\([^']*\)'.*/\1/")

if [ -z "$PACKAGE_NAME" ]; then
    # Essayer avec aapt2 si aapt ne fonctionne pas
    PACKAGE_NAME=$(aapt2 dump badging "$APK_PATH" 2>/dev/null | grep "package:" | sed "s/.*name='\([^']*\)'.*/\1/")
fi

if [ -z "$PACKAGE_NAME" ]; then
    echo "❌ Impossible d'extraire le package name" >&2
    exit 1
fi

echo "$PACKAGE_NAME"
exit 0
