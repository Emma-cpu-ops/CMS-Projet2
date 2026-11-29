#!/bin/bash
# ==============================================================================
# Script de restauration - Projet Boutique WooCommerce (Partie 7)
# Rôle 3 : DevOps, Docker & API
# ==============================================================================

set -e

# Détection de la commande compose disponible
if docker compose version &>/dev/null; then
    COMPOSE="docker compose"
else
    COMPOSE="docker-compose"
fi

# Recherche du fichier SQL le plus récent dans sauvegardes/
SQL_FILE=$(ls -t sauvegardes/base-*.sql 2>/dev/null | head -n 1)

if [ -z "$SQL_FILE" ]; then
    if [ -f "sauvegardes/db_backup.sql" ]; then
        SQL_FILE="sauvegardes/db_backup.sql"
    else
        echo "❌ Aucun fichier SQL trouvé dans le dossier sauvegardes/ (ex: sauvegardes/base-YYYY-MM-DD.sql)."
        exit 1
    fi
fi

SQL_FILENAME=$(basename "$SQL_FILE")

echo "🚀 [1/5] Démarrage des conteneurs Docker..."
$COMPOSE up -d

echo "🔄 [2/5] Import de la base de données ($SQL_FILENAME)..."
$COMPOSE run --rm cli wp db import "/sauvegardes/$SQL_FILENAME" --allow-root

echo "🖼️ [3/5] Restauration des médias et images produits..."
MEDIA_FILE=$(ls -t sauvegardes/medias-*.tar.gz 2>/dev/null | head -n 1)
if [ -n "$MEDIA_FILE" ]; then
    MEDIA_FILENAME=$(basename "$MEDIA_FILE")
    echo "📦 Extraction de $MEDIA_FILENAME dans wp-content..."
    $COMPOSE run --rm cli tar -xzf "/sauvegardes/$MEDIA_FILENAME" -C /var/www/html/wp-content/
    echo "✅ Médias restaurés avec succès !"
fi

echo "🌐 [4/5] Remplacement des URLs (search-replace) vers http://localhost:8080..."
# Remplacement de l'adresse de dev Local de Dibé (port 10034) et autres variantes
$COMPOSE run --rm cli wp search-replace "http://localhost:10034" "http://localhost:8080" --all-tables --allow-root || true
$COMPOSE run --rm cli wp search-replace "http://boutique.local" "http://localhost:8080" --all-tables --allow-root || true
$COMPOSE run --rm cli wp search-replace "http://localhost:8888" "http://localhost:8080" --all-tables --allow-root || true

echo "🔌 [5/5] Activation des extensions et vidage du cache..."
$COMPOSE run --rm cli wp plugin install woocommerce --activate --allow-root || true
# Désactive le mode 'Coming soon' de WooCommerce pour afficher immédiatement la boutique publique
$COMPOSE run --rm cli wp option update woocommerce_coming_soon 'no' --allow-root || true
$COMPOSE run --rm cli wp cache flush --allow-root || true

echo ""
echo "=========================================================================="
echo "✅ Restauration terminée avec succès !"
echo "👉 Votre boutique Kabakourou est en ligne sur : http://localhost:8080"
echo "👉 Back-office WordPress : http://localhost:8080/wp-admin"
echo "=========================================================================="
