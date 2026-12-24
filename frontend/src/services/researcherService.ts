import { supabase, isSupabaseConfigured } from '../lib/supabase'
import type { Researcher } from '../types'

export async function searchResearchers(query: string): Promise<Researcher[]> {
  if (!isSupabaseConfigured || !supabase || !query.trim()) return []
  const { data, error } = await supabase.from('researchers')
    .select('id,full_name,academic_title,institution_name,department,research_fields,sinta_id,scopus_author_id,orcid_id,google_scholar_id,avatar_url,bio')
    .textSearch('search_document', query.trim(), { type: 'websearch', config: 'simple' })
    .limit(25)
  if (error) throw error
  return (data ?? []) as Researcher[]
}

export async function getResearcher(id: string): Promise<Researcher | null> {
  if (!isSupabaseConfigured || !supabase) return null
  const { data, error } = await supabase.from('researchers').select('*').eq('id', id).maybeSingle()
  if (error) throw error
  return data as Researcher | null
}
