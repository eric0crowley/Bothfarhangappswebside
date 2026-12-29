# Bothfarhangappswebside

Static **web version** of both Farhang apps — FarhangLex (فرهنگ‌لکس) and
FarhangGram (فرهنگ‌گرام) — deployed to **Cloudflare Pages** from this repository.

```
/        ← launcher page with the two app icons (web-src/index.html)
/lex/    ← FarhangLex web app
/gram/   ← FarhangGram web app
```

## Where the app sources come from

Both Android apps are WebView shells over their `app/src/main/assets/www/`
folders, so the web version is those same folders served behind a launcher page.
Nothing in the Android sources is modified.

`scripts/build-web.sh` resolves the sources in this order:

1. **Local** — if `lex/app/src/main/assets/www` and
   `gram/app/src/main/assets/www` exist in this repository, they are used as-is.
2. **Fetched** — otherwise the exact snapshot is fetched from the public source
   repository into a gitignored temporary folder (`.cache/farhang-src/`):
   - repo: `https://github.com/eric0crowley/FarhangLex-and-FarhangGram-.git`
   - branch: `arena/f576edfe-farhanglex-and-farhanggram`
   - pinned commit: `ea1af766dfb88b5ea8006ceff8330cb2ed5022ae`
   - shallow clone + sparse-checkout, limited to
     `lex/app/src/main/assets/www`, `gram/app/src/main/assets/www`, and the
     `mipmap-xxxhdpi` folders of both apps (launcher icons)

   The fetched `HEAD` is verified against the pinned SHA. If the fetch fails or
   the SHA does not match, the build stops with a clear error — it never emits
   an empty or partial `dist/`.

## Build locally

```bash
bash scripts/build-web.sh          # writes dist/ (gitignored)
python3 -m http.server 8000 --directory dist
# browser: http://localhost:8000
```

Expected output for the pinned snapshot:

```
Built dist/ : 15820 files, largest file: 3321424 bytes
```

## Deployment

Cloudflare Pages → **Connect to Git** → this repository.

- **Build command:** `bash scripts/build-web.sh`
- **Build output directory:** `dist`
- **Root directory:** empty (repository root)
- **Framework preset:** None

No Cloudflare API token is needed for the dashboard flow, and no secret is
stored in this repository. Step-by-step Persian guide:
[`README-CLOUDFLARE-FA.md`](README-CLOUDFLARE-FA.md).

## Repository rules

- `dist/` and the temporary source checkout are gitignored — never committed.
- No APK/OBB, keystores, signing material, or tokens in this repository.
- The Android sources in `FarhangLex-and-FarhangGram-` are read-only inputs;
  this repository never writes to them.
