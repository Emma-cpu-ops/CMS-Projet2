# Kabakourou

Projet de boutique en ligne réalisé en groupe pour le cours CMS et e-commerce. Nous avons choisi une savonnerie artisanale fictive à Marseille et construit le site avec WordPress et WooCommerce.

## L'équipe

- **Allan** : identité visuelle et thème.
- **Dibé** : catalogue et note de cadrage.
- **Emmanuelle** : Docker, sauvegarde/restauration et tests de l'API.

## La boutique

Kabakourou vend des savons et des soins solides. La charte utilise le bleu mer (`#1F5A7A`), le blanc cassé (`#FAF8F4`) et le sable (`#E3C9A0`). Le logo est dans [`charte/`](charte/), et le thème exporté est dans [`theme/`](theme/).

## Lancer le site

Il faut Docker et Docker Compose. Depuis la racine du dépôt :

```bash
cp .env.example .env
# Compléter les valeurs de développement dans .env
docker-compose up -d
bash scripts/restauration.sh
```

Le script restaure la base et les médias de [`sauvegardes/`](sauvegardes/), puis installe le thème exporté.

- Boutique : <http://localhost:8080>
- Administration : <http://localhost:8080/wp-admin>

Le fichier `.env` ne doit pas être ajouté à Git. Compose lance la base MariaDB, WordPress et WP-CLI. Mailpit n'est pas encore inclus dans Compose.

## Captures

| Vue | Capture |
|---|---|
| Accueil | ![Accueil](charte/captures/01-accueil.png) |
| Fiche produit | ![Fiche produit](charte/captures/02-produit.png) |
| Panier | ![Panier](charte/captures/03-panier.png) |
| Commande | ![Coordonnées et livraison](charte/captures/04-commande-coordonnees-livraison.png) |
| Paiement et consentement | ![Paiement et consentement](charte/captures/04-commande-paiement-consentement.png) |
| Vue mobile à 390 px | ![Vue mobile](charte/captures/05-mobile-390px.png) |
| Restauration Docker | ![Site restauré dans Docker](charte/captures/06-docker-restauration.png) |
| E-mail de commande dans Mailpit | ![E-mail Mailpit](charte/captures/07-mailpit-confirmation.png) |

Les captures de l'accueil, de la fiche produit, du panier, de la commande, du mobile et de la restauration sont présentes. Le checkout est montré en deux images. La dernière capture montre une commande de test dans Mailpit, mais ce service n'est pas démarré par le Compose fourni.

## API WooCommerce

La collection est dans [`api/boutique.postman_collection.json`](api/boutique.postman_collection.json). Elle utilise `baseUrl`, par défaut `http://localhost:8080`. Nous l'avons exécutée avec Newman : 5 requêtes, 12 assertions réussies.

Pour la relancer :

```bash
npx --yes newman run api/boutique.postman_collection.json
```

Les requêtes vérifient :

1. `GET /wp-json/wc/store/v1/products` : envoie `Accept: application/json` et reçoit `Content-Type`, `X-WP-Total` et la liste des produits, dont les prix en centimes.
2. `GET /wp-json/wc/store/v1/cart` : envoie `Accept: application/json` sans jeton au premier appel; reçoit `Cart-Token`, que Postman garde pour la suite.
3. `POST /wp-json/wc/store/v1/cart/add-item` : envoie `Cart-Token`, `Content-Type: application/json` et l'identifiant du produit; reçoit le panier mis à jour et un `Cart-Token`.
4. `POST /wp-json/wc/store/v1/checkout` : envoie `Cart-Token`, `Accept` et `Content-Type: application/json` avec les coordonnées de test; reçoit l'identifiant de la commande, enregistrée dans WooCommerce.
5. `GET /wp-json/wc/v3/orders` sans clé : envoie `Accept: application/json` sans `Authorization`; reçoit `401 Unauthorized`, car les commandes ne doivent pas être accessibles sans authentification.

## Sécurité

Voici les mesures retenues ou prévues et le risque associé :

1. **Fait :** `.env` est ignoré par Git. Cela évite de publier les mots de passe de développement.
2. **À vérifier :** utiliser un compte administrateur dont le nom n'est pas `admin`, pour limiter les tentatives ciblées.
3. **À mettre en place :** limiter les tentatives de connexion, pour ralentir les attaques par force brute.
4. **À mettre en place :** masquer l'énumération des utilisateurs dans l'API REST, pour ne pas exposer les identifiants.
5. **À vérifier avant une mise en ligne :** limiter les rôles au nécessaire et activer HTTPS, pour réduire l'impact d'un compte compromis et protéger les échanges.

Ces mesures ne signifient pas que le site est prêt pour une mise en production.

## Sauvegarde et déploiement

Les scripts [`scripts/sauvegarde.sh`](scripts/sauvegarde.sh) et [`scripts/restauration.sh`](scripts/restauration.sh) servent à exporter puis restaurer la base et les médias. La restauration a été testée dans Docker sur cette machine. Elle doit aussi être vérifiée par un autre membre du groupe.

Sur un serveur Linux, on pourrait lancer la sauvegarde chaque nuit avec cron, par exemple :

```cron
0 3 * * * /bin/bash /chemin/du/projet/scripts/sauvegarde.sh
```

Les sauvegardes devraient ensuite être copiées vers un autre stockage, et non rester uniquement sur le disque du site.

Avec un hébergement cPanel, on enverrait les fichiers par SFTP ou le gestionnaire de fichiers, on créerait la base depuis cPanel, puis on importerait le SQL avec phpMyAdmin. Il faudrait aussi régler `wp-config.php` et activer HTTPS. cPanel est plus simple pour un petit site, tandis que Docker permet de rejouer les mêmes étapes plus facilement.

Une extension comme UpdraftPlus peut proposer une interface, une planification et une copie vers un stockage distant. Notre script est plus simple et fonctionne depuis l'extérieur de WordPress. L'extension de sauvegarde n'a pas encore été installée et testée dans ce projet.

## Sources des photos

Les liens et les noms des auteurs des photos produit ne sont pas encore listés. Il faut les ajouter ici depuis Unsplash ou Pexels, ou remplacer les images si leur provenance ne peut pas être vérifiée.
