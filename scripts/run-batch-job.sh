#!/bin/bash
############################################################
# Script: run-batch-job.sh
# Objectif: Lancer manuellement un job Batch
############################################################

set -e

API_URL="${API_URL:-http://localhost:8080}"
JOB_NAME="${1:-productImportJob}"

echo "🚀 Lancement du job Batch: $JOB_NAME"
echo "URL API: $API_URL"
echo ""

# Vérifier que l'app est accessible
echo "⏳ Vérification de l'application..."
if ! curl -s "$API_URL/actuator/health" > /dev/null; then
    echo "❌ Erreur: L'application n'est pas accessible sur $API_URL"
    echo "Veuillez lancer: ./scripts/start-local.sh"
    exit 1
fi

echo "✅ Application accessible"
echo ""

# Lancer le job via Spring Batch (simulation)
echo "📤 Démarrage du job via l'API..."

# Option 1: Via POST vers un endpoint custom (à implémenter)
# curl -X POST "$API_URL/api/batch/jobs/$JOB_NAME/start"

# Option 2: Directement via classe main avec argument
java -jar target/spring-batch-devsecops-*.jar --job.name=$JOB_NAME 2>&1 | tee -a logs/batch-$(date +%Y%m%d_%H%M%S).log

echo ""
echo "✅ Job complété!"
echo "📊 Consultez les logs: tail -f logs/*"
