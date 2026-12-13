# Corpus fictif · Alerte AL001

Le corpus décrit une ville simulée, ses acteurs et les messages qu’ils échangent. Les personnes et les événements sont synthétiques. Les chiffres caractérisent ce scénario et ne constituent pas des prévisions.

## Cadre

Le générateur historique de version 15 construit, avec la graine 42, une ville de 148 bâtiments reliés par un réseau routier connexe. Le scénario met en présence 65 civils, dont 10 enfants scolarisés, et 35 membres des autorités. Les déplacements familiaux et les interventions partagent la voirie. La configuration exacte et les 100 fiches individuelles se trouvent dans le bloc `initial` du [journal](../../examples/replay/alerte.jsonl).

| Identifiant | Personnage | Élément vérifiable |
|---|---|---|
| SPECIAL_ZACK_KAMILI | Zack Kamili, 32 ans | Résident du foyer F022 |
| A003 | Salma Mansouri, 27 ans | Technicienne civile |
| A004 | Idris Mansouri, 58 ans | Responsable de crise, émetteur de l’alerte AL001 |
| A039 | Agent des services publics | Source de la mobilisation de la police pour V016 |

## Lieux et contraintes

Les cinq abris du scénario offrent respectivement 125 places (S1), 37 (S2), 90 (S3), 175 (S4) et 250 (S5). Les 677 places cumulées dépassent la population. La capacité globale ne permet donc pas, à elle seule, d’expliquer une absence d’arrivée. Il faut aussi considérer l’information, les trajets et la durée observée.

L’école relie la vie quotidienne à l’évacuation des enfants. Les voies de circulation accueillent les départs, les incidents et les véhicules des services publics. Un obstacle peut modifier les trajets même si l’abri reste disponible.

## Documents du monde

Extraits du journal, traduits ou résumés en français. Les temps sont ceux de la simulation.

| Référence | Source et contenu | Statut |
|---|---|---|
| AL001, t = 0 | A004 annonce une menace nucléaire et demande de chercher un abri proche connu et de vérifier les consignes familiales. | Alerte officielle du scénario |
| V016, vers 5,3 s | Un accident affecte la circulation. Le journal associe le blocage B000 à cet incident. | Événement physique |
| Événement 642, vers 5,3 s | A039 mobilise la police pour V016. Deux autres événements mobilisent les secours médicaux et les pompiers. | Décisions de mobilisation, sans preuve d’arrivée sur place |

Le directeur voit l’état global. Un agent dispose de ses observations, de souvenirs et des messages reçus. Une publication peut être relayée sans être confirmée. Les 12 partages comptés ici ne représentent donc ni 12 faits distincts ni 12 personnes convaincues.

## Données exploitables

- [Population de référence](../../resources/social_population.json) et [paramètres sociaux](../../resources/social_config.json). Le scénario livré fixe le nombre d’agents LLM à zéro.
- [Routines](../../resources/daily_life.json), [cognition](../../resources/agent_cognition.json) et [organisation des secours](../../resources/emergency_management.json).
- [Abris](../../config/shelters.json), [vie collective](../../resources/shelter_life.json) et [paramètres du scénario](../../resources/nuclear.json).
- [Extraits structurés](corpus.json) issus du journal. Chaque événement conserve son identifiant pour retrouver sa source.
