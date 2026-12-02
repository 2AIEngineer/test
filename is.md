La migration des données vers gaia et le nettoyage des anciens volumes saham\_\* sont terminés.

Résumé des opérations

1. Sauvegarde de sécurité conservée dans var/backups/ :
   • var/backups/postgres-2026-12-02-1112.sql.gz (14.00 MiB)
   • var/backups/open-webui-data-2026-12-02-1112.tgz (1004.99 MiB)
2. Arrêt propre de saham et migration des 6 volumes (postgres-data, open-webui-data, bifrost-data, redis-data, open-terminal-home, searxng-
   cache) vers gaia\_\*.
3. Démarrage et vérifications sous gaia :
   • docker compose ls : gaia running(11) (compose.yaml, compose.gpu.yaml).
   • make status : 18/18 contrôles OK.
   • make terminal-check : OK (paquets Python conservés).
   • make webui-ping : OK (Open WebUI 0.13.4, clé API owctl valide).
   • Parité PostgreSQL vérifiée avant/après : user (4), chat (55), model (8), group (3), file (186), knowledge (6), document_chunk (1112).
4. Suppression des 7 anciens volumes (saham*postgres-data, saham_open-webui-data, saham_bifrost-data, saham_redis-data, saham_open-terminal-
   home, saham_searxng-cache, et l'ancien volume orphelin saham_tei-models-cache). Seuls les 6 volumes gaia*\* restent présents.

────────────────────────────────────────────────────────────

> donne moi les etapes necessaire à reproduire dans le zbook
> ○ Thought for 5.0s (Query requests replication steps tailored specifically to the corporate laptop environment. Initial assumption points to...)
> ● Explored 1 file (saham-laptop-setup.md) (ctrl+o to expand)
> ▸ Thought for 15s
> Voici la procédure adaptée à PowerShell sur le ZBook (en conservant toutes tes données locales : bases Postgres/pgvector, uploads, Bifrost,
> Phoenix, Redis et paquets Open Terminal).

1. Sauvegarder et arrêter saham (AVANT git pull)
   Tant que ton compose.yaml local porte encore name: saham :


    make infra-backup
    make infra-down

│ Si tu as déjà fait git pull avant d'arrêter saham, arrête l'ancienne stack avec :
│
│ $env:COMPOSE_ENV_FILES = "var/config.env,.env"
│ docker compose -p saham --profile '\*' down
────── 2. Récupérer les changements et valider la config

    git pull
    make infra-config

────── 3. Créer les volumes gaia\_\* et migrer les données
$env:COMPOSE_ENV_FILES = "var/config.env,.env"
docker compose up --no-start

    $volumes = @(
      "postgres-data",
      "open-webui-data",
      "bifrost-data",
      "redis-data",
      "open-terminal-home",
      "searxng-cache"
    )

    foreach ($v in $volumes) {
      Write-Host ">>> Migration saham_$v -> gaia_$v"
      docker run --rm -v "saham_${v}:/src:ro" -v "gaia_${v}:/dst" alpine:3.22 `
        sh -c 'rm -rf /dst/* /dst/.[!.]* /dst/..?* 2>/dev/null || true; cp -a /src/. /dst/'
    }

    Remove-Item Env:COMPOSE_ENV_FILES

│ Si alpine:3.22 n'est pas en cache et bloque derrière le proxy, remplace alpine:3.22 par "$env:BASE_REGISTRY/alpine:3.22".
────── 4. Démarrer la stack gaia et vérifier

    make infra-up
    make status
    make terminal-check
    make webui-ping
    docker compose ls

Vérifie que :

• docker compose ls affiche gaia (running(11)),
• make status passe 18/18 OK,
• tes comptes, conversations et bases de connaissances apparaissent bien sur http://localhost:3001.
────── 5. Supprimer les anciens volumes saham\_\* (une fois vérifié)

    docker volume rm `
      saham_postgres-data `
      saham_open-webui-data `
      saham_bifrost-data `
      saham_redis-data `
      saham_open-terminal-home `
      saham_searxng-cache

    # Vérifier qu'il ne reste aucun ancien volume saham_* (ex. un éventuel volume orphelin)
    docker volume ls --filter "name=saham_"

(S'il reste un ancien volume orphelin comme saham_tei-models-cache, supprime-le aussi via docker volume rm <nom>.)
