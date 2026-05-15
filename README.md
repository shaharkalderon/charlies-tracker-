# Charlie's Tracker

A personal pet health & finance tracker for Charlie 🐾. Single-page vanilla-JS web app backed by Supabase (data + file storage). Accessed via a secret URL token — no login.

## Architecture

- **Frontend:** `charlies_tracker.html` — one file, no build step, hosted on Vercel.
- **Backend:** Supabase
  - Table `trackers (id text PK, state jsonb, …)` — the entire app state lives in one JSONB blob per tracker.
  - Storage bucket `tracker-files` — PDFs, photos, organized as `<tracker-id>/<filename>`.
  - Access control: RLS policies match the `x-tracker-id` request header against the row `id` / storage path prefix.
- **Auth:** None. Access via `?id=<long-random-token>` in the URL. The token is the secret.

## Local development

```bash
# Serve the file locally
python3 -m http.server 3000

# Open with your tracker id:
open "http://localhost:3000/charlies_tracker.html?id=YOUR_TOKEN"
```

## Deploying to Vercel

1. Push this folder to a GitHub repo:
   ```bash
   git init
   git add .
   git commit -m "Initial tracker"
   git branch -M main
   git remote add origin git@github.com:YOUR_USER/charlies-tracker.git
   git push -u origin main
   ```

2. Go to https://vercel.com → **Add New… → Project** → import the repo.
3. Framework preset: **Other**. Build command: leave blank. Output dir: leave blank.
4. Deploy. You'll get a URL like `https://charlies-tracker-xyz.vercel.app/`.
5. Bookmark with your token: `https://your-url.vercel.app/?id=YOUR_TOKEN`.

## Supabase schema

See `supabase/schema.sql`. Idempotent — safe to re-run.

## Resetting / migrating

The whole state is one JSONB column. To inspect or edit, go to the Supabase Table Editor → `trackers`.
