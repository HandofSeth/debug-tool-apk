#!/usr/bin/env python3
"""
Addon mitmproxy pour intercepter et logger les requêtes HTTP/HTTPS
"""

from mitmproxy import http, ctx
import json
import datetime
import os

class RequestLogger:
    def __init__(self):
        self.log_file = "logs/requests.log"
        # S'assurer que le dossier logs existe
        os.makedirs("logs", exist_ok=True)

        # Initialiser le fichier de log
        with open(self.log_file, "w", encoding='utf-8') as f:
            f.write("=" * 80 + "\n")
            f.write(f"Session démarrée: {datetime.datetime.now()}\n")
            f.write("=" * 80 + "\n\n")

    def request(self, flow: http.HTTPFlow):
        """Appelé quand une requête est interceptée"""
        req = flow.request
        timestamp = datetime.datetime.now().strftime("%H:%M:%S")

        # Déterminer l'emoji en fonction de la méthode
        emoji = {
            "GET": "🔵",
            "POST": "🟢",
            "PUT": "🟡",
            "DELETE": "🔴",
            "PATCH": "🟠"
        }.get(req.method, "⚪")

        # Construire le message
        log_entry = f"\n[{timestamp}] {emoji} {req.method} {req.pretty_url}\n"

        # Headers importants
        important_headers = ["Authorization", "Content-Type", "User-Agent", "Cookie"]
        headers_to_show = {k: v for k, v in req.headers.items() if k in important_headers}

        if headers_to_show:
            log_entry += "           ├─ Headers:\n"
            for key, value in headers_to_show.items():
                # Masquer les tokens/mots de passe
                if key == "Authorization" and len(value) > 20:
                    value = value[:20] + "..."
                if key == "Cookie" and len(value) > 50:
                    value = value[:50] + "..."
                log_entry += f"           │  └─ {key}: {value}\n"

        # Body de la requête (si présent)
        if req.content:
            try:
                # Essayer de parser en JSON
                body = json.loads(req.content.decode('utf-8'))
                # Masquer les mots de passe
                if isinstance(body, dict):
                    if "password" in body:
                        body["password"] = "********"
                    if "token" in body and len(str(body["token"])) > 20:
                        body["token"] = str(body["token"])[:20] + "..."

                log_entry += "           ├─ Body:\n"
                body_str = json.dumps(body, indent=2, ensure_ascii=False)
                for line in body_str.split('\n'):
                    log_entry += f"           │  {line}\n"
            except:
                # Si pas du JSON, afficher tel quel (tronqué)
                body_preview = req.content.decode('utf-8', errors='ignore')[:200]
                if body_preview:
                    log_entry += f"           ├─ Body: {body_preview}...\n"

        # Écrire dans le fichier et afficher sur stdout
        self._write_log(log_entry)
        print(log_entry, flush=True)

    def response(self, flow: http.HTTPFlow):
        """Appelé quand une réponse est reçue"""
        req = flow.request
        resp = flow.response

        # Durée de la requête en millisecondes
        duration = int((resp.timestamp_end - req.timestamp_start) * 1000)

        # Couleur selon le code de statut
        if 200 <= resp.status_code < 300:
            status_emoji = "✓"
        elif 400 <= resp.status_code < 500:
            status_emoji = "⚠"
        else:
            status_emoji = "✗"

        log_entry = f"           ├─ Status: {status_emoji} {resp.status_code} {resp.reason} ({duration}ms)\n"

        # Contenu de la réponse
        if resp.content:
            try:
                # Essayer de parser en JSON
                body = json.loads(resp.content.decode('utf-8'))
                log_entry += "           └─ Response:\n"

                # Limiter la taille de la réponse affichée
                body_str = json.dumps(body, indent=2, ensure_ascii=False)
                lines = body_str.split('\n')
                max_lines = 15

                for i, line in enumerate(lines[:max_lines]):
                    log_entry += f"              {line}\n"

                if len(lines) > max_lines:
                    log_entry += f"              ... ({len(lines) - max_lines} lignes supplémentaires)\n"
            except:
                # Si pas du JSON
                body_preview = resp.content.decode('utf-8', errors='ignore')[:300]
                if body_preview:
                    log_entry += f"           └─ Response: {body_preview}...\n"

        log_entry += "\n"

        # Écrire et afficher
        self._write_log(log_entry)
        print(log_entry, flush=True)

    def _write_log(self, message):
        """Écrire dans le fichier de log"""
        try:
            with open(self.log_file, "a", encoding='utf-8') as f:
                f.write(message)
        except Exception as e:
            ctx.log.error(f"Erreur d'écriture dans le log: {e}")

# Charger l'addon
addons = [RequestLogger()]
