# Image Docker du jeu (pour un serveur dédié / VPS).
# À lancer depuis le dossier du projet, après avoir exporté la version web dans build/web :
#   docker build -f server/Dockerfile -t zombie-survivor .
#   docker run -d -p 80:80 --restart always --name zombie zombie-survivor
FROM nginx:alpine
COPY server/nginx.conf /etc/nginx/conf.d/default.conf
COPY build/web /usr/share/nginx/html
