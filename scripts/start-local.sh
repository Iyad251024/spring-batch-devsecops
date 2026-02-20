#!/bin/bash
############################################################
# Script: start-local.sh
# Objectif: Lancer l'environnement local complet
############################################################

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}ℹ️  $1${NC}"; }
log_success() { echo -e "${GREEN}✅ $1${NC}"; }
log_error() { echo -e "${RED}❌ $1${NC}"; }
log_warning() { echo -e "${YELLOW}⚠️  $1${NC}"; }

# ============================================================================
# Préparation
# ============================================================================

echo -e "${BLUE}════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  🚀 Démarrage Environnement Local - Spring Batch DevSecOps${NC}"
echo -e "${BLUE}════════════════════════════════════════════════════════════${NC}"
echo ""

# Créer les répertoires nécessaires
log_info "Création des répertoires..."
mkdir -p data logs

# Créer un fichier CSV de demo s'il n'existe pas
if [ ! -f data/products.csv ]; then
    log_warning "Création fichier CSV de démo..."
    mkdir -p data
    cat > data/products.csv << 'EOF'
code,name,description,price,quantity
DEMO-001,Produit Demo 1,Description produit 1,99.99,10
DEMO-002,Produit Demo 2,Description produit 2,149.99,5
DEMO-003,Produit Demo 3,Description produit 3,199.99,8
EOF
    log_success "Fichier CSV de démo créé"
fi

# ============================================================================
# Compilation
# ============================================================================

log_info "Compilation du projet..."
if command -v mvn &> /dev/null; then
    mvn clean package -DskipTests -q
    log_success "Compilation réussie"
else
    log_error "Maven non trouvé. Veuillez installer Maven 3.8+."
    exit 1
fi

# ============================================================================
# Docker Compose
# ============================================================================

log_info "Lancement des services Docker..."

if docker-compose --version &> /dev/null; then
    docker-compose up -d
    DC_CMD="docker-compose"
else
    docker compose up -d
    DC_CMD="docker compose"
fi

log_success "Services Docker lancés"

# ============================================================================
# Attendre que les services soient prêts
# ============================================================================

log_info "Attente démarrage des services..."
sleep 10

# Vérifier SonarQube
log_info "Vérification SonarQube..."
for i in {1..30}; do
    if curl -s -o /dev/null http://localhost:9000/api/system/health; then
        log_success "SonarQube prêt (http://localhost:9000)"
        break
    fi
    if [ $i -eq 30 ]; then
        log_warning "SonarQube non réactif après 30s (peut prendre plus de temps au premier démarrage)"
    fi
    sleep 1
done

# Vérifier Spring Batch App
log_info "Vérification Spring Batch App..."
for i in {1..30}; do
    if curl -s -o /dev/null http://localhost:8080/actuator/health; then
        log_success "Spring Batch App prêt (http://localhost:8080)"
        break
    fi
    if [ $i -eq 30 ]; then
        log_warning "Spring Batch App non réactif après 30s (peut prendre plus de temps)"
    fi
    sleep 1
done

# ============================================================================
# Afficher les URLs d'accès
# ============================================================================

echo ""
echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}  ✅ Environnement Local Démarré${NC}"
echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"
echo ""

echo "📍 URLs d'accès:"
echo "  • Spring Batch App: http://localhost:8080"
echo "  • Actuator Health:  http://localhost:8080/actuator/health"
echo "  • H2 Console:       http://localhost:8080/h2-console"
echo "  • SonarQube:        http://localhost:9000"
echo ""

echo "📊 Credentials:"
echo "  • SonarQube Admin"
echo "    - User: admin"
echo "    - Password: admin"
echo ""

echo "📝 Données:"
echo "  • CSV input: ./data/products.csv"
echo "  • Database: H2 in-memory"
echo "  • Logs: ./logs/"
echo ""

echo "🐳 Commandes Docker utiles:"
echo "  • Voir les logs:        $DC_CMD logs -f"
echo "  • Arrêter services:     $DC_CMD down"
echo "  • Arrêter + volumes:    $DC_CMD down -v"
echo ""

log_success "Prêt à utiliser!"
log_info "Consultez le README.md pour les prochaines étapes"
