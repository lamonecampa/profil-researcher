# Architecture

- React + TypeScript + Vite PWA frontend.
- Supabase PostgreSQL for normalized researcher and publication data.
- Supabase Edge Functions for source-specific sync adapters.
- Vercel for static frontend deployment.

Search is database-first. Source adapters normalize records before writing to PostgreSQL. Researcher identity resolution should prioritize stable identifiers (NIDN, SINTA ID, Scopus Author ID, ORCID) and require review for ambiguous name matches.
