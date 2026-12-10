1. Vider les bases RAG + anciens fichiers bge-m3 sur le ZBook (PowerShell)

```
   uv run python -c "
   from owctl.client import OpenWebUI
   from owctl.settings import load_settings

   s = load_settings(require_connection=True)
   c = OpenWebUI.connect(s)

   # 1. Vide chaque base de connaissances (garde la KB déclarée dans Git, supprime ses vecteurs bge-m3)

   for kb in c.list_knowledge():
   c.request('POST', f'/api/v1/knowledge/{kb[\"id\"]}/reset')
   print('KB vidée :', kb['name'])

   # 2. Supprime les anciens fichiers (disque + table file + collections file-<id> dans pgvector)

   files = c.request('GET', '/api/v1/files/')
   for f in files:
   c.request('DELETE', f'/api/v1/files/{f[\"id\"]}', allow_404=True)
   print(f'Fichiers supprimés : {len(files)}')
   "
```

2. Purger tout résidu éventuel dans pgvector et vérifier

```
    make webui-vector-orphans APPLY=1 WEB=1
    make infra-pgvector-status
```

(Tu devrais voir 0 chunks restants — base vectorielle 100 % propre.)

3. Ré-ingérer ensuite à ton rythme (en text-embedding-3-small)

Quand tu veux, base par base via /admin-gaia/rag ou en CLI :

```
    make webui-rag-ingest KB=reglementation-bam SRC=<chemin_corpus> APPLY=1
    make webui-rag-ingest KB=procedures-internes SRC=<chemin_corpus> APPLY=1
    make webui-rag-ingest KB=produits-services SRC=<chemin_corpus> APPLY=1
    make webui-rag-ingest KB=guides-it-gaia SRC=<chemin_corpus> APPLY=1
```
