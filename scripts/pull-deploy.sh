#!/bin/bash
# ═══════════════════════════════════════════════════════════
#  CAC - Pull et redéploiement
#  Usage: bash scripts/pull-deploy.sh [backend|frontend|admin|all]
# ═══════════════════════════════════════════════════════════

set -e
cd /opt/cac

TARGET=${1:-all}

pull_and_rebuild() {
    local SERVICE=$1
    local REPO=$2
    local CONTAINER=$3

    echo "📥 Pull ${REPO}..."
    cd /opt/cac/${REPO}
    git pull origin main

    echo "🐳 Rebuild ${SERVICE}..."
    cd /opt/cac
    docker compose build --no-cache ${SERVICE}
    docker compose up -d ${SERVICE}

    echo "✅ ${SERVICE} mis à jour"
}

case $TARGET in
    backend)
        pull_and_rebuild backend cac-backend cac-backend
        ;;
    frontend)
        pull_and_rebuild frontend cac-website cac-frontend
        ;;
    admin)
        pull_and_rebuild admin cac-admin cac-admin
        ;;
    all)
        pull_and_rebuild backend cac-backend cac-backend
        pull_and_rebuild frontend cac-website cac-frontend
        pull_and_rebuild admin cac-admin cac-admin
        ;;
    *)
        echo "Usage: $0 [backend|frontend|admin|all]"
        exit 1
        ;;
esac

echo ""
echo "═══════════════════════════════════════════════"
echo "  ✅ Déploiement terminé — $(date)"
echo "═══════════════════════════════════════════════"
docker compose ps
