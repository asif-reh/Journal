# AI Journal

A modern Rails 8 app for tracking learning notes, goals, and progress streaks, with AI-powered insights and PDF export.

## Features
- User authentication (Devise)
- Notes and Goals CRUD, scoped to user
- Learning streak tracking (Groupdate)
- AI insights for notes (Gemini API)
- PDF export for notes
- Responsive UI (Tailwind CSS)
- Turbo/Stimulus for SPA features

## Setup
1. **Clone the repo**
   ```sh
   git clone <your-repo-url>
   cd AI-Journal
   ```
2. **Install dependencies**
   ```sh
   bundle install
   yarn install # if using JS assets
   ```
3. **Configure environment**
   - Copy `.env.example` to `.env` and fill in:
     ```
   # For Postgres
   DATABASE_URL=your_postgres_url
   # Or to use SQLite in production instead of Postgres:
   # USE_SQLITE=true
   # SQLITE_PATH=db/production.sqlite3
     GEMINI_API_KEY=your_gemini_api_key
     ```
4. **Set up the database**
   ```sh
   rails db:create db:migrate
   rails db:seed # if seeds exist
   ```
5. **Run the app**
   ```sh
   bin/dev
   # or
   foreman start
   ```

## Database options: Postgres vs SQLite

- Development/test default is SQLite for simplicity.
- Production default is DATABASE_URL (Postgres). To use SQLite in production, set `USE_SQLITE=true` and optionally `SQLITE_PATH`.

Trade-offs
- SQLite pros: zero-cost, self-contained file DB, simple backup (copy file).
- SQLite cons: not ideal for high concurrency; ephemeral storage on many hosts unless you mount a persistent volume; fewer ops tools compared to Postgres.

If you choose SQLite in production
- Ensure a persistent volume is attached (e.g., Railway volumes) and point `SQLITE_PATH` to that mount, like `/data/ai_journal.sqlite3`.
- Set `RAILS_MAX_THREADS` modestly (e.g., 3) and avoid multiple web workers.
- Back up the DB file periodically.

## Deployment

### Option A: One-click deploy to Railway (recommended)
Railway runs the full Rails app (Puma) with PostgreSQL and HTTPS.

1) Create a new Railway project
   - Import this repo
   - Add a PostgreSQL plugin or set an external NeonDB `DATABASE_URL`

2) Set environment variables
   - `RAILS_ENV=production`
   - `RAILS_MASTER_KEY=...` (from `config/master.key` on your dev machine)
   - `RAILS_LOG_LEVEL=info` (optional)
   - `DATABASE_URL=postgres://...` (from Railway Postgres or Neon)
   - `GEMINI_API_KEY=...`
   - `APP_HOST=your-domain.com` (or the Railway domain)
   - `RAILS_HOSTS=your-domain.com,*.railway.app` (comma-separated allowed hosts)
   - `RAILS_SERVE_STATIC_FILES=1` (so Rails serves assets in production)
   - `SOLID_QUEUE_IN_PUMA=1` (optional: run background jobs in the Puma process)

3) Build & run
   - Railway detects Ruby. Ensure `Procfile` exists (we added one):
     - `web: bundle exec puma -C config/puma.rb`
   - After first deploy, run migrations from the Railway dashboard shell:
     - `bundle exec rails db:migrate`

4) Custom domain (optional)
   - Add a custom domain in Railway → point DNS (CNAME/ALIAS) per their instructions
   - Keep `APP_HOST` and `RAILS_HOSTS` in sync with your domain

### Option B: Vercel as an edge proxy to Railway
Vercel doesn’t natively host long-running Rails servers without containers. The simplest setup is to deploy Rails on Railway and have Vercel proxy your domain to it.

1) Deploy the app to Railway first and get the public URL (e.g., `https://your-app.up.railway.app`).

2) In this repo, edit `vercel.json` and replace `YOUR-RAILWAY-APP` with your Railway subdomain.

3) Create a Vercel project from this repo
   - No special build step needed; the `vercel.json` rewrites all paths to your Railway app
   - Set Environment Variables in Vercel (optional): not required for pure proxying

4) Add your custom domain in Vercel and assign it to this project
   - Vercel will manage DNS; traffic is proxied to Railway over HTTPS
   - On Rails, ensure `RAILS_HOSTS` includes your custom domain

Notes
- If you prefer a single platform, you can skip Vercel and point your domain directly to Railway.
- If you want to run Rails directly on Vercel, consider using a container deployment and ensure the boot command runs Puma. The proxy approach is simpler and more cost-efficient for a typical Rails app.

## Testing
```sh
bundle exec rspec
```

## Environment Variables
- `DATABASE_URL`: PostgreSQL connection string
- `GEMINI_API_KEY`: Google Gemini API key

## License
MIT
