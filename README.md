# ESSAIM

## Ouvrir la carte

Ouvrir `project.godot` dans Godot 4.7 et appuyer sur **F5**. La scène
[council.tscn](scenes/council.tscn) ouvre la salle du conseil. Cocher un projet
ajoute sa durée au total. Cette liste est une prévisualisation locale et
ne modifie pas le village. Pour ouvrir le village directement, utiliser
`godot --path . -- --village` ou lancer la scène de la carte avec **F6**.

La scène [temperate_floor.tscn](scenes/temperate_floor.tscn) affiche la carte 2D sans
démarrer le service d’inférence.

| Commande | Action |
| --- | --- |
| Molette | Zoomer autour du pointeur |
| Clic gauche ou central et glisser | Déplacer la caméra |
| Début (Home) | Afficher toute la carte |
| Tab ou clic sur une voiture bleue | Prendre le volant |
| W / S | Accélérer ou reculer |
| A / D | Tourner |
| Espace | Freiner |
| F ou Échap | Stationner et reprendre la caméra libre |
| H | D?clencher la horde depuis l?est |
| P | Suspendre ou reprendre la simulation des habitants et des zombies |
| R | Générer une nouvelle carte aléatoire |

La carte contient 300 × 300 cases. La ville est centrée sur (150, 150).
La barre de titre affiche la graine. Pour reproduire une carte, lancer
`godot --path . -- --seed=42` en remplaçant 42 par la graine affichée.
Dans l’inspecteur, `Map Seed` à zéro active le tirage aléatoire.

Pour commencer directement avec la horde, utiliser `godot --path . -- --seed=42 --horde`.
Les habitants utilisent les familles de `resources/social_population.json`.
Les enfants cherchent leur p?re, puis leur m?re, un fr?re ou une autorit?.
Sans accompagnateur, ils cherchent un abri. Les adultes peuvent se cacher
ou rejoindre la voiture disponible. Les zombies poursuivent les habitants
expos?s. Le contact transforme un habitant en zombie.

## Droits d’utilisation des ressources

En tant qu’auteur d’ESSAIM, je confirme disposer des autorisations nécessaires
pour utiliser les ressources du jeu dans ce projet.

Les textures de la carte se trouvent dans `assets/terrain/`.
L’[inventaire des ressources](docs/rendu/ASSET_FOLDERS.html) permet de
rechercher les fichiers sources.

## Service IA

Conserver les paramètres locaux et les clés dans le fichier `.env` à la
racine du projet. Git ignore ce fichier. Voir le [guide du service](ai_service/README.md)
pour le démarrage avec Docker ou Python et la configuration des modèles.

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
