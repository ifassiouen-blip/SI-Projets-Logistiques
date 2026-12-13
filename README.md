# Concevoir le SI et piloter les projets d'un site industriel ou logistique : fichiers du livre

Ce dépôt accompagne le livre. Il contient les scripts SQL des cas SI et les plannings des cas projet.

Pour chaque chapitre ou cas qui utilise SQL, le dossier `sql` contient un script complet : création des tables, données d'essai et requêtes du corrigé. Chaque requête est précédée du résultat attendu, tel que le livre l'annonce. Vous pouvez ainsi rejouer un corrigé, modifier une requête et voir tout de suite ce qui change.

Les entreprises, les personnes et les chiffres sont fictifs. Les montants sont en unités monétaires (UM).

## Contenu

| Script | Chapitre ou cas | Ce qu'il contient |
|---|---|---|
| `sql/06_chapitre6_reception.sql` | Chapitre 6, SQL et Access | Base de la réception (8 tables), requêtes de 6.3 et 6.4, exercices 6.1 et 6.2 |
| `sql/06_exercice_6_3_valeur_stock.sql` | Chapitre 6, exercice 6.3 | Valeur du stock : la requête fausse et la bonne |
| `sql/cas1_gmao.sql` | Cas 1, GMAO | Coût des pièces, heures par technicien, correctives par machine, contrôle |
| `sql/cas2_gammes_of.sql` | Cas 2, gammes et OF | Temps prévus et réels, écarts par OF et par poste, contrôle de RG8 |
| `sql/cas3_tournees.sql` | Cas 3, tournées | Arrêts, colis par client, retards, contrôle des permis |
| `sql/cas4_achats.sql` | Cas 4, achats | Montant des commandes, meilleur prix, surcoûts, contrôle des catalogues |
| `sql/cas5_qualite.sql` | Cas 5, qualité | Pareto des défauts, lots bloqués, lots non contrôlés, contrôle |
| `sql/cas6_conteneurs.sql` | Cas 6, conteneurs | Emplacement actuel, séjours de plus de 7 jours, contrôle des chevauchements |
| `sql/cas7_mrp.sql` | Cas 7, MRP | Nomenclature, éclatement récursif, besoin net, contrôle des boucles |
| `sql/cas8_planning.sql` | Cas 8, planning | Planning, effectifs, heures, contrôle des habilitations |
| `sql/synthese_logistock.sql` | Projet intégré LogiStock | 13 tables, requêtes de pilotage R1 à R7 |
| `sql/synthese_maisondirect.sql` | Projet de synthèse MaisonDirect | 17 tables, requêtes R1 à R10, faille du taux de TVA |

Les données du livre sont reprises telles quelles. Quand une requête a besoin d'un cas que le livre ne montre pas (une machine sans panne, un CACES périmé, une boucle dans une nomenclature), quelques lignes sont ajoutées ; un commentaire le signale chaque fois. Les requêtes de contrôle sont d'abord jouées sur une base saine, qui ne doit rien renvoyer, puis sur une base où l'on a glissé des erreurs.

## Plannings des cas projet

Le dossier `ms-project` contient le planning de départ des six cas projet et du projet de synthèse Atlas Hub, au format XML de MS Project. Ce format s'ouvre dans MS Project comme dans [ProjectLibre](https://www.projectlibre.com), gratuit, sous Windows, macOS et Linux.

| Fichier | Cas | Ce qu'il contient |
|---|---|---|
| `ms-project/cas_projet1_zone_picking.xml` | Cas projet 1, zone de picking | 7 tâches, calendrier avec la fermeture du 11 janvier 2027 |
| `ms-project/cas_projet2_demenagement_magasin.xml` | Cas projet 2, déménagement d'un magasin | 11 tâches en trois phases, codes WBS |
| `ms-project/cas_projet3_convoyeur.xml` | Cas projet 3, convoyeur | Liaisons avec décalage (FD+3j, DD+3j, FF+1j, FD-2j), échéance au jour 30 |
| `ms-project/cas_projet4_cellule_usinage.xml` | Cas projet 4, cellule d'usinage | 6 ressources, affectations, coûts fixes ; budget de 900 630 UM |
| `ms-project/cas_projet5_chantier_5s.xml` | Cas projet 5, chantier 5S | 2 ressources surutilisées, planning non nivelé |
| `ms-project/cas_projet6_code_barres.xml` | Cas projet 6, code-barres en réception | Budget de 190 000 UM, planification de référence enregistrée |
| `ms-project/synthese_atlas_hub.xml` | Projet de synthèse Atlas Hub | 15 tâches en six phases, 7 ressources, deux jours chômés, échéance au 30 avril 2027 ; budget de 1 025 500 UM |

Chaque fichier est l'état de départ de l'énoncé : à vous de faire les étapes du corrigé (planification à rebours, nivellement, avancement au jour 20…). Les cas raisonnés en numéros de jour démarrent le lundi 4 janvier 2027, qui est le jour 1.

Pour l'ouvrir dans MS Project : Fichier > Ouvrir, choisir le type « Format XML (*.xml) », puis « Ouvrir en tant que nouveau projet ». Enregistrez-le ensuite au format `.mpp` pour travailler.

Les fichiers sont produits par `outils/generer_plannings.py` (Python 3, sans module à installer), qui contrôle aussi les dates et les coûts contre les résultats du corrigé :

```bash
python outils/generer_plannings.py
```

Les bases Access des cas SI viendront compléter ce dépôt.

## Rejouer les scripts sans rien installer d'autre que Node.js

Le dossier `outils` exécute les scripts dans une vraie base PostgreSQL, en mémoire, grâce à [PGlite](https://pglite.dev). Il faut seulement [Node.js](https://nodejs.org) (version 18 ou plus).

```bash
cd outils
npm install
cd ..
node outils/executer.mjs sql/cas1_gmao.sql     # un script, avec ses résultats
node outils/tout_tester.mjs                    # tous les scripts
```

Chaque script repart d'une base vide : on peut le relancer autant de fois qu'on veut.

## Avec PostgreSQL, MySQL ou MariaDB

Les scripts sont écrits en SQL standard et testés sous PostgreSQL. Pour les jouer dans votre propre serveur, créez une base vide par script :

```bash
createdb cas1
psql -d cas1 -f sql/cas1_gmao.sql
```

Sous MySQL ou MariaDB, trois écritures changent : `INTERVAL '30' MINUTE` s'écrit `INTERVAL 30 MINUTE`, `EXTRACT(EPOCH FROM …)` se remplace par `TIMESTAMPDIFF`, et `WITH RECURSIVE` demande MySQL 8 ou MariaDB 10.2 au minimum. Ces variantes n'ont pas été testées.

## Avec Access

Access n'accepte ni `CHECK` ni `DECIMAL` dans `CREATE TABLE`, et son SQL a ses propres écritures (`Nz` au lieu de `COALESCE`, dates entre `#`, parenthèses obligatoires dans les jointures enchaînées). Le chapitre 6 et le projet MaisonDirect donnent le tableau des différences. Le plus simple est de créer les tables dans l'interface, puis de copier les requêtes en mode SQL en appliquant ce tableau. Les requêtes récursives du cas 7 n'existent pas dans Access : on y chaîne une requête par niveau.

## Ce qui a été vérifié

Les douze scripts s'exécutent sans erreur sous PostgreSQL 19 (PGlite 0.6), et chaque résultat a été comparé à celui qu'annonce le livre. Une requête du cas 6 (« présents depuis plus de 7 jours ») et deux de MaisonDirect (R2, R6) dépendent de la date du jour : leurs résultats attendus valent pour toute date postérieure à novembre 2026.

Les variantes Access, MySQL et MariaDB n'ont pas été testées.

Les sept plannings donnent, une fois calculés, les dates, les durées et les coûts du corrigé (64 contrôles). Leur ouverture dans MS Project et ProjectLibre reste à vérifier.

## Licence

Code sous licence MIT (voir `LICENSE`). Le texte du livre n'est pas couvert par cette licence.
