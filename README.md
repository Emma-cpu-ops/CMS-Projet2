# Kabakourou

Nous avons créé une boutique de savons et de soins solides pour notre projet CMS et e-commerce. Le client est fictif : une savonnerie artisanale à Marseille.

## L'équipe

- Allan a travaillé sur l'identité visuelle et le thème.
- Dibé a travaillé sur le catalogue et la note de cadrage.
- Emmanuelle a travaillé sur Docker, les sauvegardes et les tests de l'API.

La charte et les logos sont dans [`charte/`](charte/), la note dans [`NOTE.md`](NOTE.md) et le thème exporté dans [`theme/`](theme/). La boutique utilise WordPress, WooCommerce et MariaDB. Mailpit reçoit les e-mails de test.

## Lancer le projet après un clone

Il faut Git, Docker avec Docker Compose, et les ports 8080 et 8025 disponibles. Depuis un terminal :

```bash
git clone https://github.com/Emma-cpu-ops/CMS-Projet2.git
cd CMS-Projet2
cp .env.example .env
```

Ouvrir `.env` et remplacer les mots de passe d'exemple par des mots de passe locaux. Ce fichier ne doit pas être envoyé sur GitHub. Pour démarrer les services, utiliser l'une des deux formes selon la version installée :

```bash
docker compose -p cms-projet2 up -d
# ou, avec l'ancienne commande :
docker-compose -p cms-projet2 up -d
```

Puis restaurer le site :

```bash
bash scripts/restauration.sh
```

Le script importe la dernière base et les médias de [`sauvegardes/`](sauvegardes/), active le thème, installe les extensions nécessaires et remplace les anciennes adresses du site. La restauration remplace les données déjà présentes dans la base locale.

- Boutique : <http://localhost:8080>
- Administration WordPress : <http://localhost:8080/wp-admin>
- E-mails de test dans Mailpit : <http://localhost:8025>

Pour arrêter les conteneurs sans supprimer les données :

```bash
docker compose -p cms-projet2 down
```

## Vérifier le site et lancer les tests

La page d'accueil, la boutique, une fiche produit, le panier et le tunnel de commande sont accessibles depuis le site. Pour vérifier l'API, il faut Node.js et npm, puis lancer depuis la racine :

```bash
npx --yes newman run api/boutique.postman_collection.json
```

Le dernier passage après restauration a réussi : 5 requêtes et 12 assertions, sans échec. La requête de checkout crée une commande de test et peut produire un e-mail visible dans Mailpit.

La collection Postman utilise `baseUrl` (par défaut `http://localhost:8080`) et teste cinq cas :

1. `GET /wp-json/wc/store/v1/products` envoie `Accept: application/json`. La réponse doit être en JSON et contenir `X-WP-Total`; les prix sont en centimes (`currency_minor_unit`).
2. `GET /wp-json/wc/store/v1/cart` envoie `Accept: application/json`. La réponse renvoie `Cart-Token`, sauvegardé par Postman pour les requêtes suivantes.
3. `POST /wp-json/wc/store/v1/cart/add-item` envoie `Cart-Token`, `Content-Type: application/json` et l'identifiant du produit. La réponse confirme l'ajout et renvoie le jeton du panier.
4. `POST /wp-json/wc/store/v1/checkout` envoie le jeton et les coordonnées de test en JSON. La réponse fournit l'identifiant de la commande créée dans WooCommerce.
5. `GET /wp-json/wc/v3/orders` est envoyé sans clé dans `Authorization`. La réponse `401 Unauthorized` est attendue : les commandes ne sont pas publiques.

## Captures

| Vue | Capture |
|---|---|
| Accueil | ![Accueil](charte/captures/01-accueil.png) |
| Fiche produit | ![Fiche produit](charte/captures/02-produit.png) |
| Panier | ![Panier](charte/captures/03-panier.png) |
| Coordonnées et livraison | ![Commande](charte/captures/04-commande-coordonnees-livraison.png) |
| Paiement et consentement | ![Paiement](charte/captures/04-commande-paiement-consentement.png) |
| Téléphone à 390 px | ![Vue téléphone](charte/captures/05-mobile-390px.png) |
| Restauration Docker | ![Boutique restaurée](charte/captures/06-docker-restauration.png) |
| E-mail de commande dans Mailpit | ![E-mail de test](charte/captures/07-mailpit-confirmation.png) |

## Sécurité

Voici les mesures que nous avons prises ou que nous prévoyons pour une mise en production :

| Mesure | État | Risque réduit |
|---|---|---|
| Garder `.env` et les clés Stripe hors de Git | `.env` et le fichier local Stripe sont ignorés | Publication de mots de passe ou de clés |
| Choisir un compte administrateur qui ne s'appelle pas `admin` et un mot de passe unique | À vérifier avant la remise | Tentatives de connexion ciblées |
| Limiter les tentatives de connexion et activer la double authentification | À mettre en place | Attaque par essais de mots de passe ou vol de compte |
| Limiter l'énumération des utilisateurs dans l'API REST | À mettre en place | Découverte des comptes et de leurs identifiants |
| Utiliser des rôles au minimum nécessaire et HTTPS en production | À faire avant une mise en ligne | Abus de privilèges et interception des échanges |

Les clés Stripe ne sont pas dans le dépôt. Après une restauration, il faut configurer ses propres clés de test dans WooCommerce. Ne jamais utiliser une vraie carte pour les essais.

## Sauvegarder et restaurer

Le script [`scripts/sauvegarde.sh`](scripts/sauvegarde.sh) exporte la base et archive les médias. Pour lancer une sauvegarde :

```bash
bash scripts/sauvegarde.sh
```

Sur un serveur Linux, on pourrait automatiser cette commande chaque nuit avec cron :

```cron
0 3 * * * cd /chemin/vers/CMS-Projet2 && /bin/bash scripts/sauvegarde.sh
```

Les fichiers produits ne devraient pas rester sur le même disque que le site : il faudrait les copier vers un stockage séparé. Avant de partager une sauvegarde SQL, vérifier qu'elle ne contient aucun secret ni donnée réelle.

Nous avons aussi installé UpdraftPlus et lancé une sauvegarde locale. Elle crée des archives séparées pour la base, les extensions, les thèmes et les médias. Une extension comme UpdraftPlus peut planifier les sauvegardes et les envoyer vers un stockage distant quand celui-ci est configuré. Elle dépend cependant d'un WordPress et de l'extension qui démarrent encore. Notre script fonctionne depuis la ligne de commande et la restauration a été testée avec Docker. Aucun stockage distant n'est configuré dans ce projet.

Sur un hébergement mutualisé avec cPanel, on enverrait les fichiers par SFTP ou le gestionnaire de fichiers, on créerait la base avec cPanel et on importerait le SQL avec phpMyAdmin. Il faudrait mettre les identifiants dans `wp-config.php`, vérifier les adresses du site avec un outil WordPress qui respecte les données sérialisées, puis activer HTTPS. cPanel est pratique pour héberger rapidement un petit site; Docker est plus utile pour refaire le même environnement et tester une restauration sur une autre machine.

## Sources des photos

| Produit | Auteur ou compte de l'épingle | Source |
|---|---|---|
| Baume pour les mains 50 ml | Kaboompics (Karola G.) | [Pexels, photo 5240725](https://www.pexels.com/photo/beauty-products-next-to-a-sink-in-a-bathroom-5240725/) ([fichier image](https://images.pexels.com/photos/5240725/pexels-photo-5240725.jpeg)) |
| Coffret découverte (4 savons) | T (@tanyabarrow) | [Unsplash, photo ts3gC_gv47A](https://unsplash.com/photos/ts3gC_gv47A) |
| Cube de Marseille à l'huile d'olive | Twnskn M (Pinterest) | [Épingle « Pretty Soap Aesthetic »](https://pin.it/wBrNwlKXX) |
| Lessive en paillettes 750 g | edencrafted | [Unsplash, photo UmDfdonflT0](https://unsplash.com/photos/UmDfdonflT0) |
| Savon édition limitée à la figue | freestocks | [Unsplash, photo DlZD4V2j9oM](https://unsplash.com/photos/DlZD4V2j9oM) |
| Savon exfoliant au marc d'olive | Brittany Hall (Pinterest) | [Épingle « Soap Photography »](https://pin.it/5HPwKg0Uz) |
| Savon liquide de Marseille 500 ml | Monstera Production (Gabby K.) | [Pexels, photo 6781116](https://www.pexels.com/photo/sink-with-mirror-bottles-of-soap-and-cosmetic-oil-in-bathroom-6781116/) ([fichier image](https://images.pexels.com/photos/6781116/pexels-photo-6781116.jpeg)) |
| Savon à raser | UNIK ONYIA (Pinterest) | [Épingle « Soap Photography Products »](https://pin.it/6EwFdOk9A) |
| Shampoing solide | Mayuresh Vichare | [Unsplash, photo PYW-p9sp2lY](https://unsplash.com/photos/PYW-p9sp2lY) |

Les liens Pinterest sont ceux des épingles fournies par l'équipe; ils ne permettent pas à eux seuls de vérifier l'auteur original ou la licence de la photo. Il reste à retrouver ou confirmer la provenance du savon à la fleur d'oranger, du filet à savon en lin, du porte-savon et du produit KKA.

## Points restant à vérifier avant la remise

- Le barème demande une galerie (plusieurs images sur une même fiche produit) pour au moins trois produits. La base restaurée en compte actuellement zéro.
- Les clés Stripe ne sont pas dans la sauvegarde du dépôt. Le mode test est configuré seulement dans l'instance locale; un paiement carte de bout en bout n'a pas été effectué.
- Les liens Pinterest indiquent des épingles, pas nécessairement les photographes ni les licences d'origine.
