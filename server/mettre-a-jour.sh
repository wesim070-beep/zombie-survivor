#!/bin/sh
# Mise à jour sur ton serveur dédié, en une commande (à lancer SUR le serveur,
# dans le dossier du projet) :  sh server/mettre-a-jour.sh
# Il récupère la dernière version depuis GitHub, refabrique et relance le jeu.
set -e
git pull
GODOT=${GODOT:-godot}
mkdir -p build/web && touch build/.gdignore
$GODOT --headless --import || true
$GODOT --headless --export-release "Web" build/web/index.html
docker build -f server/Dockerfile -t zombie-survivor .
docker rm -f zombie 2>/dev/null || true
docker run -d -p 80:80 --restart always --name zombie zombie-survivor
echo "Jeu mis à jour !"
