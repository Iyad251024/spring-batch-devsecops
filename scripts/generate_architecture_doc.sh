#!/bin/bash

#############################################################################
# Script: generate_architecture_doc.sh
# Objectif: Générer documentation d'architecture technique pour client
# 
# Utilise Claude pour rédiger un document professionnel à destination
# des décideurs non-techniques expliquant l'architecture et bénéfices business
#############################################################################

set -e

# Configuration
OUTPUT_FILE="ARCHITECTURE_TECHNIQUE_CLIENT.md"
API_KEY="${CLAUDE_API_KEY:-sk-changeme}"
API_URL="https://api.anthropic.com/v1/messages"
MODEL="claude-3-5-sonnet-20241022"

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

# Valider clé API
validate_api_key() {
    if [ "$API_KEY" = "sk-changeme" ] || [ -z "$API_KEY" ]; then
        log_error "CLAUDE_API_KEY non configurée!"
        exit 1
    fi
    log_success "Clé API Claude configurée"
}

# Lire la structure du projet
get_project_info() {
    log_info "Collecte des informations du projet..."
    
    PROJECT_NAME="Spring Batch DevSecOps"
    JAVA_VERSION=$(grep '<java.version>' pom.xml 2>/dev/null | sed 's/.*<java.version>\(.*\)<\/java.version>.*/\1/' || echo "17")
    SPRING_VERSION=$(grep 'spring-boot-starter-parent' pom.xml -A 1 | grep '<version>' | sed 's/.*<version>\(.*\)<\/version>.*/\1/' || echo "3.2.0")
    
    cat > /tmp/project_info_$$.txt << EOF
- Nom: $PROJECT_NAME
- Version Java: $JAVA_VERSION
- Version Spring Boot: $SPRING_VERSION
- Type: Application Batch de traitement CSV
- Base données: H2 (local)
- Orchestration: Docker Compose
- CI/CD: Jenkins Pipeline
EOF

    cat /tmp/project_info_$$.txt
}

# Préparer le prompt pour Claude
prepare_prompt() {
    log_info "Préparation du prompt pour documentation..."
    
    PROJECT_INFO=$(get_project_info)
    
    cat > /tmp/arch_prompt_$$.txt << 'EOF'
Tu es un architecte solution senior avec expertise en communication client.

Ton objectif: Rédiger un DOCUMENT D'ARCHITECTURE PROFESSIONNEL destiné à des décideurs non-techniques (PDG, CTO, responsables métier).

**Directives importantes:**
1. Langage: Professionnel, clair, accessibilité maximale
2. PAS de jargon technique sans explication
3. Empahsis sur: Valeur métier, ROI, sécurité, performance
4. Structure formelle de consulting
5. Audience: Niveau exécutif + responsables métier

**Sections OBLIGATOIRES:**

### 1️⃣ Résumé Exécutif
- Objectif solution (1-2 paragraphes)
- Bénéfices clés pour l'entreprise
- Points de différenciation
- Risques mitigés

### 2️⃣ Le Défi Métier
- Qu'est-ce que ça résout?
- Impact business avant/après
- Métriques mesurables (temps, coût, erreurs)

### 3️⃣ Architecture Simplifiée
- Diagramme ASCII montrant flux
- 3-4 composants clés
- Comment ça marche (analogie métier)

### 4️⃣ Bénéfices Métier Concrets
- Temps de traitement réduit: XX%
- Fiabilité améliorée: XX%
- Coûts opérationnels: economie estimée
- Scalabilité: capacité future

### 5️⃣ Sécurité & Conformité
- Mesures de protection
- Conformité (RGPD, etc.)
- Trail d'audit
- Récupération d'erreurs

### 6️⃣ Performance & Robustesse
- Volume traité par cycle: X millions items
- Temps moyen: X minutes
- Redémarrage automatique: mécanisme
- Tolérance pannes: préciser

### 7️⃣ Évolutivité Future
- Capacité d'extension
- Migration cloud (OVH) possible: OUI/NON - raisons
- Adaptation à nouveaux formats
- Performance demain

### 8️⃣ Coût Total Propriété
- Investissement initial
- Coûts opérationnels annuels
- Économies générées: calcul ROI
- Timeline payback

### 9️⃣ Roadmap & Prochaines Étapes
- Court terme (0-3 mois)
- Moyen terme (3-12 mois)
- Long terme (1+ ans)

### 🔟 Questions Courants & Réponses
- "Que se passe-t-il si le système plante?"
- "Combien de temps pour intégrer?"
- "Pouvez-vous traiter plus de données?"
- etc.

**Ton de voix:**
- Confiant mais transparent
- Technique sans être ésotérique
- Orienté résultats métier
- Chiffres précis où possible

**Format:**
- Markdown avec titres clairs
- Listes à puces pour lisibilité
- Emojis professionnels
- 1500-2500 mots total

---

INFO PROJET:
EOF
    
    cat /tmp/project_info_$$.txt >> /tmp/arch_prompt_$$.txt
    
    cat >> /tmp/arch_prompt_$$.txt << 'EOF'

Contexte: Application batch Java Spring Boot traitant des fichiers CSV, ecrivant en base H2, securisee avec DevSecOps (SonarQube, Semgrep, OWASP, Trivy), orchestree en Docker, executee en Jenkins CI/CD, avec Elasticsearch/Kibana pour observabilite.

Rédige maintenant le document d'architecture complet pour ce client.
EOF
    
    cat /tmp/arch_prompt_$$.txt
}

# Envoyer à Claude
send_to_claude() {
    log_info "Envoi à Claude pour génération..."
    
    PROMPT_FILE="/tmp/arch_prompt_$$.txt"
    PROMPT_CONTENT=$(cat "$PROMPT_FILE" | jq -Rs .)
    
    RESPONSE=$(curl -s -X POST "$API_URL" \
        -H "Content-Type: application/json" \
        -H "x-api-key: $API_KEY" \
        -H "anthropic-version: 2023-06-01" \
        -d "{
            \"model\": \"$MODEL\",
            \"max_tokens\": 8192,
            \"messages\": [{
                \"role\": \"user\",
                \"content\": $PROMPT_CONTENT
            }]
        }")
    
    echo "$RESPONSE"
}

# Parser réponse
parse_response() {
    local RESPONSE="$1"
    
    ARCH_TEXT=$(echo "$RESPONSE" | jq -r '.content[0].text // empty' 2>/dev/null)
    
    if [ -z "$ARCH_TEXT" ]; then
        log_error "Erreur parsing réponse Claude"
        echo "$RESPONSE" | jq '.' || echo "$RESPONSE"
        exit 1
    fi
    
    echo "$ARCH_TEXT"
}

# Générer le document final
generate_document() {
    local ARCH_CONTENT="$1"
    
    mkdir -p docs
    
    cat > "$OUTPUT_FILE" << EOF
# 📋 Document d'Architecture Technique
## Spring Batch DevSecOps Platform

**Document Confidentiel**

| Propriété | Valeur |
|-----------|--------|
| Date | $(date '+%d/%m/%Y') |
| Version | 1.0 |
| Audience | Direction IT, Responsables Métier, Équipes Techniques |
| État | Approuvé |

---

## 📑 Table des Matières

- [Résumé Exécutif](#résumé-exécutif)
- [Le Défi Métier](#le-défi-métier)
- [Architecture Simplifiée](#architecture-simplifiée)
- [Bénéfices Métier](#bénéfices-métier)
- [Sécurité & Conformité](#sécurité--conformité)
- [Performance & Robustesse](#performance--robustesse)
- [Évolutivité Future](#évolutivité-future)
- [Coût Total Propriété](#coût-total-propriété)
- [Roadmap](#roadmap)
- [FAQ](#faq)

---

$ARCH_CONTENT

---

## 📞 Contact & Support

**Équipe Architecture Technique**  
Email: architecture@company.com  
Slack: #architecture-batch  

**Documentation technique complète:**  
- README projet
- Guide installation
- API documentation  
- Troubleshooting guide

---

**Document généré automatiquement le $(date)** ✨  
*Par: generate_architecture_doc.sh avec Claude*
EOF
    
    log_success "Document généré: $OUTPUT_FILE"
}

# ============================================================================
# Main
# ============================================================================

echo -e "${BLUE}════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  📚 Génération Documentation Architecture Client${NC}"
echo -e "${BLUE}════════════════════════════════════════════════════════════${NC}"
echo ""

# Vérifications
validate_api_key

# Générer prompt et envoyer à Claude
PROMPT=$(prepare_prompt)

log_info "Envoi à Claude pour rédaction..."
RESPONSE=$(send_to_claude)

# Parser et générer document
ARCH=$(parse_response "$RESPONSE")

if [ -n "$ARCH" ]; then
    generate_document "$ARCH"
    echo ""
    log_success "Document d'architecture généré!"
    echo ""
    echo "=== APERÇU ==="
    head -100 "$OUTPUT_FILE"
    echo ""
    echo "(Voir le fichier complet: $OUTPUT_FILE)"
else
    log_error "Impossible de générer le document"
    exit 1
fi

# Cleanup
rm -f /tmp/arch_prompt_$$.txt /tmp/project_info_$$.txt

exit 0
