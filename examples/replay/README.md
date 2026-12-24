# Rejouer AL001 hors ligne

[alerte.jsonl](alerte.jsonl) contient une exécution courte de la simulation, du déclenchement de l’alerte aux premières interventions. Le fichier est lu directement depuis Git. Il ne faut ni démarrer Docker ni télécharger de modèle pour le rejeu.

## Vérification avec Godot 4.7.2

Préparer une fois l’environnement Python local indiqué dans le [guide](../../README.md). Godot utilise Python pour recréer la population. Depuis la racine, adapter le chemin de la version console de Godot. La première commande prépare les ressources sur un clone neuf.

```powershell
$godot = "C:\Godot\Godot_v4.7.2-stable_win64_console.exe"
& $godot --headless --path . --import
& $godot --headless --path . --script res://examples/replay/rejouer.gd
$LASTEXITCODE
```

Le lecteur charge les données via le tableau de bord du jeu, parcourt les 12 états et imprime leurs compteurs. Résultat attendu à 11,8 secondes simulées : 100 agents, 79 livraisons d’alerte, 30 publications et un accident. Le code de sortie attendu est 0. Le contrôle vérifie aussi l’arrêt de l’horloge et les requêtes en attente.

Pour comparer le comportement des horloges, exécuter séparément ce test sans envoi réseau de la requête témoin.

```powershell
& $godot --headless --path . --script res://examples/replay/comparer.gd
```

Le même appel à `advance_clock(1.0)` produit 0 seconde de progression en mode synchrone et 1 seconde en mode asynchrone pendant la présence d’une requête fictive.

## Lecture et limites

Avec une carte compatible, le bouton **LOAD RECORDED RUN (no LLM calls)** de l’onglet **Director** permet aussi de choisir le fichier puis de déplacer le curseur. Cette capture utilise le générateur historique 15. Si le menu a préparé une autre version, utiliser la commande de vérification ci-dessus.

La capture provient de Godot 4.7.2, avec la graine 42, zéro agent LLM et les décisions OpenJev désactivées. Après initialisation, le scénario appelle `start()`, puis `launch_nuke()` et 48 avancées de 0,25 s. Le dernier état enregistré précède la fin de ces 12 secondes. Aucun bilan de survie après impact ne figure dans cet extrait.

Godot peut signaler « Exponent too high » en relisant les coordonnées sentinelles infinies des cibles de trajet, puis des ressources encore actives à la fermeture du test. Conserver la trace originale permet de préserver le format produit par le moteur.
