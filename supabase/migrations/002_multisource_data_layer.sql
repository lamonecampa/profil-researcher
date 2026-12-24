-- ARI migration 002: multi-source ingestion, identity resolution, and provenance.
-- Safe to run after 001_initial_schema.sql. Keep raw source payloads private.

create table if not exists public.researcher_affiliations (
  id uuid primary key default gen_random_uuid(),
  researcher_id uuid not null references public.researchers(id) on delete cascade,
  institution_id uuid references public.institutions(id) on delete set null,
  institution_name text not null,
  department text,
  position text,
  start_date date,
  end_date date,
  is_current boolean not null default false,
  source_code text not null,
  source_record_id text,
  source_url text,
  retrieved_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create index if not exists researcher_affiliations_researcher_idx
  on public.researcher_affiliations(researcher_id, is_current desc);
create index if not exists researcher_affiliations_institution_idx
  on public.researcher_affiliations(institution_id);

-- One publication can have multiple external identifiers and source records.
create table if not exists public.publication_sources (
  id uuid primary key default gen_random_uuid(),
  publication_id uuid not null references public.publications(id) on delete cascade,
  source_code text not null,
  source_record_id text not null,
  source_url text,
  retrieved_at timestamptz not null default now(),
  is_primary boolean not null default false,
  unique(source_code, source_record_id)
);
create index if not exists publication_sources_publication_idx
  on public.publication_sources(publication_id);

-- Preserve source payloads for audit/reconciliation. This table is intentionally
-- inaccessible to anon/authenticated clients; write/read it only from trusted backend.
create table if not exists public.source_records (
  id uuid primary key default gen_random_uuid(),
  source_code text not null,
  source_record_id text not null,
  entity_type text not null check (entity_type in ('researcher','publication','institution','journal','project','other')),
  canonical_entity_id uuid,
  source_url text,
  payload jsonb not null,
  payload_hash text,
  retrieved_at timestamptz not null default now(),
  processed_at timestamptz,
  processing_status text not null default 'pending'
    check (processing_status in ('pending','processed','duplicate','rejected','failed')),
  processing_error text,
  created_at timestamptz not null default now(),
  unique(source_code, source_record_id)
);
create index if not exists source_records_pending_idx
  on public.source_records(processing_status, retrieved_at);
create index if not exists source_records_entity_idx
  on public.source_records(entity_type, canonical_entity_id);

-- Add missing source identifiers without forcing all sources into a fixed closed list.
alter table public.researcher_identifiers
  drop constraint if exists researcher_identifiers_source_check;
alter table public.researcher_identifiers
  add constraint researcher_identifiers_source_check
  check (source in (
    'PDDIKTI','SINTA','SCOPUS','GOOGLE_SCHOLAR','ORCID','OPENALEX',
    'CROSSREF','GARUDA','ARJUNA','SEMANTIC_SCHOLAR','OTHER'
  ));

-- Source-specific metrics remain separate. This index supports latest-value views.
create index if not exists researcher_metrics_latest_idx
  on public.researcher_metrics(researcher_id, metric_name, source, measured_at desc);

-- Public read is limited to normalized, publishable records. Raw payloads,
-- provenance audit rows, and sync job internals remain server-side.
alter table public.researcher_affiliations enable row level security;
alter table public.publication_sources enable row level security;
alter table public.source_records enable row level security;

drop policy if exists "Public read researcher affiliations" on public.researcher_affiliations;
create policy "Public read researcher affiliations"
  on public.researcher_affiliations for select to anon, authenticated using (true);

drop policy if exists "Public read publication sources" on public.publication_sources;
create policy "Public read publication sources"
  on public.publication_sources for select to anon, authenticated using (true);

-- Explicit grants for normalized public tables only.
grant select on public.researcher_affiliations, public.publication_sources to anon, authenticated;
revoke all on public.source_records from anon, authenticated;
revoke all on public.data_provenance, public.sync_jobs from anon, authenticated;

-- Extend source catalog. Status describes integration readiness, not data coverage.
insert into public.data_sources(source_code, source_name, access_method, integration_status, source_url, notes) values
 ('CROSSREF','Crossref','public_api','available','https://www.crossref.org/','Public scholarly DOI metadata API.'),
 ('SEMANTIC_SCHOLAR','Semantic Scholar','api','pending','https://www.semanticscholar.org/','Use API under its current rate limits and terms.'),
 ('OPENALEX','OpenAlex','public_api','available','https://openalex.org/','Public scholarly metadata API.')
on conflict(source_code) do update set
  source_name = excluded.source_name,
  access_method = excluded.access_method,
  source_url = excluded.source_url,
  notes = excluded.notes,
  updated_at = now();

-- Search across researcher name, affiliation, department, and research fields.
create or replace function public.search_researchers(search_query text, result_limit integer default 25)
returns setof public.researchers
language sql stable security invoker
set search_path = public
as $$
  select r.*
  from public.researchers r
  where nullif(trim(search_query), '') is not null
    and (
      r.search_document @@ websearch_to_tsquery('simple', search_query)
      or r.full_name % search_query
      or coalesce(r.institution_name, '') % search_query
    )
  order by
    ts_rank(r.search_document, websearch_to_tsquery('simple', search_query)) desc,
    similarity(r.full_name, search_query) desc
  limit greatest(1, least(coalesce(result_limit, 25), 100));
$$;
grant execute on function public.search_researchers(text, integer) to anon, authenticated;
