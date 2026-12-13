# ESSAIM — La Dernière Chance

ESSAIM simule l’évacuation d’une ville après une alerte nucléaire. Les habitants cherchent à rejoindre leurs proches et à gagner un abri pendant que les secours interviennent. Le tableau de bord permet de suivre les déplacements, la diffusion de l’alerte et les résultats de survie.

## Livrables du rendu

| Document | Contenu |
| --- | --- |
| [Rapport technique PDF](docs/rendu/RAPPORT.pdf) · [Version texte](docs/rendu/RAPPORT.md) | Analyse du scénario, choix techniques et comparaisons expérimentales (sections 3 et 4) |
| [Schéma d’architecture](docs/rendu/ARCHITECTURE.md) | Composants, flux et stockage |
| [Contrat d’événements](docs/rendu/EVENEMENTS.md) | Topics et schémas JSON pour [Kafka](docs/rendu/kafka.schema.json) et [l’API sociale](docs/rendu/social.schema.json) |
| [Corpus fictif](docs/rendu/CORPUS.md) | Personnages, lieux et [extraits du journal](docs/rendu/corpus.json) |
| [Rejeu AL001](examples/replay/README.md) | Scénario de 100 agents, lecteur hors ligne et test des deux modes |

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
