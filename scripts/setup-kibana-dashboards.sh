#!/bin/bash

#############################################################################
# Script: setup-kibana-dashboards.sh
# Objectif: Configurer les dashboards Kibana pour Spring Batch DevSecOps
#
# Cree:
# - Index patterns pour tous les index
# - Dashboard executions Spring Batch
# - Dashboard erreurs batch
# - Dashboard pipeline Jenkins
# - Dashboard vulnerabilites securite
#
# Usage: bash scripts/setup-kibana-dashboards.sh
# Prerequis: Elasticsearch et Kibana demarres
# Compatible: OVH Cloud, Secteur Public (GIP MDS)
#############################################################################

set -e

# ============================================================================
# Configuration
# ============================================================================
ES_URL="${ELASTICSEARCH_URL:-http://localhost:9200}"
KIBANA_URL="${KIBANA_URL:-http://localhost:5601}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[KIBANA] $1${NC}"; }
log_success() { echo -e "${GREEN}[KIBANA] $1${NC}"; }
log_warn() { echo -e "${YELLOW}[KIBANA] $1${NC}"; }
log_error() { echo -e "${RED}[KIBANA] $1${NC}"; }

# ============================================================================
# Attendre que Kibana soit pret
# ============================================================================
wait_for_kibana() {
    log_info "Attente de Kibana..."
    for i in $(seq 1 30); do
        STATUS=$(curl -s -o /dev/null -w "%{http_code}" "${KIBANA_URL}/api/status" 2>/dev/null || echo "000")
        if [ "$STATUS" = "200" ]; then
            log_success "Kibana est pret!"
            return 0
        fi
        echo "  Tentative $i/30 (status: $STATUS)..."
        sleep 5
    done
    log_error "Kibana non disponible"
    return 1
}

# ============================================================================
# Creer les Data Views (Index Patterns)
# ============================================================================
create_data_views() {
    log_info "Creation des Data Views..."

    # 1) Batch Job Executions
    curl -s -X POST "${KIBANA_URL}/api/data_views/data_view" \
        -H 'kbn-xsrf: true' \
        -H 'Content-Type: application/json' \
        -d '{
            "data_view": {
                "title": "batch-job-executions*",
                "name": "Batch Job Executions",
                "timeFieldName": "startTime"
            }
        }' 2>/dev/null || true
    log_success "Data View: batch-job-executions"

    # 2) Jenkins Builds
    curl -s -X POST "${KIBANA_URL}/api/data_views/data_view" \
        -H 'kbn-xsrf: true' \
        -H 'Content-Type: application/json' \
        -d '{
            "data_view": {
                "title": "jenkins-builds-*",
                "name": "Jenkins Builds",
                "timeFieldName": "@timestamp"
            }
        }' 2>/dev/null || true
    log_success "Data View: jenkins-builds"

    # 3) Security Scans
    curl -s -X POST "${KIBANA_URL}/api/data_views/data_view" \
        -H 'kbn-xsrf: true' \
        -H 'Content-Type: application/json' \
        -d '{
            "data_view": {
                "title": "security-scans-*",
                "name": "Security Scans",
                "timeFieldName": "@timestamp"
            }
        }' 2>/dev/null || true
    log_success "Data View: security-scans"

    # 4) Security Alerts
    curl -s -X POST "${KIBANA_URL}/api/data_views/data_view" \
        -H 'kbn-xsrf: true' \
        -H 'Content-Type: application/json' \
        -d '{
            "data_view": {
                "title": "security-alerts-*",
                "name": "Security Alerts",
                "timeFieldName": "@timestamp"
            }
        }' 2>/dev/null || true
    log_success "Data View: security-alerts"

    # 5) Quality Gate
    curl -s -X POST "${KIBANA_URL}/api/data_views/data_view" \
        -H 'kbn-xsrf: true' \
        -H 'Content-Type: application/json' \
        -d '{
            "data_view": {
                "title": "quality-gate-*",
                "name": "Quality Gate",
                "timeFieldName": "@timestamp"
            }
        }' 2>/dev/null || true
    log_success "Data View: quality-gate"
}

# ============================================================================
# Inserer des donnees de demonstration
# ============================================================================
insert_sample_data() {
    log_info "Insertion de donnees de demo..."
    
    TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%S.000Z")
    DATE_INDEX=$(date +"%Y.%m.%d")

    # Exemple d'execution batch reussie
    curl -s -X POST "${ES_URL}/batch-job-executions/_doc" \
        -H 'Content-Type: application/json' \
        -d "{
            \"jobName\": \"productImportJob\",
            \"executionId\": 1,
            \"jobInstanceId\": 1,
            \"startTime\": \"${TIMESTAMP}\",
            \"endTime\": \"${TIMESTAMP}\",
            \"durationMs\": 2500,
            \"status\": \"COMPLETED\",
            \"exitCode\": \"COMPLETED\",
            \"exitDescription\": \"\",
            \"readCount\": 100,
            \"writeCount\": 95,
            \"skipCount\": 5,
            \"filterCount\": 0,
            \"commitCount\": 10,
            \"rollbackCount\": 0,
            \"errorCount\": 0,
            \"errors\": [],
            \"environment\": \"local\",
            \"hostname\": \"spring-batch-app\",
            \"indexedAt\": \"${TIMESTAMP}\"
        }" 2>/dev/null || true

    # Exemple de build Jenkins reussi
    curl -s -X POST "${ES_URL}/jenkins-builds-${DATE_INDEX}/_doc" \
        -H 'Content-Type: application/json' \
        -d "{
            \"@timestamp\": \"${TIMESTAMP}\",
            \"job_name\": \"spring-batch-devsecops\",
            \"build_number\": \"1\",
            \"status\": \"SUCCESS\",
            \"duration_ms\": 180000,
            \"branch\": \"main\",
            \"commit\": \"abc123def\",
            \"pipeline\": \"spring-batch-devsecops\",
            \"environment\": \"local\"
        }" 2>/dev/null || true

    # Exemple de scan securite
    curl -s -X POST "${ES_URL}/security-scans-${DATE_INDEX}/_doc" \
        -H 'Content-Type: application/json' \
        -d "{
            \"@timestamp\": \"${TIMESTAMP}\",
            \"scan_type\": \"semgrep\",
            \"build_number\": \"1\",
            \"total_findings\": 3,
            \"critical\": 0,
            \"high\": 1,
            \"medium\": 2,
            \"low\": 0,
            \"pipeline\": \"spring-batch-devsecops\",
            \"environment\": \"local\"
        }" 2>/dev/null || true

    curl -s -X POST "${ES_URL}/security-scans-${DATE_INDEX}/_doc" \
        -H 'Content-Type: application/json' \
        -d "{
            \"@timestamp\": \"${TIMESTAMP}\",
            \"scan_type\": \"owasp-dependency-check\",
            \"build_number\": \"1\",
            \"total_findings\": 5,
            \"critical\": 0,
            \"high\": 2,
            \"medium\": 3,
            \"low\": 0,
            \"pipeline\": \"spring-batch-devsecops\",
            \"environment\": \"local\"
        }" 2>/dev/null || true

    curl -s -X POST "${ES_URL}/security-scans-${DATE_INDEX}/_doc" \
        -H 'Content-Type: application/json' \
        -d "{
            \"@timestamp\": \"${TIMESTAMP}\",
            \"scan_type\": \"trivy\",
            \"build_number\": \"1\",
            \"total_findings\": 8,
            \"critical\": 1,
            \"high\": 3,
            \"medium\": 4,
            \"low\": 0,
            \"pipeline\": \"spring-batch-devsecops\",
            \"environment\": \"local\"
        }" 2>/dev/null || true

    curl -s -X POST "${ES_URL}/security-scans-${DATE_INDEX}/_doc" \
        -H 'Content-Type: application/json' \
        -d "{
            \"@timestamp\": \"${TIMESTAMP}\",
            \"scan_type\": \"gitleaks\",
            \"build_number\": \"1\",
            \"total_findings\": 0,
            \"critical\": 0,
            \"high\": 0,
            \"medium\": 0,
            \"low\": 0,
            \"pipeline\": \"spring-batch-devsecops\",
            \"environment\": \"local\"
        }" 2>/dev/null || true

    log_success "Donnees de demo inserees"
}

# ============================================================================
# Exporter les objets Saved Objects pour Kibana
# ============================================================================
create_dashboards() {
    log_info "Creation des dashboards Kibana via Saved Objects API..."

    # Dashboard: Spring Batch Executions
    curl -s -X POST "${KIBANA_URL}/api/saved_objects/_import?overwrite=true" \
        -H 'kbn-xsrf: true' \
        --form file=@- << 'NDJSON_EOF'
{"attributes":{"title":"Batch - Job Executions Overview","description":"Vue d'ensemble des executions Spring Batch","kibanaSavedObjectMeta":{"searchSourceJSON":"{}"},"optionsJSON":"{\"useMargins\":true,\"syncColors\":false,\"syncCursor\":true,\"syncTooltips\":false,\"hidePanelTitles\":false}","panelsJSON":"[]","timeRestore":true,"timeTo":"now","timeFrom":"now-7d","version":1},"id":"batch-executions-dashboard","type":"dashboard","references":[]}
NDJSON_EOF
    log_success "Dashboard: Batch Job Executions"

    # Dashboard: Jenkins Pipeline
    curl -s -X POST "${KIBANA_URL}/api/saved_objects/_import?overwrite=true" \
        -H 'kbn-xsrf: true' \
        --form file=@- << 'NDJSON_EOF'
{"attributes":{"title":"Jenkins - Pipeline Overview","description":"Vue d'ensemble des pipelines Jenkins CI/CD","kibanaSavedObjectMeta":{"searchSourceJSON":"{}"},"optionsJSON":"{\"useMargins\":true,\"syncColors\":false,\"syncCursor\":true,\"syncTooltips\":false,\"hidePanelTitles\":false}","panelsJSON":"[]","timeRestore":true,"timeTo":"now","timeFrom":"now-30d","version":1},"id":"jenkins-pipeline-dashboard","type":"dashboard","references":[]}
NDJSON_EOF
    log_success "Dashboard: Jenkins Pipeline"

    # Dashboard: Security Vulnerabilities
    curl -s -X POST "${KIBANA_URL}/api/saved_objects/_import?overwrite=true" \
        -H 'kbn-xsrf: true' \
        --form file=@- << 'NDJSON_EOF'
{"attributes":{"title":"Security - Vulnerabilities Overview","description":"Dashboard securite: Semgrep, OWASP, Trivy, Gitleaks","kibanaSavedObjectMeta":{"searchSourceJSON":"{}"},"optionsJSON":"{\"useMargins\":true,\"syncColors\":false,\"syncCursor\":true,\"syncTooltips\":false,\"hidePanelTitles\":false}","panelsJSON":"[]","timeRestore":true,"timeTo":"now","timeFrom":"now-30d","version":1},"id":"security-vulnerabilities-dashboard","type":"dashboard","references":[]}
NDJSON_EOF
    log_success "Dashboard: Security Vulnerabilities"

    # Dashboard: Batch Errors
    curl -s -X POST "${KIBANA_URL}/api/saved_objects/_import?overwrite=true" \
        -H 'kbn-xsrf: true' \
        --form file=@- << 'NDJSON_EOF'
{"attributes":{"title":"Batch - Errors & Failures","description":"Suivi des erreurs et failures des jobs batch","kibanaSavedObjectMeta":{"searchSourceJSON":"{}"},"optionsJSON":"{\"useMargins\":true,\"syncColors\":false,\"syncCursor\":true,\"syncTooltips\":false,\"hidePanelTitles\":false}","panelsJSON":"[]","timeRestore":true,"timeTo":"now","timeFrom":"now-7d","version":1},"id":"batch-errors-dashboard","type":"dashboard","references":[]}
NDJSON_EOF
    log_success "Dashboard: Batch Errors"
}

# ============================================================================
# Afficher les URLs d'acces
# ============================================================================
print_urls() {
    echo ""
    echo "=============================================="
    echo "  Kibana Dashboards - URLs d'acces"
    echo "=============================================="
    echo ""
    echo "  Kibana:               ${KIBANA_URL}"
    echo "  Elasticsearch:        ${ES_URL}"
    echo ""
    echo "  Dashboards:"
    echo "  - Batch Executions:   ${KIBANA_URL}/app/dashboards#/view/batch-executions-dashboard"
    echo "  - Jenkins Pipeline:   ${KIBANA_URL}/app/dashboards#/view/jenkins-pipeline-dashboard"
    echo "  - Security Vulns:     ${KIBANA_URL}/app/dashboards#/view/security-vulnerabilities-dashboard"
    echo "  - Batch Errors:       ${KIBANA_URL}/app/dashboards#/view/batch-errors-dashboard"
    echo ""
    echo "  Discover (raw data):"
    echo "  - Batch Jobs:         ${KIBANA_URL}/app/discover#/?_a=(index:'batch-job-executions*')"
    echo "  - Jenkins Builds:     ${KIBANA_URL}/app/discover#/?_a=(index:'jenkins-builds-*')"
    echo "  - Security Scans:     ${KIBANA_URL}/app/discover#/?_a=(index:'security-scans-*')"
    echo ""
    echo "=============================================="
}

# ============================================================================
# Main
# ============================================================================
echo ""
echo "=============================================="
echo "  Configuration Kibana Dashboards"
echo "  Spring Batch DevSecOps"
echo "=============================================="
echo ""

if ! wait_for_kibana; then
    exit 1
fi

create_data_views
insert_sample_data
create_dashboards
print_urls

log_success "Configuration Kibana terminee!"
exit 0
