#!/bin/bash

#############################################################################
# Script: claude_review.sh
# Objectif: Faire une code review assistée par Claude API
# 
# Récupère le diff git et envoie à Claude pour une analyse approfondie
# Requiert: export CLAUDE_API_KEY="sk-..."
#############################################################################

set -e

# Configuration
REVIEW_OUTPUT="REVIEW_REPORT.md"
DIFF_FILE="/tmp/git_diff_$$.txt"
API_KEY="${CLAUDE_API_KEY:-sk-changeme}"
API_URL="https://api.anthropic.com/v1/messages"
MODEL="claude-3-5-sonnet-20241022"
CI_SYSTEM="${CI_SYSTEM:-Jenkins}"

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# ============================================================================
# Fonctions
# ============================================================================

log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

# Extraire le diff git
extract_git_diff() {
    log_info "Extraction du diff git..."
    
    if git rev-parse --git-dir > /dev/null 2>&1; then
        # Comparer avec la branche main ou master
        BASE_BRANCH=$(git rev-parse --abbrev-ref origin/main 2>/dev/null || git rev-parse --abbrev-ref origin/master 2>/dev/null || echo "main")
        
        if git diff --name-only origin/$BASE_BRANCH 2>/dev/null | head -1 &>/dev/null; then
            git diff origin/$BASE_BRANCH > "$DIFF_FILE"
            log_success "Diff extrait ($(wc -l < "$DIFF_FILE") lignes)"
        else
            # Fallback: diff des derniers commits
            git diff HEAD~1 HEAD > "$DIFF_FILE"
            log_warning "Utilisation du diff HEAD~1..HEAD"
        fi
    else
        log_error "Pas de repository git détecté!"
        exit 1
    fi
}

# Valider la clé API
validate_api_key() {
    if [ "$API_KEY" = "sk-changeme" ] || [ -z "$API_KEY" ]; then
        log_error "CLAUDE_API_KEY non configurée!"
        echo ""
        echo "Please configure: export CLAUDE_API_KEY=\"sk-your-key\""
        exit 1
    fi
    log_success "Clé API Claude configurée"
}

# Préparer le prompt pour Claude
prepare_prompt() {
    log_info "Préparation du prompt de review..."
    
    DIFF_CONTENT=$(cat "$DIFF_FILE" | head -2000)  # Limiter à 2000 lignes
    
    cat > /tmp/prompt_$$.txt << 'EOF'
Tu es un Tech Lead senior avec 15+ ans d'expérience en architecture logicielle.

Fais une code review APPROFONDIE sur le diff fourni. 

**Règles importantes:**
1. Sois CRITIQUE et constructif (pas flatteur)
2. Focus sur:
   - Maintenabilité long terme
   - Performance et scalabilité
   - Sécurité et injection attacks
   - Gestion transactionnelle Spring Batch
   - Restartabilité des jobs
   - Gestion robuste des erreurs
   - Patterns et anti-patterns
   - Tests et coverage

3. Si pas de tests: critique sévèrement
4. Recommandations prioritaires (TOP 3)
5. Exemples de code pour solutions proposées

**Format de réponse requis:**

## 📋 Résumé Exécutif
- Fichiers modifiés
- Niveau de risque: 🔴 CRITIQUE / 🟠 MAJEUR / 🟡 MINEUR
- Approbation: ✅ / ⚠️ / ❌

## 🔐 Sécurité
- Vulnérabilités détectées
- Risques de injection/XSS/CSRF
- Gestion des credentials/secrets

## ⚡ Performance
- Points d'inefficacité
- Requêtes N+1
- Allocation mémoire
- Concurrence batch

## 🏗️ Architecture
- Respect des patterns
- Couples/Dépendances problématiques
- Refactoring suggéré

## 🧪 Testing
- Coverage estimé
- Tests manquants critiques
- Stratégie de test

## ✅ Recommandations TOP 3
1. [Priorité 1]
2. [Priorité 2]
3. [Priorité 3]

## 📝 Autres Points
- [Points mineurs]

---

DIFF À ANALYSER:
```
EOF
    
    cat "$DIFF_FILE" >> /tmp/prompt_$$.txt
    
    cat >> /tmp/prompt_$$.txt << 'EOF'
```

Analyse ce diff en détail.
EOF
    
    cat /tmp/prompt_$$.txt
}

# Envoyer à Claude
send_to_claude() {
    log_info "Envoi à Claude API..."
    
    PROMPT_FILE="/tmp/prompt_$$.txt"
    PROMPT_CONTENT=$(cat "$PROMPT_FILE" | jq -Rs .)
    
    RESPONSE=$(curl -s -X POST "$API_URL" \
        -H "Content-Type: application/json" \
        -H "x-api-key: $API_KEY" \
        -H "anthropic-version: 2023-06-01" \
        -d "{
            \"model\": \"$MODEL\",
            \"max_tokens\": 4096,
            \"messages\": [{
                \"role\": \"user\",
                \"content\": $PROMPT_CONTENT
            }]
        }")
    
    echo "$RESPONSE"
}

# Parser la réponse Claude
parse_claude_response() {
    local RESPONSE="$1"
    
    # Extraire le texte du message
    REVIEW_TEXT=$(echo "$RESPONSE" | jq -r '.content[0].text // empty' 2>/dev/null)
    
    if [ -z "$REVIEW_TEXT" ]; then
        log_error "Erreur lors du parsing réponse Claude"
        echo "$RESPONSE" | jq '.' || echo "$RESPONSE"
        exit 1
    fi
    
    echo "$REVIEW_TEXT"
}

# Générer le rapport final
generate_report() {
    local REVIEW="$1"
    
    cat > "$REVIEW_OUTPUT" << EOF
# 🔍 Rapport de Code Review IA (Claude)

**Date:** $(date '+%Y-%m-%d %H:%M:%S')  
**Pipeline:** Jenkins CI/CD DevSecOps  
**Modele:** Claude 3.5 Sonnet  
**Build:** ${BUILD_NUMBER:-local}

---

## 📊 Analyse Détaillée

$REVIEW

---

## 🔗 Références
- [Spring Batch Best Practices](https://spring.io/projects/spring-batch)
- [OWASP Top 10](https://owasp.org/www-project-top-ten/)
- [Java Security Guidelines](https://www.oracle.com/java/security/)

**Genere automatiquement par:** \`claude_review.sh\` (Jenkins Pipeline)
EOF
    
    log_success "Rapport généré: $REVIEW_OUTPUT"
}

# ============================================================================
# Main
# ============================================================================

echo -e "${BLUE}════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  🤖 Code Review assistée par Claude${NC}"
echo -e "${BLUE}════════════════════════════════════════════════════════════${NC}"
echo ""

# Vérifications préalables
validate_api_key
extract_git_diff

# Préparer et envoyer à Claude
PROMPT=$(prepare_prompt)

log_info "Envoi à Claude pour analyse..."
RESPONSE=$(send_to_claude)

# Parser et générer rapport
REVIEW=$(parse_claude_response "$RESPONSE")

if [ -n "$REVIEW" ]; then
    generate_report "$REVIEW"
    echo ""
    log_success "Review complétée!"
    echo ""
    echo "=== PREVIEW du rapport ==="
    head -50 "$REVIEW_OUTPUT"
    echo ""
    echo "(Voir le fichier complet: $REVIEW_OUTPUT)"
else
    log_error "Impossible d'obtenir la review de Claude"
    exit 1
fi

# Cleanup
rm -f "$DIFF_FILE" /tmp/prompt_$$.txt

exit 0
