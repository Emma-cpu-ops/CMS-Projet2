# Note de cadrage : boutique en ligne d'une savonnerie marseillaise (KABAKOUROU)

## 1. Ce qu'un CMS fait à notre place

WordPress fournit le socle d'administration et WooCommerce y ajoute le métier du commerce. Cette liste compare ce qui est fourni et configuré à ce qu'une architecture sur mesure (back-end Strapi et application Flutter) obligerait à concevoir.

- Administration, médias. WordPress et WooCommerce fournissent les comptes, les rôles, le back-office, la médiathèque et l'éditeur de blocs, prêts à l'emploi. Avec Strapi et Flutter, il faut coder l'authentification, les droits d'accès, l'interface d'administration et la gestion des médias.
- Catalogue. WooCommerce gère les produits simples et variables, les catégories, les attributs et le stock automatique. Avec Strapi et Flutter, il faut concevoir le modèle de données, les formulaires et les règles de stock.
- TVA et livraison. Les taux, les zones, les modes de livraison et le seuil de gratuité se règlent dans des écrans. Avec Strapi et Flutter, les calculs et les règles sont à coder, puis à tester.
- Paiement. Le virement et Stripe (mode test) s'ajoutent par extension. Avec Strapi et Flutter, il faut intégrer l'API du prestataire et la sécuriser.
- Commandes, e-mails. WooCommerce fournit les statuts, les remboursements et les e-mails de confirmation. Avec Strapi et Flutter, il faut écrire la machine d'états, les modèles d'e-mails et leur envoi.
- API et front. WooCommerce propose une Store API REST et les pages Panier et Paiement. Avec Strapi et Flutter, les routes sont à écrire et les écrans mobiles à développer.

Deux limites.

- Un état stocké en base, difficile à versionner. Produits, réglages, pages et commandes sont dans la base de données, pas dans des fichiers : Git ne les suit pas. Partager la boutique impose un export (`wp db export`), l'archivage des médias et une restauration avec remplacement d'adresse (`wp search-replace`).
- Des choix imposés et des dépendances externes. La page de paiement par blocs n'affiche par défaut qu'une phrase d'acceptation des conditions ; la case à cocher exige une option dédiée. WooCommerce et Stripe, hors dépôt, sont à réinstaller et reconnecter sur chaque machine, et une mise à jour peut modifier un comportement.

2. Le modèle de données d'un commerce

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



# 3. Le cycle de vie d'une commande

Chaque commande traverse des statuts déclenchés par le client, le marchand ou le prestataire de paiement. Les effets sur le stock ont été relevés sur la boutique de test (virement et carte Stripe en mode test).

- Pending payment.Déclenché par le client, à la validation, tant que le paiement n'est pas finalisé. Le stock est réservé temporairement (réglage « Hold stock ») et libéré si la commande expire.
- On hold. Déclenché par le client, en choisissant le virement. Le stock est retiré dès la commande : le baume passe de 44 à 43 avant tout encaissement.
- Processing. Déclenché par Stripe dès la carte validée ; pour un virement, par le marchand à réception des fonds. Le stock est inchangé, car déjà retiré.
- Completed. Déclenché par le marchand, après expédition. Le stock est inchangé.
- Cancelled. Déclenché par le marchand (ou par WooCommerce si une commande impayée expire). Le stock est rétabli : 43 → 44 après l'annulation de la commande n°38.
- Refunded. Déclenché par le marchand (bouton Refund) ; Stripe rembourse la carte. Le stock est rétabli si la remise en stock est cochée : 49 → 50. Un remboursement partiel laisse la commande en Processing ; Refunded apparaît quand la totalité est remboursée.
- Failed. Déclenché par Stripe, si la carte est refusée. Aucun retrait définitif du stock ; le client peut relancer le paiement.

## 4. Notre arbitrage : WooCommerce ou sur-mesure

Décision : WooCommerce. Trois arguments vérifiables :

- Délai. Sept parties sont à livrer en quatre semaines. Le catalogue (12 produits, 3 catégories, un produit variable de 9 variations) s'importe en une opération depuis un fichier CSV de 21 lignes, et une commande complète (carte, code promo, livraison, e-mail) fonctionne sans développement.
- Coût. 0 € de licence : WordPress, WooCommerce, le thème Twenty Twenty-Five et Mailpit sont gratuits ; Stripe n'a pas d'abonnement et ne facture que les transactions réelles. Le vrai coût est le temps de configuration.
- Maintenance et dépendances. Trois composants à tenir à jour (WordPress, WooCommerce, Stripe) ; une base non versionnable, compensée par des scripts de sauvegarde et de restauration testés dans Docker ; une sécurité qui repose sur la configuration (comptes, double authentification, HTTPS). Un sur-mesure serait versionnable, mais ferait porter à l'équipe seule la TVA, le RGPD et la sécurité du paiement.

Pour une petite savonnerie aux besoins standards (catalogue, panier, livraison en France, carte et virement), WooCommerce est le choix le plus rapide, le moins coûteux et le plus sûr. Un développement sur mesure ne se justifierait que pour un besoin atypique, comme la personnalisation de produits ou l'intégration à un logiciel de gestion existant.