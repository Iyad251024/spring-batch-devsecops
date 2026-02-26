#!/bin/bash

#############################################################################
# Script: jenkins-es-index.sh
# Objectif: Indexer les resultats de pipeline Jenkins dans Elasticsearch
#
# Indexe:
# - Resultats builds Jenkins
# - Statuts pipeline
# - Resultats scans securite (Semgrep, OWASP, Trivy, Gitleaks)
# - Metriques et erreurs
#
# Usage: Appele automatiquement par le Jenkinsfile a la fin du pipeline
# Compatible: OVH Cloud, Secteur Public (GIP MDS)
#############################################################################

set -e

# ============================================================================
# Configuration
# ============================================================================
ES_URL="${ELASTICSEARCH_URL:-http://elasticsearch:9200}"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%S.000Z")
DATE_INDEX=$(date +"%Y.%m.%d")

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[ES-INDEX] $1${NC}"; }
log_success() { echo -e "${GREEN}[ES-INDEX] $1${NC}"; }
log_warn() { echo -e "${YELLOW}[ES-INDEX] $1${NC}"; }
log_error() { echo -e "${RED}[ES-INDEX] $1${NC}"; }

# ============================================================================
# Verification Elasticsearch
# ============================================================================
check_elasticsearch() {
    log_info "Verification connexion Elasticsearch..."
    
    for i in $(seq 1 10); do
        if curl -s -o /dev/null -w "%{http_code}" "${ES_URL}/_cluster/health" | grep -q "200"; then
            log_success "Elasticsearch disponible"
            return 0
        fi
        log_warn "Tentative $i/10 - Attente Elasticsearch..."
        sleep 3
    done
    
    log_error "Elasticsearch non disponible - Indexation ignoree"
    return 1
}

# ============================================================================
# Creer les index templates
# ============================================================================
create_index_templates() {
    log_info "Creation des index templates..."

    # Template pour les builds Jenkins
    curl -s -X PUT "${ES_URL}/_index_template/jenkins-builds-template" \
        -H 'Content-Type: application/json' \
        -d '{
            "index_patterns": ["jenkins-builds-*"],
            "template": {
                "settings": {
                    "number_of_shards": 1,
                    "number_of_replicas": 0,
                    "index.lifecycle.name": "batch-30d-policy"
                },
                "mappings": {
                    "properties": {
                        "@timestamp": { "type": "date" },
                        "job_name": { "type": "keyword" },
                        "build_number": { "type": "keyword" },
                        "status": { "type": "keyword" },
                        "duration_ms": { "type": "long" },
                        "branch": { "type": "keyword" },
                        "commit": { "type": "keyword" },
                        "pipeline": { "type": "keyword" },
                        "environment": { "type": "keyword" },
                        "stages": { "type": "nested" }
                    }
                }
            }
        }' 2>/dev/null || true

    # Template pour les scans securite
    curl -s -X PUT "${ES_URL}/_index_template/security-scans-template" \
        -H 'Content-Type: application/json' \
        -d '{
            "index_patterns": ["security-scans-*"],
            "template": {
                "settings": {
                    "number_of_shards": 1,
                    "number_of_replicas": 0
                },
                "mappings": {
                    "properties": {
                        "@timestamp": { "type": "date" },
                        "scan_type": { "type": "keyword" },
                        "build_number": { "type": "keyword" },
                        "total_findings": { "type": "integer" },
                        "critical": { "type": "integer" },
                        "high": { "type": "integer" },
                        "medium": { "type": "integer" },
                        "low": { "type": "integer" },
                        "details": { "type": "text" },
                        "pipeline": { "type": "keyword" }
                    }
                }
            }
        }' 2>/dev/null || true

    # Template pour les alertes securite
    curl -s -X PUT "${ES_URL}/_index_template/security-alerts-template" \
        -H 'Content-Type: application/json' \
        -d '{
            "index_patterns": ["security-alerts-*"],
            "template": {
                "settings": {
                    "number_of_shards": 1,
                    "number_of_replicas": 0
                },
                "mappings": {
                    "properties": {
                        "@timestamp": { "type": "date" },
                        "type": { "type": "keyword" },
                        "severity": { "type": "keyword" },
                        "count": { "type": "integer" },
                        "build_number": { "type": "keyword" },
                        "description": { "type": "text" },
                        "pipeline": { "type": "keyword" }
                    }
                }
            }
        }' 2>/dev/null || true

    log_success "Index templates crees"
}

# ============================================================================
# Indexer resultats Semgrep
# ============================================================================
index_semgrep_results() {
    log_info "Indexation resultats Semgrep..."

    for report_file in semgrep-results.json semgrep-security.json semgrep-owasp.json; do
        if [ -f "$report_file" ]; then
            FINDINGS=$(cat "$report_file" | jq '.results | length' 2>/dev/null || echo "0")
            ERRORS=$(cat "$report_file" | jq '[.results[] | select(.extra.severity == "ERROR")] | length' 2>/dev/null || echo "0")
            WARNINGS=$(cat "$report_file" | jq '[.results[] | select(.extra.severity == "WARNING")] | length' 2>/dev/null || echo "0")

            curl -s -X POST "${ES_URL}/security-scans-${DATE_INDEX}/_doc" \
                -H 'Content-Type: application/json' \
                -d "{
                    \"@timestamp\": \"${TIMESTAMP}\",
                    \"scan_type\": \"semgrep\",
                    \"report_name\": \"${report_file}\",
                    \"build_number\": \"${BUILD_NUMBER:-unknown}\",
                    \"total_findings\": ${FINDINGS},
                    \"critical\": 0,
                    \"high\": ${ERRORS},
                    \"medium\": ${WARNINGS},
                    \"low\": 0,
                    \"pipeline\": \"spring-batch-devsecops\",
                    \"environment\": \"local\"
                }" 2>/dev/null || true

            log_success "Semgrep (${report_file}): ${FINDINGS} findings"
        fi
    done
}

# ============================================================================
# Indexer resultats OWASP Dependency Check
# ============================================================================
index_owasp_results() {
    log_info "Indexation resultats OWASP..."

    REPORT_FILE="reports/dependency-check-report.json"
    if [ ! -f "$REPORT_FILE" ]; then
        REPORT_FILE="target/dependency-check-report/dependency-check-report.json"
    fi

    if [ -f "$REPORT_FILE" ]; then
        CRITICAL=$(cat "$REPORT_FILE" | jq '[.dependencies[]?.vulnerabilities[]? | select(.severity == "CRITICAL")] | length' 2>/dev/null || echo "0")
        HIGH=$(cat "$REPORT_FILE" | jq '[.dependencies[]?.vulnerabilities[]? | select(.severity == "HIGH")] | length' 2>/dev/null || echo "0")
        MEDIUM=$(cat "$REPORT_FILE" | jq '[.dependencies[]?.vulnerabilities[]? | select(.severity == "MEDIUM")] | length' 2>/dev/null || echo "0")
        LOW=$(cat "$REPORT_FILE" | jq '[.dependencies[]?.vulnerabilities[]? | select(.severity == "LOW")] | length' 2>/dev/null || echo "0")
        TOTAL=$((CRITICAL + HIGH + MEDIUM + LOW))

        curl -s -X POST "${ES_URL}/security-scans-${DATE_INDEX}/_doc" \
            -H 'Content-Type: application/json' \
            -d "{
                \"@timestamp\": \"${TIMESTAMP}\",
                \"scan_type\": \"owasp-dependency-check\",
                \"build_number\": \"${BUILD_NUMBER:-unknown}\",
                \"total_findings\": ${TOTAL},
                \"critical\": ${CRITICAL},
                \"high\": ${HIGH},
                \"medium\": ${MEDIUM},
                \"low\": ${LOW},
                \"pipeline\": \"spring-batch-devsecops\",
                \"environment\": \"local\"
            }" 2>/dev/null || true

        log_success "OWASP: C=${CRITICAL} H=${HIGH} M=${MEDIUM} L=${LOW}"
    else
        log_warn "Rapport OWASP non trouve"
    fi
}

# ============================================================================
# Indexer resultats Trivy
# ============================================================================
index_trivy_results() {
    log_info "Indexation resultats Trivy..."

    if [ -f "trivy-report.json" ]; then
        CRITICAL=$(cat trivy-report.json | jq '[.Results[]?.Vulnerabilities[]? | select(.Severity == "CRITICAL")] | length' 2>/dev/null || echo "0")
        HIGH=$(cat trivy-report.json | jq '[.Results[]?.Vulnerabilities[]? | select(.Severity == "HIGH")] | length' 2>/dev/null || echo "0")
        MEDIUM=$(cat trivy-report.json | jq '[.Results[]?.Vulnerabilities[]? | select(.Severity == "MEDIUM")] | length' 2>/dev/null || echo "0")
        LOW=$(cat trivy-report.json | jq '[.Results[]?.Vulnerabilities[]? | select(.Severity == "LOW")] | length' 2>/dev/null || echo "0")
        TOTAL=$((CRITICAL + HIGH + MEDIUM + LOW))

        curl -s -X POST "${ES_URL}/security-scans-${DATE_INDEX}/_doc" \
            -H 'Content-Type: application/json' \
            -d "{
                \"@timestamp\": \"${TIMESTAMP}\",
                \"scan_type\": \"trivy\",
                \"build_number\": \"${BUILD_NUMBER:-unknown}\",
                \"total_findings\": ${TOTAL},
                \"critical\": ${CRITICAL},
                \"high\": ${HIGH},
                \"medium\": ${MEDIUM},
                \"low\": ${LOW},
                \"pipeline\": \"spring-batch-devsecops\",
                \"environment\": \"local\"
            }" 2>/dev/null || true

        log_success "Trivy: C=${CRITICAL} H=${HIGH} M=${MEDIUM} L=${LOW}"
    else
        log_warn "Rapport Trivy non trouve"
    fi
}

# ============================================================================
# Indexer resultats Gitleaks
# ============================================================================
index_gitleaks_results() {
    log_info "Indexation resultats Gitleaks..."

    if [ -f "gitleaks-report.json" ]; then
        LEAKS=$(cat gitleaks-report.json | jq '. | length' 2>/dev/null || echo "0")

        curl -s -X POST "${ES_URL}/security-scans-${DATE_INDEX}/_doc" \
            -H 'Content-Type: application/json' \
            -d "{
                \"@timestamp\": \"${TIMESTAMP}\",
                \"scan_type\": \"gitleaks\",
                \"build_number\": \"${BUILD_NUMBER:-unknown}\",
                \"total_findings\": ${LEAKS},
                \"critical\": ${LEAKS},
                \"high\": 0,
                \"medium\": 0,
                \"low\": 0,
                \"pipeline\": \"spring-batch-devsecops\",
                \"environment\": \"local\"
            }" 2>/dev/null || true

        log_success "Gitleaks: ${LEAKS} secrets detectes"
    else
        log_warn "Rapport Gitleaks non trouve"
    fi
}

# ============================================================================
# Indexer build Jenkins global
# ============================================================================
index_build_result() {
    log_info "Indexation resultat build Jenkins..."

    curl -s -X POST "${ES_URL}/jenkins-builds-${DATE_INDEX}/_doc" \
        -H 'Content-Type: application/json' \
        -d "{
            \"@timestamp\": \"${TIMESTAMP}\",
            \"job_name\": \"${JOB_NAME:-spring-batch-devsecops}\",
            \"build_number\": \"${BUILD_NUMBER:-unknown}\",
            \"status\": \"${BUILD_STATUS:-IN_PROGRESS}\",
            \"branch\": \"${GIT_BRANCH:-unknown}\",
            \"commit\": \"${GIT_COMMIT:-unknown}\",
            \"pipeline\": \"spring-batch-devsecops\",
            \"environment\": \"local\",
            \"node\": \"${NODE_NAME:-master}\"
        }" 2>/dev/null || true

    log_success "Build Jenkins indexe: #${BUILD_NUMBER:-unknown}"
}

# ============================================================================
# Main
# ============================================================================
echo ""
echo "=============================================="
echo "  Indexation Elasticsearch - Pipeline Jenkins"
echo "=============================================="
echo ""

if ! check_elasticsearch; then
    log_warn "Indexation ignoree - Elasticsearch non disponible"
    exit 0
fi

create_index_templates
index_build_result
index_semgrep_results
index_owasp_results
index_trivy_results
index_gitleaks_results

echo ""
log_success "Indexation Elasticsearch terminee!"
echo ""

exit 0
