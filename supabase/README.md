# ARI Supabase Setup

This folder contains the database migrations for Academic Research Intelligence (ARI).

## 1. Create a Supabase project
1. Open https://supabase.com/dashboard and create a new project.
2. Choose a strong database password and a region close to your primary users.
3. Wait until the database is ready.

## 2. Apply migrations in order
Open **SQL Editor** in the Supabase dashboard and run these files in order:

1. `migrations/001_initial_schema.sql`
2. `migrations/002_multisource_data_layer.sql`

Do not run migration 002 before migration 001. The scripts create the normalized research schema, source catalog, source-specific identifiers and metrics, affiliation history, publication source mappings, private raw-source storage, search function, and row-level security policies.

## 3. Configure the frontend
In **Project Settings → API**, copy:
- Project URL → `VITE_SUPABASE_URL`
- Publishable key (or legacy anon key) → `VITE_SUPABASE_ANON_KEY`

Add both values to Vercel → Project → Settings → Environment Variables, for Production, Preview, and Development as appropriate. Redeploy after changing environment variables.

For local development, copy `frontend/.env.example` to `frontend/.env.local` and fill in the same two values.

## 4. Security rules
- The frontend may use only the publishable/anon key.
- Never put the `service_role` or secret key in a `VITE_*` variable, browser bundle, GitHub commit, or public issue.
- Normalized public research records are readable according to RLS.
- `source_records`, `data_provenance`, and `sync_jobs` are server-side tables. Do not grant public client access to raw payloads or ingestion internals.
- Source ingestion must run in a trusted backend such as Supabase Edge Functions using server-side secrets.

## 5. Initial data status
Applying the migrations creates the schema and source catalog, not a national researcher dataset. Real records must be imported from permitted source APIs or approved exports. The source catalog's `integration_status` indicates integration readiness, not completeness of coverage.

## 6. Verify the setup
After running both migrations:
1. In Table Editor, confirm tables such as `researchers`, `publications`, `researcher_identifiers`, `researcher_metrics`, `publication_sources`, and `source_records` exist.
2. In SQL Editor, run:
   ```sql
   select source_code, source_name, integration_status
   from public.data_sources
   order by source_name;
   ```
3. Confirm the frontend has the two public environment variables and redeploy.
