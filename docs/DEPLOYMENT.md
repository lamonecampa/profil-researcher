# Deployment

## Vercel
1. Import `lamonecampa/profil-researcher` in Vercel.
2. Set Root Directory to `frontend`.
3. Framework: Vite; Build: `npm run build`; Output: `dist`.
4. Add `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`.
5. Deploy.

Do not expose the Supabase service-role key in any `VITE_` variable. Public read access is governed by PostgreSQL RLS policies.
