# Academic Research Intelligence (ARI)

National public researcher discovery microsite. React 19, TypeScript, Vite, Supabase and PWA.

## Repository layout
- `frontend/`: Vite application (Vercel Root Directory: `frontend`).
- `supabase/migrations/`: PostgreSQL schema and RLS policies.
- `supabase/functions/`: Edge Functions.
- `docs/`: architecture, data sources, and deployment notes.

## Local development
```bash
cd frontend
cp .env.example .env.local
npm install
npm run dev
```

Set `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` in `frontend/.env.local`. Never put the Supabase service-role key in frontend environment variables.

## Supabase
Run `supabase/migrations/001_initial_schema.sql` in the Supabase SQL Editor. Configure Edge Function secrets separately.

## Vercel
Import `lamonecampa/profil-researcher`. Set **Root Directory** to `frontend`, Framework Preset to **Vite**, Build Command to `npm run build`, Output Directory to `dist`, and add the two `VITE_SUPABASE_*` environment variables.

## Data-source status
This MVP provides the database, search UI and integration foundation. It does not claim live integration with SINTA, GARUDA, ARJUNA, PDDIKTI, Google Scholar or Scopus until authorized connectors are configured and tested. Every imported metric should retain source and retrieval timestamp.
