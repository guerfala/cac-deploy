#!/bin/bash
# Usage: bash utils.sh [commande]
cd /opt/cac

case $1 in
  logs)     docker compose logs -f ${2:-} ;;
  restart)  docker compose restart ${2:-}; echo "✅ Redémarré" ;;
  status)   docker compose ps ;;
  stats)    docker stats --no-stream ;;
  stop)     docker compose down; echo "✅ Arrêté" ;;
  start)    docker compose up -d; echo "✅ Démarré" ;;
  backup)
    source .env
    F="backup_$(date +%Y%m%d_%H%M%S).sql"
    docker compose exec -T mysql mysqldump -u${MYSQL_USER} -p${MYSQL_PASSWORD} cac_db > $F
    echo "✅ Backup: $F" ;;
  restore)
    source .env
    cat $2 | docker compose exec -T mysql mysql -u${MYSQL_USER} -p${MYSQL_PASSWORD} cac_db
    echo "✅ Restauré depuis $2" ;;
  mysql)
    source .env
    docker compose exec mysql mysql -u${MYSQL_USER} -p${MYSQL_PASSWORD} cac_db ;;
  deploy)
    bash scripts/pull-deploy.sh ${2:-all} ;;
  clean)
    docker system prune -f; docker image prune -f; echo "✅ Nettoyé" ;;
  *)
    echo "Commandes: logs, restart, status, stats, stop, start, backup, restore, mysql, deploy, clean"
    ;;
esac
