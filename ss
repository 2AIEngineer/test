```
 uv run python -c "
    from owctl.client import OpenWebUI
    from owctl.settings import load_settings

    s = load_settings(require_connection=True)
    c = OpenWebUI.connect(s)

    deleted = 0
    while True:
        res = c.request('GET', '/api/v1/files/')
        items = res.get('items', []) if isinstance(res, dict) else res
        if not items:
            break
        for f in items:
            c.request('DELETE', f'/api/v1/files/{f[\"id\"]}', allow_404=True)
            deleted += 1
    print(f'Fichiers supprimés : {deleted}')
    "

```
