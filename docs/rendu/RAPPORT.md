# ESSAIM · La Dernière Chance

**Sujet**

Simulation de l’évacuation d’une ville après une alerte nucléaire

**Auteurs**

- Mohamed RAMLI
- Ismail MOUSSAOUI

**Encadré par**

- Sohaib Baroud
- Badr Benelmostapha

<div style="page-break-after: always;"></div>

## 01 / Que se passe-t-il juste après l’alerte ?

Dans une ville où l’information circule par plusieurs canaux, comment distinguer une alerte diffusée, une décision individuelle et une action effectivement réalisée ? ESSAIM étudie cette question en faisant évoluer une population synthétique dans une ville simulée. Le scénario AL001 suit les premières secondes d’une évacuation.

### Résultat principal

Le compteur de livraisons d’alerte atteint 79 dès 3,1 secondes simulées. Il reste à ce niveau jusqu’au dernier instantané, à 11,8 secondes. Dans le même intervalle, les publications passent de 10 à 30. Le réseau social reste donc actif après la stabilisation du compteur. Ces observations ne permettent pas de déduire que chaque publication a élargi la diffusion de l’alerte.

| Temps simulé | Livraisons | Publications | Partages |
|---|---|---|---|
| 0,0 s | 0 | 1 | 0 |
| 1,1 s | 33 | 3 | 0 |
| 2,1 s | 57 | 6 | 2 |
| 3,1 s | 79 | 10 | 4 |
| 6,3 s | 79 | 15 | 6 |
| 11,8 s | 79 | 30 | 12 |

### Périmètre de l’étude

Le scénario rassemble 100 agents. La capture contient 942 événements et 12 états du monde. Les décisions reposent sur les règles locales afin que l’étude soit accessible sur une machine dépourvue de modèles. Une expérience séparée étudie l’attente de l’inférence. Les mesures historiques complètent cette analyse pour les configurations avec modèles.

L’observation s’arrête avant l’impact. Une absence d’arrivée à un abri pendant cette fenêtre ne mesure donc pas l’efficacité finale de l’évacuation.

## 02 / Du monde simulé à la décision

### Entités et environnement

La graine 42 produit une ville de 148 bâtiments. Le contrôle géométrique du générateur signale une seule composante routière, aucun chevauchement et aucune entrée inaccessible. Ces contrôles concernent la carte étudiée. Ils ne démontrent pas que toutes les graines produisent une ville valide.

La population comprend 65 civils et 35 membres des autorités. Dix enfants scolarisés font partie des civils. Les cinq abris totalisent 677 places. L’accès aux ressources dépend aussi des connaissances individuelles, des liens familiaux et de la circulation.

### Répartition des responsabilités

| Composant | Responsabilité | Données |
|---|---|---|
| Godot | Horloge et validation | État du monde |
| Simulation sociale | Relations et mobilité | Croyances et trajets |
| Python local | Génération | Configuration et graine |
| FastAPI | Décisions distantes | Observations privées |
| SQLite | Déduplication | Identités et réponses |
| Kafka facultatif | Transport | Messages versionnés |
| Journal JSONL | Rejeu local | États et événements |

### De l’observation à l’action

L’agent reçoit une vue limitée du monde. Une décision distante peut arriver après un changement de situation. Le moteur conserve donc la responsabilité de vérifier l’identité de la requête et la validité de l’action avant de l’appliquer. Le directeur dispose d’une vue globale réservée à l’observation de l’expérience.

Le schéma dans ARCHITECTURE.md distingue le trajet des requêtes, l’enregistrement local et les chemins de retour. Le corpus associé décrit les personnages, les lieux et les sources d’information.

## 03 / Choix techniques et compromis

### Faut-il suspendre le temps simulé ?

Le mode synchrone facilite l’observation d’un état stable pendant une décision. Une réponse lente peut cependant retarder toute la ville. Le mode asynchrone, retenu par défaut, maintient la progression du monde et impose de vérifier les décisions devenues obsolètes.

Le test comparer.gd maintient une requête fictive dans le pont de décision, sans la transmettre. Il appelle successivement la même fonction d’avancement dans chaque mode et mesure la différence de temps simulé.

| Mode | Avance demandée | Avance observée |
|---|---|---|
| Synchrone | 1,00 s | 0,00 s |
| Asynchrone | 1,00 s | 1,00 s |

Ce test isole la barrière d’attente. Il ne mesure ni la latence d’un modèle ni le débit maximal du service. Les deux appels sont effectués dans le même processus et dans cet ordre.

### Pourquoi enregistrer les états ?

Une graine fixe permet de reconstruire une configuration. L’ordre des réponses distantes peut cependant varier. Un journal limité aux actions imposerait de recalculer le reste du monde. Les instantanés conservent les résultats observés et rendent possible le déplacement du curseur sans inférence.

Ce choix coûte de l’espace. La capture occupe environ 25,1 Mo pour 12 instantanés, les données initiales et les événements. Les intervalles entre états varient légèrement. Une transition physique rapide peut se produire entre deux images. Les événements horodatés permettent alors de préciser son ordre.

### Pourquoi garder deux chemins de transport ?

Le service peut solliciter les acteurs Python directement ou transmettre les demandes via Kafka. Le premier chemin limite les dépendances au démarrage. Le second permet des consommateurs distincts. Aucune mesure comparative du débit Kafka ne justifie ici une préférence de performance.

## 04 / Que changent les modèles ?

### Protocole historique

Les essais du 16 octobre 2026 conservés dans le dépôt utilisent Godot 4.7.2 sans rendu graphique, 30 agents, une graine de 42 et 60 secondes simulées à vitesse multipliée par cinq. Ils durent environ 12 secondes réelles chacun. Leur population diffère de celle de la capture AL001.

| Configuration | Durée réelle | Décisions appliquées | Survivants |
|---|---|---|---|
| A · Règles | 11,84 s | 0 | 7 |
| B · Llama partagé | 11,99 s | 0 | 7 |
| C · Trois modèles | 12,00 s | 20 | 7 |
| D · Groupes locaux | 12,00 s | 33 | 6 |

### Interprétation

La colonne des décisions compte uniquement les réponses LLM appliquées. Les agents du groupe A continuent à agir selon leurs règles. Dans le groupe B, aucune réponse ne franchit toutes les étapes jusqu’à l’application pendant la fenêtre étudiée.

Dans C, 15 agents sur 30 appliquent au moins une décision distante. Dans D, ils sont 17. Cette dernière configuration prévoyait des groupes locaux et distants, avec l’accès au cloud désactivé. Les compteurs de repli incluent des cas où aucune requête n’a été envoyée.

### Décision retenue

Les règles restent disponibles pour assurer la continuité du scénario. Plusieurs fournisseurs peuvent être configurés pour étudier des politiques différentes. La hausse des réponses appliquées ne s’accompagne pas ici d’une hausse du nombre de survivants. Un seul essai par configuration et une seule graine ne suffisent pas à établir une relation causale.

Source des données : docs/PHASE_4_MEASUREMENTS.md. Les mesures de boucle sans affichage ne représentent pas la fréquence d’images de l’interface.

## 05 / Traçabilité et limites

### Un incident dans le journal

À 5,3 secondes, le véhicule V016 est impliqué dans un accident. Trois événements indiquent la mobilisation de la police, des secours médicaux et des pompiers. L’instantané de 5,2 secondes précède l’incident. Celui de 6,3 secondes contient un accident. Cette séquence illustre pourquoi l’heure de l’événement et celle du premier état qui le reflète doivent rester distinctes.

### Contrôle du contrat

Le journal contient 942 identifiants distincts. Le format local ajoute trois métadonnées que le modèle HTTP strict refuse. Une projection expérimentale sur les huit champs attendus donne le résultat suivant.

| Vérification | Nombre | Interprétation |
|---|---|---|
| Journal brut | 942 | Événements conservés |
| Projection acceptée | 836 | Types connus et champs valides |
| Projection refusée | 106 | Huit types inconnus |

Cette projection est un contrôle local. Elle ne constitue pas une livraison. Une requête rejetée peut empêcher le retrait du premier lot de la file. Il faut faire évoluer le schéma de façon coordonnée avant de se fier aux métriques de livraison distante.

### Reproductibilité et conclusion

Le lecteur Godot a parcouru les 12 instantanés par le mécanisme du tableau de bord. À chaque étape, le monde était suspendu et aucune requête de décision ne restait en attente. Le contrôle final retrouve 100 agents, 79 livraisons et un accident. Les commandes et avertissements de lecture figurent dans examples/replay/README.md.

L’expérience établit que les premiers échanges et interventions peuvent être analysés hors ligne. Pour évaluer l’effet des modèles sur la survie, il faudrait répéter les configurations sur plusieurs graines communes, poursuivre les simulations jusqu’au même horizon et séparer les décisions proposées, reçues et appliquées.
