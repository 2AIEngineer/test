Voici les étapes exactes à exécuter dans l'ordre sur le ZBook après avoir fait git pull et copié le dossier var/saham_rag_data/ :

1. Mettre à jour le .env du ZBook

Ajoute ta clé Serper (utilisée par défaut dans config/open-webui/platform/web.yaml) :
WEB_SEARCH_SERPER_KEY=<ta_cle_serper>
(Tu peux aussi supprimer les anciennes variables inutilisées BIFROST_API_KEY_GLM et BIFROST_API_KEY_OPENAI si elles y sont encore.)
────── 2. Mettre à jour l'infrastructure et reconstruire gaia-admin # Re-rend var/config.env, connecte redis au réseau db-internal, monte bifrost/config.json
make infra-up

    # Reconstruit et redémarre gaia-admin (crée/seed public.gaia_admin_pii_allowlist + sync Redis)
    make admin-restart

(Optionnel — si llm-deepseek, llm-glm ou openai existaient encore dans la base Postgres Bifrost du ZBook :)
docker exec -i gaia-postgres-1 sh -c 'psql -U "$POSTGRES_USER" -d bifrost -c "DELETE FROM public.config_providers WHERE name IN
('\''llm-deepseek'\'','\''llm-glm'\'','\''openai'\'');"'
docker restart gaia-bifrost-1
────── 3. Appliquer la config Open WebUI (Serper + filtre PII Redis + 4 bases RAG)
make webui-apply
────── 4. Supprimer les anciennes bases dev-rag-\* (si elles existent sur le ZBook)
Si dev-rag-interne / dev-rag-reglementaire étaient présentes sur le ZBook, supprime-les puis purge leurs vecteurs :
uv run python -c '
from owctl.client import OpenWebUI
from owctl.settings import load_settings
c = OpenWebUI.connect(load_settings())
for kb in c.list_knowledge():
if kb.get("name") in {"dev-rag-interne", "dev-rag-reglementaire"}:
kb_id = str(kb["id"])
files_resp = c.request("GET", f"/api/v1/knowledge/{kb_id}/files?page=1&limit=200")
items = files_resp.get("items", []) if isinstance(files_resp, dict) else (files_resp or [])
for f in items:
fid = str(f["id"])
c.request("POST", f"/api/v1/knowledge/{kb_id}/file/remove", {"file_id": fid})
c.request("DELETE", f"/api/v1/files/{fid}", allow_404=True)
c.request("DELETE", f"/api/v1/knowledge/{kb_id}/delete")
print("SUPPRIMÉE :", kb["name"])
'
make webui-vector-orphans APPLY=1
────── 5. Préparer les 4 corpus sans doublon et ingérer les 170 documents

    # Génère var/rag_corpus/{produits-services,procedures-internes,reglementation-bam,guides-it-gaia}
    uv run python scripts/python_s/prepare_rag_corpus.py

    # Ingestion en mode strict PII_MODE=block (la liste blanche PII est chargée automatiquement depuis Postgres)
    make webui-rag-ingest KB=produits-services SRC=var/rag_corpus/produits-services PII_MODE=block APPLY=1
    make webui-rag-ingest KB=procedures-internes SRC=var/rag_corpus/procedures-internes PII_MODE=block APPLY=1
    make webui-rag-ingest KB=reglementation-bam SRC=var/rag_corpus/reglementation-bam PII_MODE=block APPLY=1
    make webui-rag-ingest KB=guides-it-gaia SRC=var/rag_corpus/guides-it-gaia PII_MODE=block APPLY=1

(Compte ~10–12 min pour les 149 fichiers de produits-services, puis ~2 min au total pour les 3 autres bases.)
────── 6. Vérifications finales

    # 1. Santé complète (20/20 OK dont gaia-admin sans Internet)
    make status

    # 2. Vérifier que Redis contient bien le snapshot de la liste blanche PII
    docker exec gaia-redis-1 redis-cli GET gaia:pii_allowlist:v1

Puis ouvre dans le navigateur :

• http://localhost:3001/admin-gaia/rag → tu dois voir les 4 bases avec leurs vrais compteurs (149, 5, 6, 10).
• http://localhost:3001/admin-gaia/pii-allowlist → tu dois voir le badge Synchronisé et les 2 onglets (Déclarer une exception / Exceptions
enregistrées en grille 2 colonnes).
