#!/bin/bash
# Script d'analyse Trivy pour images Docker
# Scan des vulnérabilités dans l'image Docker

IMAGE=${1:-spring-batch-devsecops:latest}
SEVERITY=${2:-HIGH,CRITICAL}

echo "🔒 Scan Trivy - Image: $IMAGE"
echo "📊 Sévérité: $SEVERITY"
echo ""

# Scan local (sans accès internet)
trivy image \
    --severity "$SEVERITY" \
    --format json \
    --output trivy-full-report.json \
    "$IMAGE"

# Rapport étendu
trivy image \
    --severity "$SEVERITY" \
    --format table \
    "$IMAGE"

echo ""
echo "✅ Scan complété"
echo "📄 Rapport: trivy-full-report.json"
