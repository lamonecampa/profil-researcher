export type ResearcherIdentifier = {
  source: string
  identifier: string
}

export type Researcher = {
  id: string
  full_name: string
  academic_title?: string | null
  institution_name?: string | null
  department?: string | null
  research_fields?: string[] | null
  sinta_id?: string | null
  scopus_author_id?: string | null
  orcid_id?: string | null
  google_scholar_id?: string | null
  avatar_url?: string | null
  bio?: string | null
}

export type Publication = {
  id: string
  title: string
  publication_year?: number | null
  journal_name?: string | null
  doi?: string | null
  source?: string | null
  quartile?: string | null
}
