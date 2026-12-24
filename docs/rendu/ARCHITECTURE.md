# Architecture et circulation des données

Le moteur Godot détient l’état du monde. Une décision distante reste une proposition jusqu’à sa validation dans le monde courant. Le rejeu emprunte un chemin direct depuis le journal.

```mermaid
flowchart TD
  UI["Menu et Director"] -->|population, graine, mode| M["SimulationManager · horloge et état"]
  R[("resources/ et config/")] --> M
  M -->|configuration| P["Python local · NumPy et Shapely"]
  P -->|population et géométrie| M
  M --> S["SocialSimulation · familles, circulation, secours"]
  S -->|modifications physiques et croyances| M
  M -->|vue privée| B["LLMBridge · contrôle des réponses"]
  B -->|POST /decide| A["FastAPI · AsyncRuntime"]
  A -->|résultat ou repli| B
  B -->|action encore valide| M
  A <-->|inférence| L["Fournisseurs · Ollama par défaut"]
  S -->|POST /social/events| A
  A <-->|identités et événements| D[("SQLite · decisions et social_events")]
  A <-->|requêtes et décisions facultatives| K[("Kafka · essaim.*")]
  A -->|observations, événements et métriques| K
  S -->|état initial, événements, instantanés| J[("outputs/phase5/*.jsonl")]
  J -->|lecture locale| T["Director · curseur temporel"]
  T -->|restauration à horloge arrêtée| M
  M -->|état visible| V["Vue Godot et indicateurs"]
```

## Parcours d’une alerte

1. Le directeur déclenche l’alerte. [SimulationManager](../../scripts/simulation_manager.gd) fait avancer l’horloge. [SocialSimulation](../../scripts/social_simulation.gd) met à jour les destinataires, les familles et les déplacements.
2. [AgentObservation](../../scripts/agent_observation.gd) sélectionne les informations personnelles. Le pont peut demander une décision à [FastAPI](../../ai_service/main.py). Le [service asynchrone](../../ai_service/runtime.py) associe la requête à un agent et à un fournisseur.
3. La réponse peut arriver après une modification du monde. Le pont vérifie son identité et sa pertinence. Les règles locales permettent à la simulation de continuer en cas d’indisponibilité du modèle.
4. Le journal local est écrit indépendamment de la réussite du transport HTTP. Les événements sociaux passent par une file en mémoire, par lots de 32 au maximum. Un échec HTTP laisse le lot en tête. Voir le [contrat et ses limites](EVENEMENTS.md).
5. Au rejeu, [le tableau de bord](../../scripts/social_dashboard.gd) relit la configuration et vérifie la version du générateur ou restaure le monde enregistré. Il applique ensuite les instantanés aux entités existantes.

## Stockage et durée de vie

| Emplacement | Contenu et usage |
|---|---|
| `resources/`, `config/` | Paramètres versionnés et population de référence |
| Mémoire Godot | Positions, décisions en cours, croyances, file de publication |
| `user://` | Préréglages et échanges de fichiers avec Python sur le poste |
| `outputs/phase5/` | Enregistrements locaux et bilans éventuels, exclus de Git |
| [examples/replay](../../examples/replay/) | Copie versionnée du scénario étudié |
| `outputs/phase4/decisions.sqlite` | Chemin par défaut du registre Python, redéfinissable par `DECISION_LEDGER_PATH`. La table des événements partage cette connexion. |
| `outputs/ai_backend_runs/` | Traces du service montées sur l’hôte par Compose |
| Kafka facultatif | Transport découplé. La durée de conservation dépend du courtier. |

Le montage des traces dans [Compose](../../compose.yaml) ne couvre pas le chemin SQLite par défaut. La recréation du conteneur peut donc effacer ce registre. Les journaux de simulation restent sur le poste Godot.
