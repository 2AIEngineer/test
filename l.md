4. Supprimer les anciennes bases dev-rag-\* (si elles existent sur le ZBook)
   Si dev-rag-interne / dev-rag-reglementaire étaient présentes sur le ZBook, supprime-les puis purge leurs vecteurs :

````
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
  ```
  make webui-vector-orphans APPLY=1
──────
````
