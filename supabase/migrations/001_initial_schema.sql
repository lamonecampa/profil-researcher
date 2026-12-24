create extension if not exists pgcrypto;
create extension if not exists pg_trgm;

create table if not exists public.institutions (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  short_name text,
  institution_type text,
  country text default 'Indonesia',
  province text,
  city text,
  website_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(name)
);

create table if not exists public.researchers (
  id uuid primary key default gen_random_uuid(),
  full_name text not null,
  normalized_name text,
  academic_title text,
  institution_id uuid references public.institutions(id) on delete set null,
  institution_name text,
  department text,
  position text,
  bio text,
  avatar_url text,
  research_fields text[] not null default '{}',
  country text default 'Indonesia',
  search_document tsvector generated always as (
    setweight(to_tsvector('simple', coalesce(full_name,'')), 'A') ||
    setweight(to_tsvector('simple', coalesce(institution_name,'')), 'B') ||
    setweight(to_tsvector('simple', coalesce(department,'')), 'B') ||
    setweight(to_tsvector('simple', coalesce(array_to_string(research_fields,' '),'')), 'C')
  ) stored,
  verification_status text not null default 'unverified'
    check (verification_status in ('unverified','partially_verified','verified','needs_review')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists researchers_search_idx on public.researchers using gin(search_document);
create index if not exists researchers_name_trgm_idx on public.researchers using gin(full_name gin_trgm_ops);
create index if not exists researchers_institution_idx on public.researchers(institution_id);

create table if not exists public.researcher_identifiers (
  id uuid primary key default gen_random_uuid(),
  researcher_id uuid not null references public.researchers(id) on delete cascade,
  source text not null check (source in ('PDDIKTI','SINTA','SCOPUS','GOOGLE_SCHOLAR','ORCID','OPENALEX','SEMANTIC_SCHOLAR','OTHER')),
  identifier text not null,
  profile_url text,
  verified boolean not null default false,
  retrieved_at timestamptz,
  created_at timestamptz not null default now(),
  unique(source, identifier)
);

create table if not exists public.journals (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  issn text,
  eissn text,
  publisher text,
  website_url text,
  scopus_source_id text,
  created_at timestamptz not null default now()
);

create table if not exists public.journal_accreditations (
  id uuid primary key default gen_random_uuid(),
  journal_id uuid not null references public.journals(id) on delete cascade,
  source text not null check (source in ('ARJUNA','SINTA','SCOPUS','WEB_OF_SCIENCE','DOAJ','OTHER')),
  rank text,
  valid_from date,
  valid_until date,
  retrieved_at timestamptz not null default now(),
  source_url text
);

create table if not exists public.publications (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  abstract text,
  publication_year integer,
  publication_date date,
  journal_id uuid references public.journals(id) on delete set null,
  journal_name text,
  doi text unique,
  url text,
  publication_type text,
  source text not null default 'MANUAL',
  source_record_id text,
  openalex_id text,
  scopus_eid text,
  language text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists publications_title_trgm_idx on public.publications using gin(title gin_trgm_ops);
create index if not exists publications_year_idx on public.publications(publication_year);

create table if not exists public.publication_authors (
  publication_id uuid not null references public.publications(id) on delete cascade,
  researcher_id uuid not null references public.researchers(id) on delete cascade,
  author_position integer,
  is_corresponding boolean default false,
  primary key(publication_id,researcher_id)
);

create table if not exists public.researcher_metrics (
  id uuid primary key default gen_random_uuid(),
  researcher_id uuid not null references public.researchers(id) on delete cascade,
  source text not null check (source in ('SINTA','SCOPUS','GOOGLE_SCHOLAR','OPENALEX','SEMANTIC_SCHOLAR','OTHER')),
  metric_name text not null,
  metric_value numeric,
  metric_unit text,
  measured_at timestamptz not null default now(),
  source_url text,
  source_record_id text,
  created_at timestamptz not null default now()
);
create index if not exists researcher_metrics_lookup_idx on public.researcher_metrics(researcher_id,source,measured_at desc);

create table if not exists public.research_projects (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  funder text,
  grant_number text,
  start_year integer,
  end_year integer,
  funding_amount numeric,
  currency text default 'IDR',
  project_url text,
  source text default 'MANUAL',
  created_at timestamptz not null default now()
);

create table if not exists public.project_researchers (
  project_id uuid not null references public.research_projects(id) on delete cascade,
  researcher_id uuid not null references public.researchers(id) on delete cascade,
  role text,
  primary key(project_id,researcher_id)
);

create table if not exists public.research_patents (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  patent_number text,
  registration_number text,
  status text,
  filing_date date,
  grant_date date,
  source_url text,
  created_at timestamptz not null default now()
);

create table if not exists public.patent_inventors (
  patent_id uuid not null references public.research_patents(id) on delete cascade,
  researcher_id uuid not null references public.researchers(id) on delete cascade,
  primary key(patent_id,researcher_id)
);

create table if not exists public.research_datasets (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  repository text,
  doi text,
  url text,
  publication_year integer,
  created_at timestamptz not null default now()
);

create table if not exists public.research_software (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  repository_url text,
  doi text,
  version text,
  created_at timestamptz not null default now()
);

create table if not exists public.researcher_outputs (
  researcher_id uuid not null references public.researchers(id) on delete cascade,
  output_type text not null check (output_type in ('DATASET','SOFTWARE')),
  output_id uuid not null,
  primary key(researcher_id,output_type,output_id)
);

create table if not exists public.data_sources (
  id uuid primary key default gen_random_uuid(),
  source_code text unique not null,
  source_name text not null,
  access_method text not null default 'manual',
  source_url text,
  integration_status text not null default 'pending'
    check (integration_status in ('pending','available','restricted','manual','disabled')),
  terms_url text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.data_provenance (
  id uuid primary key default gen_random_uuid(),
  entity_type text not null,
  entity_id uuid not null,
  source_code text not null,
  source_record_id text,
  source_url text,
  retrieved_at timestamptz not null default now(),
  verification_status text not null default 'unverified',
  raw_payload jsonb
);

create table if not exists public.sync_jobs (
  id uuid primary key default gen_random_uuid(),
  source_code text not null,
  status text not null default 'queued' check (status in ('queued','running','completed','failed','cancelled')),
  started_at timestamptz,
  finished_at timestamptz,
  records_read integer default 0,
  records_inserted integer default 0,
  records_updated integer default 0,
  error_message text,
  created_at timestamptz not null default now()
);

insert into public.data_sources(source_code,source_name,access_method,integration_status,source_url,notes) values
 ('PDDIKTI','PDDIKTI','official_portal','manual','https://pddikti.kemdiktisaintek.go.id/','Use permitted public access or approved integration.'),
 ('SINTA','SINTA','portal_or_authorized_api','manual','https://sinta.kemdiktisaintek.go.id/','Do not assume an unrestricted public API.'),
 ('GARUDA','GARUDA','portal_or_authorized_api','manual','https://garuda.kemdiktisaintek.go.id/','Store source links and retrieval timestamps.'),
 ('ARJUNA','ARJUNA','portal_or_authorized_api','manual','https://arjuna.kemdiktisaintek.go.id/','Journal accreditation data, not researcher identity.'),
 ('GOOGLE_SCHOLAR','Google Scholar','user_supplied_profile_or_export','restricted','https://scholar.google.com/','No generally supported official public bulk API.'),
 ('SCOPUS','Scopus','elsevier_api','restricted','https://www.scopus.com/','Requires API entitlement and applicable institutional access.'),
 ('ORCID','ORCID','public_api','available','https://orcid.org/','Persistent researcher identifiers.'),
 ('OPENALEX','OpenAlex','public_api','available','https://openalex.org/','Scholarly metadata and entity discovery.'),
 ('CROSSREF','Crossref','public_api','available','https://www.crossref.org/','DOI and publication metadata.'),
 ('SEMANTIC_SCHOLAR','Semantic Scholar','api','pending','https://www.semanticscholar.org/','Check API key and usage limits.')
on conflict(source_code) do nothing;

alter table public.institutions enable row level security;
alter table public.researchers enable row level security;
alter table public.researcher_identifiers enable row level security;
alter table public.journals enable row level security;
alter table public.journal_accreditations enable row level security;
alter table public.publications enable row level security;
alter table public.publication_authors enable row level security;
alter table public.researcher_metrics enable row level security;
alter table public.research_projects enable row level security;
alter table public.project_researchers enable row level security;
alter table public.research_patents enable row level security;
alter table public.patent_inventors enable row level security;
alter table public.research_datasets enable row level security;
alter table public.research_software enable row level security;
alter table public.researcher_outputs enable row level security;
alter table public.data_sources enable row level security;
alter table public.data_provenance enable row level security;
alter table public.sync_jobs enable row level security;

create policy "Public read institutions" on public.institutions for select to anon, authenticated using (true);
create policy "Public read researchers" on public.researchers for select to anon, authenticated using (true);
create policy "Public read identifiers" on public.researcher_identifiers for select to anon, authenticated using (true);
create policy "Public read journals" on public.journals for select to anon, authenticated using (true);
create policy "Public read accreditations" on public.journal_accreditations for select to anon, authenticated using (true);
create policy "Public read publications" on public.publications for select to anon, authenticated using (true);
create policy "Public read publication authors" on public.publication_authors for select to anon, authenticated using (true);
create policy "Public read metrics" on public.researcher_metrics for select to anon, authenticated using (true);
create policy "Public read projects" on public.research_projects for select to anon, authenticated using (true);
create policy "Public read project researchers" on public.project_researchers for select to anon, authenticated using (true);
create policy "Public read patents" on public.research_patents for select to anon, authenticated using (true);
create policy "Public read patent inventors" on public.patent_inventors for select to anon, authenticated using (true);
create policy "Public read datasets" on public.research_datasets for select to anon, authenticated using (true);
create policy "Public read software" on public.research_software for select to anon, authenticated using (true);
create policy "Public read researcher outputs" on public.researcher_outputs for select to anon, authenticated using (true);
create policy "Public read source catalog" on public.data_sources for select to anon, authenticated using (true);

create or replace function public.search_researchers(search_query text)
returns setof public.researchers
language sql stable security invoker
set search_path = public
as $$
  select r.* from public.researchers r
  where r.search_document @@ websearch_to_tsquery('simple', search_query)
     or r.full_name % search_query
  order by ts_rank(r.search_document, websearch_to_tsquery('simple', search_query)) desc
  limit 50;
$$;

grant usage on schema public to anon, authenticated;
grant select on public.institutions, public.researchers, public.researcher_identifiers,
 public.journals, public.journal_accreditations, public.publications, public.publication_authors,
 public.researcher_metrics, public.research_projects, public.project_researchers, public.research_patents,
 public.patent_inventors, public.research_datasets, public.research_software, public.researcher_outputs,
 public.data_sources to anon, authenticated;
grant execute on function public.search_researchers(text) to anon, authenticated;
