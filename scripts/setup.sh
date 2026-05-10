#!/bin/bash
# ═══════════════════════════════════════════════════════════
#  CAC - Setup initial VPS (à lancer UNE SEULE FOIS)
#  Usage: sudo bash setup.sh
# ═══════════════════════════════════════════════════════════

set -e

echo "═══════════════════════════════════════════════"
echo "  CAC - Setup initial"
echo "═══════════════════════════════════════════════"

# ─── 1. Installer Docker ───
if ! command -v docker &> /dev/null; then
    echo "📦 Installation de Docker..."
    curl -fsSL https://get.docker.com | sh
    systemctl enable docker
    systemctl start docker
fi

if ! docker compose version &> /dev/null; then
    echo "📦 Installation de Docker Compose..."
    apt install -y docker-compose-plugin
fi

echo "✅ Docker $(docker --version | cut -d' ' -f3)"

# ─── 2. Installer Git ───
apt install -y git

# ─── 3. Config ───
echo ""
read -p "Ton username GitHub: " GH_USER
read -p "Nom de domaine (ex: courbevoie-athletisme.fr): " DOMAIN
read -p "Email admin: " ADMIN_EMAIL
read -sp "Mot de passe admin: " ADMIN_PASS
echo ""
read -sp "Mot de passe MySQL: " MYSQL_PASS
echo ""

# ─── 4. Créer le dossier de travail ───
mkdir -p /opt/cac
cd /opt/cac

# ─── 5. Cloner les repos ───
echo ""
echo "📥 Clonage des repos..."
git clone https://github.com/${GH_USER}/cac-backend.git   2>/dev/null || echo "cac-backend déjà cloné"
git clone https://github.com/${GH_USER}/cac-website.git   2>/dev/null || echo "cac-website déjà cloné"
git clone https://github.com/${GH_USER}/cac-admin.git     2>/dev/null || echo "cac-admin déjà cloné"

# ─── 6. Configurer le .env ───
if [ ! -f .env ]; then
    cp .env.example .env

    JWT_SECRET=$(openssl rand -base64 48 | tr -d '\n/+=')

    sed -i "s|DOMAIN=.*|DOMAIN=${DOMAIN}|" .env
    sed -i "s|MYSQL_USER=.*|MYSQL_USER=cac|" .env
    sed -i "s|MYSQL_PASSWORD=.*|MYSQL_PASSWORD=${MYSQL_PASS}|" .env
    sed -i "s|MYSQL_ROOT_PASSWORD=.*|MYSQL_ROOT_PASSWORD=${MYSQL_PASS}_root|" .env
    sed -i "s|JWT_SECRET=.*|JWT_SECRET=${JWT_SECRET}|" .env
    sed -i "s|ADMIN_EMAIL=.*|ADMIN_EMAIL=${ADMIN_EMAIL}|" .env
    sed -i "s|ADMIN_PASSWORD=.*|ADMIN_PASSWORD=${ADMIN_PASS}|" .env

    echo "✅ .env configuré"
fi

# ─── 7. Mettre le bon domaine dans Nginx ───
sed -i "s|DOMAIN_PLACEHOLDER|${DOMAIN}|g" nginx/default.conf
sed -i "s|DOMAIN_PLACEHOLDER|${DOMAIN}|g" nginx/admin.conf

# ─── 8. Build et lancement ───
echo ""
echo "🐳 Build et lancement (ça peut prendre 5-10 min)..."
docker compose build
docker compose up -d

sleep 15
docker compose ps

echo ""
echo "═══════════════════════════════════════════════"
echo "  ✅ Setup terminé !"
echo "═══════════════════════════════════════════════"
echo ""
echo "  Site   : http://${DOMAIN}"
echo "  Admin  : http://admin.${DOMAIN}"
echo "  Login  : ${ADMIN_EMAIL}"
echo ""
echo "  SSL    : sudo bash ssl.sh"
echo ""
