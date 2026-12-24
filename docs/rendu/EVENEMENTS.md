# Contrat des événements · version 1

Trois représentations coexistent. Le journal Godot conserve les informations de génération. L’API sociale valide un objet plus restreint. Le producteur Kafka construit une enveloppe autour de la charge utile.

## Transport Kafka

[Schéma JSON de l’enveloppe](kafka.schema.json) · [Producteur et consommateurs](../../ai_service/events.py) · [Service](../../ai_service/runtime.py)

Valeur JSON UTF-8, clé égale à l’identifiant de l’agent ou, à défaut, à celui du run. Le champ `event_id` est le SHA-256 de la sérialisation Python à clés triées de la liste [topic sans préfixe, run, agent, corrélation, payload]. Les dates `timestamp` et `wall_timestamp` sont en UTC. Le temps simulé provient de `simulation_timestamp`, puis de `simulation_time`, sinon vaut zéro. Les identifiants de contexte peuvent être vides pour les métriques.

### Schémas des charges utiles

Dans le tableau, `?` désigne un champ facultatif. Les objets libres dépendent de la source. Les consommateurs indiqués comme externes sont des usages possibles, sans abonnement interne obligatoire.

| Topic | Producteur → destination | Structure du payload |
|---|---|---|
| essaim.agent.observations | Runtime ou API sociale → analyse externe | Observation privée avec `profile.id: string`, `simulation_time?: number`, ou événement social `agent.observation` |
| essaim.agent.decision_requests | Dispatch → consommateur de décisions | `schema_version: 1, run_id: string, request_id: string, observation: object, group?: string, model?: string` |
| essaim.agent.decisions | Runtime → attente de résultat, ou API sociale → analyse | Réponse décrite ci-dessous ou événement social `agent.decision` |
| essaim.agent.communications | API sociale ou pont HTTP → analyse | Événement `phone.*` ou `social.*`, ou objet libre du pont |
| essaim.world.events | API sociale ou pont → analyse | Autre événement social accepté ou objet libre du pont |
| essaim.shelter.events | Pont HTTP → analyse | Objet fourni par le pont. Le routage social prévoit aussi `shelter.*`, absent de la liste v1 validée. |
| essaim.simulation.metrics | Moniteur → supervision externe | `status: string, groups: object, metrics: object, active: integer, kafka: string` et autres champs de santé |

Une demande de décision arrive par `POST /decide`. Les deux identifiants ont entre 1 et 128 caractères. Si Kafka est connecté, le consommateur traite la demande et la réponse est corrélée par le triplet `run_id, agent_id, request_id`. Sinon le service appelle directement l’acteur local.

La réponse nominale contient ces trois chaînes, la version 1, le groupe, le modèle, le fournisseur, un objet `decision`, les compteurs entiers `input_tokens` et `output_tokens` et le nombre `latency_seconds`. Le chemin de repli peut fournir `fallback: true` et une erreur à la place de la décision. Une entrée de cache peut omettre le temps simulé. Les événements sociaux sans triplet ne débloquent pas une requête.

## Entrées HTTP

- `POST /events` reçoit `topic` sans préfixe, `payload` et les identifiants optionnels `run_id`, `agent_id`, `correlation_id`. Seuls les trois topics de communications, monde et abris sont admis par ce pont.
- `POST /social/events` reçoit un objet `events` contenant de 1 à 32 éléments conformes au [schéma social](social.schema.json). L’heure murale exige un fuseau. Le validateur Python limite la sérialisation de chaque charge à 65 536 caractères et vérifie les types autorisés.
- [Le registre SQLite](../../ai_service/social_events.py) ignore un doublon identique et rejette la réutilisation d’un identifiant pour un contenu différent. Un événement accepté peut rester en attente de publication. Une réponse HTTP ne prouve pas que tous les consommateurs ont reçu le message.

Exemple issu de l’enregistrement, après projection sur les champs de l’API et arrondi de l’heure simulée.

```json
{"events":[{"schema_version":1,"event_id":"1023757-3081421406:642","run_id":"1023757-3081421406","event_type":"emergency.dispatched","simulation_timestamp":5.3,"wall_timestamp":"2026-12-13T21:44:50Z","source_entity":"A039","payload":{"accident":"V016","service":"Police"}}]}
```

## Journal et écart de compatibilité

Dans le [JSONL](../../examples/replay/alerte.jsonl), chaque ligne est un objet. `initial` contient notamment config, population, agents, abris, version de carte et graines. `event` contient un événement sous la clé du même nom. `frame` porte le temps, la phase, les agents, les véhicules, les abris et les compteurs. Un bilan `metrics` peut terminer un scénario complet. Les vecteurs sont encodés sous la forme `{"__v2":[x,y]}`.

Les 942 événements de cette capture possèdent 942 identifiants distincts. Ils ajoutent `world_seed`, `generator_version` et `experiment_seeds`. Le modèle social interdit les champs supplémentaires. Les 942 objets bruts sont donc incompatibles avec cette entrée stricte. Après projection sur les huit champs du modèle, 836 passent la validation. Les 106 autres relèvent de huit types absents de la liste, dont 59 rapports reçus et 25 décisions de barrage.

Le client transmet le lot brut et le retire uniquement après HTTP 200. Un rejet 422 peut bloquer la file. Le rejeu local demeure indépendant de ce chemin. Une évolution du contrat devra versionner les métadonnées et déclarer les nouveaux types avant de compter sur la livraison de tous les événements. Aucun test Kafka de bout en bout n’est revendiqué ici.
