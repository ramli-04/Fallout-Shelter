# ESSAIM — La Dernière Chance

ESSAIM simule l’évacuation d’une ville après une alerte nucléaire. Les habitants cherchent à rejoindre leurs proches et à gagner un abri pendant que les secours interviennent. Le tableau de bord permet de suivre les déplacements, la diffusion de l’alerte et les résultats de survie.

**Auteurs** — RAMLI mohamed et MOUSSAOUI ismail

## Livrables du rendu

**Dépôt Git** — [github.com/ramli-04/Fallout-Shelter](https://github.com/ramli-04/Fallout-Shelter) · **Version évaluée** — [`rendu-final`](https://github.com/ramli-04/Fallout-Shelter/tree/rendu-final)

Les chemins ci-dessous sont relatifs à la racine du dépôt. Cliquer sur un chemin pour ouvrir le fichier.

| Livrable demandé | Chemin dans le dépôt | Contenu |
| --- | --- | --- |
| Guide de lancement | [`README.md`](README.md) | Étapes 1 à 4, prérequis, démarrage, nombre d’agents, modes synchrone et asynchrone, rejeu |
| Schéma d’architecture | [`docs/rendu/ARCHITECTURE.md`](docs/rendu/ARCHITECTURE.md) | Composants, flux d’événements et stockage |
| Justification des choix techniques | [`docs/rendu/RAPPORT.md`](docs/rendu/RAPPORT.md) · [`docs/PHASE_4_MEASUREMENTS.md`](docs/PHASE_4_MEASUREMENTS.md) | Sections 3 et 4 du rapport et mesures comparatives |
| Contrat d’événements | [`docs/rendu/EVENEMENTS.md`](docs/rendu/EVENEMENTS.md) | Topics, producteurs, consommateurs et exemples de messages |
| Schémas des messages | [`docs/rendu/kafka.schema.json`](docs/rendu/kafka.schema.json) · [`docs/rendu/social.schema.json`](docs/rendu/social.schema.json) | Enveloppe Kafka et événements de l’API sociale |
| Corpus fictif | [`docs/rendu/CORPUS.md`](docs/rendu/CORPUS.md) · [`docs/rendu/corpus.json`](docs/rendu/corpus.json) | Personnages, lieux et extraits structurés du journal |
| Simulation enregistrée | [`examples/replay/alerte.jsonl`](examples/replay/alerte.jsonl) | Scénario AL001, 100 agents et 12 instantanés |
| Rejeu sans appel à un LLM | [`examples/replay/README.md`](examples/replay/README.md) · [`examples/replay/rejouer.gd`](examples/replay/rejouer.gd) | Commandes et lecteur Godot hors ligne |
| Comparaison des modes d’exécution | [`examples/replay/comparer.gd`](examples/replay/comparer.gd) | Test de l’horloge avec une requête en attente |
| Rapport technique | [`docs/rendu/RAPPORT.pdf`](docs/rendu/RAPPORT.pdf) · [`docs/rendu/RAPPORT.md`](docs/rendu/RAPPORT.md) | PDF de cinq pages et version texte |

**Vidéo de démonstration** — La vidéo du scénario est à déposer séparément sur la plateforme du devoir. Elle n’est pas incluse dans le dépôt.

Pour vérifier le scénario sans modèles, préparer Python et Godot à l’étape 1 puis passer directement à l’étape 4. Docker concerne le lancement avec les services d’inférence.

## 1. Préparer la machine

Le parcours ci-dessous utilise **Windows et PowerShell**. Les commandes s’exécutent à la racine du dépôt, dans le dossier qui contient `project.godot`.

| Prérequis | Utilisation |
| --- | --- |
| Git | Clonage du dépôt et installation d’OpenJev |
| Python 3.11 ou ultérieur avec le lanceur `py` | Génération locale de la ville et de la population |
| Godot 4.7 standard (version testée 4.7.2) | Interface et simulation |
| Docker Desktop avec conteneurs Linux et Docker Compose | Service Python et modèles Ollama |
| Accès Internet au premier lancement | Téléchargement des dépendances, images et modèles |

### Installation initiale

```powershell
git clone https://github.com/ramli-04/Fallout-Shelter.git ESSAIM
Set-Location ESSAIM
py -3 --version
py -3 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

Conserver le nom `.venv` à la racine. Le jeu utilise cet environnement pour ses calculs locaux, même lorsque le service d’inférence tourne dans Docker.

## 2. Lancer la simulation

Démarrer Docker Desktop, puis exécuter cette commande à chaque lancement.

```powershell
.\tools\launch_essaim.ps1
```

Le [lanceur](tools/launch_essaim.ps1) démarre Ollama, récupère les modèles manquants, construit le service d’inférence, prépare OpenJev pour la circulation, importe les ressources et ouvre Godot. Le premier démarrage peut prendre plusieurs minutes.

Si Godot est introuvable, remplacer le chemin suivant par celui de l’exécutable décompressé.

```powershell
.\tools\launch_essaim.ps1 -GodotExe "C:\Godot\Godot_v4.7.2-stable_win64.exe"
```

Les options `-Kafka` et `-Gpu` activent respectivement le bus Kafka et l’accélération NVIDIA sur une installation compatible. Pour vérifier le service dans un autre terminal, exécuter la commande suivante. Le champ `status` doit indiquer `CONNECTED`.

```powershell
Invoke-RestMethod http://127.0.0.1:8765/health
```

## 3. Choisir les agents et le mode d’exécution

Avant de démarrer, ouvrir **CONFIGURE SIMULATION → Configuration**. Les valeurs initiales sont définies dans [social_config.json](resources/social_config.json).

| Champ | Valeur initiale | Effet |
| --- | --- | --- |
| Total | 100 | Population totale, de 1 à 800 sous réserve des contraintes de composition |
| Authorities | 35 | Agents des services publics. Le jeu calcule le nombre de civils par différence, soit 65 ici. |
| Children | 10 | Enfants compris dans la population civile |
| Llm Agents | 30 | Adultes dont les décisions utilisent un modèle de langage. Les autres suivent des règles. |
| Seed | 42 | Graine de génération de la population |
| Execution Mode | `async` | Mode de progression de la simulation |

- **Asynchrone (`async`)** — Le temps simulé continue pendant que les modèles préparent leurs réponses.
- **Synchrone (`sync`)** — L’horloge attend la fin des requêtes de décision en cours avant de progresser.

Pour un premier essai, conserver les valeurs initiales et cliquer sur **START SIMULATION**. Dans **Director · omniscient**, suivre la réception de l’alerte, les accidents et les arrivées aux abris. Pour comparer les deux modes, enregistrer la configuration avec **SAVE PRESET**, réinitialiser la simulation, recharger avec **LOAD PRESET** et changer uniquement **Execution Mode**.

En réduisant la population, vérifier que les élèves ne dépassent pas le nombre d’enfants, que les véhicules de secours disposent d’assez de conducteurs et que le nombre d’agents LLM ne dépasse pas celui des adultes.

## 4. Rejouer une simulation sans appel à un LLM

Le dépôt inclut [alerte.jsonl](examples/replay/alerte.jsonl). Suivre la [procédure de lecture](examples/replay/README.md) pour importer les ressources et lancer le contrôle hors ligne. Le lecteur restaure 12 instantanés avec le générateur historique de version 15. Les autres exécutions locales restent dans `outputs/phase5/`, dossier exclu de Git.

Pour lire un fichier depuis une ville compatible dans l’interface graphique, procéder comme suit.

1. Disposer d’un fichier `.jsonl` contenant l’état initial et plusieurs instantanés. Le fichier `-metrics.json` contient uniquement le bilan.
2. Ouvrir `project.godot` dans Godot et appuyer sur **F5**.
3. Ouvrir **CONFIGURE SIMULATION → Director · omniscient → LOAD RECORDED RUN (no LLM calls)**.
4. Sélectionner le fichier `.jsonl` et déplacer le curseur pour parcourir les états enregistrés.

Le rejeu restaure les états enregistrés. Relancer une simulation avec la même graine peut donner des décisions différentes.

## 5. Arrêter les services

Fermer le jeu puis arrêter les services du lancement standard depuis la racine du projet.

```powershell
.\tools\openjev.ps1 stop
docker compose down
```

Si Kafka a été activé, utiliser `docker compose -f compose.yaml -f compose.kafka.yaml down` à la place de la dernière commande.

## Documentation et données

| Sujet | Ressources |
| --- | --- |
| Architecture et flux | [Schémas du système](docs/PROJECT_AUDIT.md) · [Décisions des agents](docs/AGENT_INTELLIGENCE.md) |
| Choix techniques et mesures | [Performances des modèles](docs/MULTI_LLM_PERFORMANCE.md) · [Mesures de concurrence](docs/PHASE_4_MEASUREMENTS.md) |
| Événements | [Topics Kafka et transport](ai_service/events.py) · [Événements sociaux](ai_service/social_events.py) |
| Monde fictif | [Population](resources/social_population.json) · [Abris](config/shelters.json) · [Vie quotidienne](resources/daily_life.json) |
| Exploitation | [Docker](docs/DOCKER.md) · [Inspection des décisions](docs/LLM_INSPECTOR.md) · [Index documentaire](docs/README.md) |
