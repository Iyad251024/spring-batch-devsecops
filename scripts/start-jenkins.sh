#!/bin/bash

#############################################################################
# Script: start-jenkins.sh
# Objectif: Demarrer l'infrastructure Jenkins + ELK + SonarQube
#
# Usage:
#   bash scripts/start-jenkins.sh          # Demarrage standard
#   bash scripts/start-jenkins.sh --build  # Build custom Jenkins image
#   bash scripts/start-jenkins.sh --status # Verifier l'etat
#   bash scripts/start-jenkins.sh --stop   # Arreter tout
#
# Compatible: OVH Cloud, Secteur Public (GIP MDS)
#############################################################################

set -e

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Configuration
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_DIR"

log_info() { echo -e "${BLUE}[INFO] $1${NC}"; }
log_success() { echo -e "${GREEN}[OK]   $1${NC}"; }
log_warn() { echo -e "${YELLOW}[WARN] $1${NC}"; }
log_error() { echo -e "${RED}[ERR]  $1${NC}"; }

# ============================================================================
# Pre-checks
# ============================================================================
pre_checks() {
    log_info "Verification des pre-requis..."

    # Docker
    if ! command -v docker &> /dev/null; then
        log_error "Docker non installe!"
        exit 1
    fi
    log_success "Docker: $(docker --version | head -1)"

    # Docker Compose
    if ! docker compose version &> /dev/null; then
        log_error "Docker Compose non installe!"
        exit 1
    fi
    log_success "Docker Compose: $(docker compose version --short)"

    # vm.max_map_count
    MMAP=$(cat /proc/sys/vm/max_map_count 2>/dev/null || echo "0")
    if [ "$MMAP" -lt 262144 ]; then
        log_warn "vm.max_map_count=$MMAP (requis: 262144)"
        log_info "Tentative d'augmentation..."
        sudo sysctl -w vm.max_map_count=262144 2>/dev/null || true
    else
        log_success "vm.max_map_count=$MMAP"
    fi

    # Ports
    for port in 8080 8082 9000 9200 5601; do
        if lsof -i :$port > /dev/null 2>&1; then
            log_warn "Port $port deja utilise!"
        fi
    done

    # Memoire
    MEM_TOTAL=$(free -m | awk '/^Mem:/{print $2}')
    if [ "$MEM_TOTAL" -lt 6000 ]; then
        log_warn "Memoire: ${MEM_TOTAL}MB (recommande: >= 8GB)"
    else
        log_success "Memoire: ${MEM_TOTAL}MB"
    fi
}

# ============================================================================
# Demarrer l'infrastructure
# ============================================================================
start_infrastructure() {
    log_info "Demarrage de l'infrastructure..."

    docker compose up -d

    echo ""
    log_info "Attente du demarrage des services..."
    echo ""

    # Attendre que chaque service soit healthy
    services=("elasticsearch" "sonarqube" "jenkins" "kibana")
    for svc in "${services[@]}"; do
        echo -n "  $svc: "
        for i in $(seq 1 60); do
            STATUS=$(docker inspect --format='{{.State.Health.Status}}' "$svc" 2>/dev/null || echo "starting")
            if [ "$STATUS" = "healthy" ]; then
                echo -e "${GREEN}healthy${NC}"
                break
            fi
            echo -n "."
            sleep 3
        done
        if [ "$STATUS" != "healthy" ]; then
            echo -e "${YELLOW}$STATUS (may still be starting)${NC}"
        fi
    done
}

# ============================================================================
# Configurer Kibana
# ============================================================================
setup_kibana() {
    log_info "Configuration des dashboards Kibana..."
    if [ -f scripts/setup-kibana-dashboards.sh ]; then
        bash scripts/setup-kibana-dashboards.sh
    fi
}

# ============================================================================
# Afficher les URLs
# ============================================================================
print_urls() {
    echo ""
    echo -e "${CYAN}════════════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}  Spring Batch DevSecOps - Infrastructure Ready${NC}"
    echo -e "${CYAN}════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo -e "  ${GREEN}Application:${NC}     http://localhost:8080"
    echo -e "  ${GREEN}Jenkins:${NC}         http://localhost:8082"
    echo -e "  ${GREEN}SonarQube:${NC}       http://localhost:9000  (admin/admin)"
    echo -e "  ${GREEN}Elasticsearch:${NC}   http://localhost:9200"
    echo -e "  ${GREEN}Kibana:${NC}          http://localhost:5601"
    echo ""
    echo -e "  ${YELLOW}Jenkins Admin:${NC}"
    JENKINS_PASS=$(docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword 2>/dev/null || echo "voir logs Jenkins")
    echo -e "    Password: ${JENKINS_PASS}"
    echo ""
    echo -e "${CYAN}════════════════════════════════════════════════════════════${NC}"
    echo ""
}

# ============================================================================
# Status
# ============================================================================
show_status() {
    echo ""
    echo "=== Status des services ==="
    docker compose ps
    echo ""
    echo "=== Sante des services ==="
    for svc in spring-batch-app jenkins sonarqube elasticsearch kibana postgres-sonar; do
        STATUS=$(docker inspect --format='{{.State.Health.Status}}' "$svc" 2>/dev/null || echo "no-healthcheck")
        STATE=$(docker inspect --format='{{.State.Status}}' "$svc" 2>/dev/null || echo "not-running")
        printf "  %-20s %-12s %s\n" "$svc" "$STATE" "$STATUS"
    done
    echo ""
}

# ============================================================================
# Stop
# ============================================================================
stop_infrastructure() {
    log_info "Arret de l'infrastructure..."
    docker compose down
    log_success "Infrastructure arretee"
}

# ============================================================================
# Main
# ============================================================================
case "${1:-}" in
    --build)
        pre_checks
        log_info "Build custom Jenkins image..."
        docker compose build
        start_infrastructure
        setup_kibana
        print_urls
        ;;
    --status)
        show_status
        ;;
    --stop)
        stop_infrastructure
        ;;
    --help)
        echo "Usage: $0 [--build|--status|--stop|--help]"
        echo ""
        echo "  (default)  Demarrer l'infrastructure"
        echo "  --build    Build custom images puis demarrer"
        echo "  --status   Afficher l'etat des services"
        echo "  --stop     Arreter tous les services"
        echo "  --help     Afficher cette aide"
        ;;
    *)
        pre_checks
        start_infrastructure
        setup_kibana
        print_urls
        ;;
esac
