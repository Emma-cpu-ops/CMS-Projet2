# Note de cadrage : boutique Kabakourou

## 1. Ce que le CMS fait à notre place

WordPress fournit l'administration, les utilisateurs, les rôles, la médiathèque et l'éditeur de pages. WooCommerce ajoute les produits simples et variables, le panier, les commandes, les stocks, les taxes, la livraison et les e-mails de commande. Les extensions peuvent ajouter des moyens de paiement sans que nous ayons à programmer nous-mêmes tout le parcours d'achat.

Deux limites :

- Les produits, réglages et commandes sont principalement dans la base de données, pas dans Git. Pour déplacer la boutique, il faut exporter la base et les médias, puis les restaurer avec les bonnes adresses.
- Le résultat dépend des extensions et de leur configuration. Une mise à jour peut changer un comportement; les extensions doivent donc être installées, réglées et testées sur chaque environnement.

## 2. Modèle de données


Le schéma présente les objets d'une boutique, leurs relations et, dans chaque cadre, la table WordPress qui les stocke. Produits, variations et codes promo sont des contenus WordPress (`wp_posts`), les catégories des taxonomies et les commandes des tables dédiées de WooCommerce (stockage HPOS). Le panier n'est qu'une session temporaire : la commande conserve les prix et les taux appliqués au moment de l'achat.

```mermaid
%%{init: {"theme": "base", "themeVariables": {"fontFamily": "Arial", "fontSize": "15px", "primaryColor": "#E3EAD3", "primaryBorderColor": "#556B2F", "primaryTextColor": "#232B18", "lineColor": "#1F5B7A", "tertiaryColor": "#F4F6EF"}}}%%
erDiagram
    client["Client — wp_users"]
    panier["Panier — wp_woocommerce_sessions"]
    commande["Commande — wp_wc_orders"] {
        int id PK
        string statut
        decimal total_ttc
    }
    ligne["Ligne de commande — wp_woocommerce_order_items"] {
        int quantite
        decimal total_ttc
    }
    produit["Produit — wp_posts (product)"] {
        int id PK
        string ugs
        decimal prix_ttc
        int stock
    }
    variation["Variation — wp_posts (product_variation)"] {
        int id PK
        string ugs
        decimal prix_ttc
        int stock
    }
    categorie["Catégorie — wp_terms (product_cat)"]
    attribut["Attribut — wp_postmeta"]
    taxe["Taxe TVA — wp_woocommerce_tax_rates"]
    livraison["Mode de livraison — wp_woocommerce_shipping_zones"]
    paiement["Paiement — wp_options"]
    promo["Code promo — wp_posts (shop_coupon)"]

    client ||--o{ commande : "passe"
    client ||--o| panier : "possède"
    panier }o--o{ produit : "contient"
    commande ||--|{ ligne : "se compose de"
    ligne }o--|| produit : "porte sur"
    produit ||--o{ variation : "décline en"
    produit }o--o{ categorie : "classé dans"
    produit }o--o{ attribut : "décrit par"
    commande }o--o{ taxe : "applique"
    commande }o--|| livraison : "livrée par"
    commande }o--|| paiement : "réglée par"
    commande }o--o| promo : "utilise"
```

## 3. Cycle d'une commande et stock

Chaque commande traverse des statuts déclenchés par le client, le marchand ou le prestataire de paiement. Les effets sur le stock ont été relevés sur la boutique de test (virement et carte Stripe en mode test).

- Pending payment.Déclenché par le client, à la validation, tant que le paiement n'est pas finalisé. Le stock est réservé temporairement (réglage « Hold stock ») et libéré si la commande expire.
- On hold. Déclenché par le client, en choisissant le virement. Le stock est retiré dès la commande : le baume passe de 44 à 43 avant tout encaissement.
- Processing. Déclenché par Stripe dès la carte validée ; pour un virement, par le marchand à réception des fonds. Le stock est inchangé, car déjà retiré.
- Completed. Déclenché par le marchand, après expédition. Le stock est inchangé.
- Cancelled. Déclenché par le marchand (ou par WooCommerce si une commande impayée expire). Le stock est rétabli : 43 → 44 après l'annulation de la commande n°38.
- Refunded. Déclenché par le marchand (bouton Refund) ; Stripe rembourse la carte. Le stock est rétabli si la remise en stock est cochée : 49 → 50. Un remboursement partiel laisse la commande en Processing ; Refunded apparaît quand la totalité est remboursée.
- Failed. Déclenché par Stripe, si la carte est refusée. Aucun retrait définitif du stock ; le client peut relancer le paiement.

## 4. Notre choix : WooCommerce plutôt qu'un site sur mesure

- **Délai :** le catalogue comprend 12 produits principaux, 9 variations et 3 catégories. Le fichier CSV permet de préparer ces données ensemble, sans créer un formulaire d'administration sur mesure.
- **Coût :** WordPress, WooCommerce et le thème sont gratuits. Cela représente 0 € de licence pour ces composants; l'hébergement et les éventuels frais de paiement ne sont pas inclus.
- **Vérification :** la collection Postman couvre 5 requêtes de la Store API et de l'API de commandes, avec 12 assertions réussies lors du dernier test. Un développement sur mesure aurait aussi demandé de créer puis de tester ces routes.

Pour une petite boutique avec un catalogue, un panier et des commandes, WooCommerce répond aux besoins sans développer une application complète. Il faut cependant terminer la configuration des taxes et de Stripe, puis refaire les tests avant de considérer le parcours d'achat comme complet.
