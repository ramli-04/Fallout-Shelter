# ESSAIM

## Ouvrir la carte

Ouvrir `project.godot` dans Godot 4.7 et appuyer sur **F5**. La scène
[temperate_floor.tscn](scenes/temperate_floor.tscn) affiche la carte 2D sans
démarrer le service d’inférence.

| Commande | Action |
| --- | --- |
| Molette | Zoomer autour du pointeur |
| Clic gauche ou central et glisser | Déplacer la caméra |
| Début (Home) | Afficher toute la carte |
| R | Renouveler les zones d’herbe |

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
