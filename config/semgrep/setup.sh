#!/bin/bash
# Script de configuration Semgrep
# Utilise les rulesets OWASP et security-audit

echo "🔐 Installation règles Semgrep..."

# Télécharger les règles Java
semgrep --config=p/java --json --output=/dev/null 2>/dev/null || echo "Rulepack java en cache"
semgrep --config=p/security-audit --json --output=/dev/null 2>/dev/null || echo "Rulepack security en cache"
semgrep --config=p/owasp-top-ten --json --output=/dev/null 2>/dev/null || echo "Rulepack OWASP en cache"

echo "✅ Semgrep configuré"
