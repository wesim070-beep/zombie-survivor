# Mettre le jeu en ligne (et le mettre à jour)

Le jeu est exporté en **version web** : n'importe qui ouvre le lien et joue
dans son navigateur (PC, Mac, iPhone, Android), sans rien installer.

Trois façons de faire, de la plus simple à la plus « pro » :

| | itch.io | GitHub Pages | Serveur dédié |
|---|---|---|---|
| Prix | gratuit | gratuit | prix du serveur (~4-6 €/mois) |
| Mise à jour | ré-uploader un zip | **automatique** | une commande |
| Adresse | `pseudo.itch.io/jeu` | `pseudo.github.io/jeu` | ton propre nom de domaine |

---

## 1. GitHub Pages (recommandé : mise à jour automatique)

### Une seule fois
1. Crée un compte sur **github.com** (gratuit).
2. Crée un nouveau dépôt (bouton **New**) nommé par ex. `zombie-survivor`,
   en **Public** (GitHub Pages gratuit demande un dépôt public).
3. Envoie tout le contenu du dossier `ZombieSurvivor` dans ce dépôt
   (avec **GitHub Desktop** : *Add existing repository* → *Publish*),
   ou demande à Claude de le faire pour toi.
4. Dans le dépôt : **Settings → Pages → Source : GitHub Actions**.
5. Va dans l'onglet **Actions** : la mise en ligne démarre (≈ 3 min la première fois).
6. Ton lien : `https://<ton-pseudo>.github.io/zombie-survivor/`

### À chaque mise à jour
Il suffit d'envoyer les fichiers modifiés sur GitHub (GitHub Desktop → *Commit* → *Push*).
GitHub refabrique et republie le jeu tout seul. Le lien ne change jamais.

> Si l'onglet Actions affiche une croix rouge, clique dessus et copie le message à Claude.

---

## 2. itch.io (le plus rapide, sans GitHub)

1. Dans Godot : **Projet → Exporter… → Web → Exporter le projet**
   (la 1re fois, Godot propose de télécharger les *modèles d'export* : accepte).
   Le jeu est créé dans `build/web/`.
2. Fais un **zip** du contenu de `build/web/` (le fichier `index.html` doit être à la racine du zip).
3. Sur **itch.io** → *Upload new project* → *Kind of project* : **HTML** →
   envoie le zip → coche **This file will be played in the browser** →
   *Embed options* : **Click to launch in fullscreen** → *Save*.
4. Mise à jour : *Edit game* → remplace le zip → *Save*.

---

## 3. Ton propre serveur (VPS / serveur dédié)

Le jeu est un simple site statique : n'importe quel serveur web suffit.
Les fichiers prêts à l'emploi sont dans le dossier `server/`.

### Avec Docker (le plus simple)
Sur le serveur (Linux avec Docker et Godot installés) :
```sh
git clone https://github.com/<ton-pseudo>/zombie-survivor.git
cd zombie-survivor
sh server/mettre-a-jour.sh
```
Le jeu est alors accessible à l'adresse IP du serveur (port 80).
**Pour mettre à jour** : relance `sh server/mettre-a-jour.sh` (il récupère la dernière version).

### Sans Docker (nginx déjà installé)
Copie le contenu de `build/web/` dans le dossier du site (ex : `/var/www/zombie`)
et utilise les réglages de `server/nginx.conf` (type `.wasm`, compression, pas de cache bloquant).

### HTTPS / nom de domaine
Pour avoir `https://monjeu.fr`, pointe ton domaine vers le serveur et ajoute un certificat
gratuit avec **Certbot** (Let's Encrypt), ou passe par **Cloudflare**.

---

## Bon à savoir
- **Sauvegardes** : chaque joueur garde sa progression (pièces, coffres, objets) dans **son navigateur**.
- **Classement** : pour l'instant il est personnel (chacun voit ses scores).
  Un classement mondial demande une petite base de données en ligne (ex. Supabase) — à ajouter plus tard.
- **Mode admin** : il n'apparaît que quand le jeu est lancé depuis Godot. Les joueurs du lien ne le voient pas.
- **iPhone** : le jeu marche à la verticale et à l'horizontale ; les joysticks se règlent dans *Menu → Paramètres*.
