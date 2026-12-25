# Docker shortcuts. Nothing here deletes images, containers or volumes.
status is-interactive; or return

abbr -a dk    docker
abbr -a dps   'docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"'
abbr -a dpsa  'docker ps -a'
abbr -a dimg  'docker images'
abbr -a dlogs 'docker logs -f'
abbr -a dexec 'docker exec -it'
abbr -a dfree 'docker system df'
abbr -a dcu   'docker compose up -d'
abbr -a dcd   'docker compose down'
abbr -a dcl   'docker compose logs -f'
abbr -a dcp   'docker compose ps'
