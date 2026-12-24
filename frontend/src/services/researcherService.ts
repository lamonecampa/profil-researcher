import { supabase, isSupabaseConfigured } from '../lib/supabase'
import type { Researcher, ResearcherIdentifier } from '../types'

type ResearcherRow = Researcher & {
  researcher_identifiers?: ResearcherIdentifier[]
}

function normalizeResearcher(row: ResearcherRow): Researcher {
  const ids = row.researcher_identifiers ?? []
  const identifier = (source: string) => ids.find(item => item.source === source)?.identifier ?? null
  return {
    ...row,
    sinta_id: identifier('SINTA'),
    scopus_author_id: identifier('SCOPUS'),
    orcid_id: identifier('ORCID'),
    google_scholar_id: identifier('GOOGLE_SCHOLAR'),
  }
}

export async function searchResearchers(query: string): Promise<Researcher[]> {
  if (!isSupabaseConfigured || !supabase || !query.trim()) return []
  const { data, error } = await supabase.from('researchers')
    .select('id,full_name,academic_title,institution_name,department,research_fields,avatar_url,bio,researcher_identifiers(source,identifier)')
    .textSearch('search_document', query.trim(), { type: 'websearch', config: 'simple' })
    .limit(25)
  if (error) throw error
  return ((data ?? []) as ResearcherRow[]).map(normalizeResearcher)
}

export async function getResearcher(id: string): Promise<Researcher | null> {
  if (!isSupabaseConfigured || !supabase) return null
  const { data, error } = await supabase.from('researchers')
    .select('id,full_name,academic_title,institution_name,department,research_fields,avatar_url,bio,researcher_identifiers(source,identifier)')
    .eq('id', id)
    .maybeSingle()
  if (error) throw error
  return data ? normalizeResearcher(data as ResearcherRow) : null
}
