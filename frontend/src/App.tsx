import { useState } from 'react'
import type { FormEvent } from 'react'
import { Activity, ArrowLeft, BookOpen, Building2, ChevronRight, Database, Globe2, Search, ShieldCheck, Sparkles, Users } from 'lucide-react'
import ResearcherCard from './components/ResearcherCard'
import { isSupabaseConfigured } from './lib/supabase'
import { searchResearchers } from './services/researcherService'
import type { Researcher } from './types'

const sources = ['SINTA', 'Google Scholar', 'Scopus', 'GARUDA', 'PDDIKTI', 'ARJUNA', 'OpenAlex', 'Crossref', 'ORCID']
const demo: Researcher[] = [
  { id:'demo-1', full_name:'Dr. Example Researcher, M.T.', academic_title:'Lektor', institution_name:'Universitas Contoh Indonesia', department:'Teknik Elektro', research_fields:['Internet of Things','Wireless Sensor Networks'], sinta_id:'0000000', scopus_author_id:'00000000000', orcid_id:'0000-0000-0000-0000', google_scholar_id:'example-id' },
  { id:'demo-2', full_name:'Prof. Example Scientist, Ph.D.', academic_title:'Profesor', institution_name:'Institut Teknologi Contoh', department:'Informatika', research_fields:['Artificial Intelligence','Data Science'], sinta_id:'0000001', scopus_author_id:'00000000001', orcid_id:'0000-0000-0000-0001' },
]

export default function App() {
  const [query,setQuery] = useState('')
  const [results,setResults] = useState<Researcher[]>([])
  const [selected,setSelected] = useState<Researcher|null>(null)
  const [loading,setLoading] = useState(false)
  const [message,setMessage] = useState('')
  async function runSearch(e: FormEvent) {
    e.preventDefault(); if (!query.trim()) return
    setLoading(true); setMessage('')
    try {
      if (!isSupabaseConfigured) { setResults(demo.filter(x => x.full_name.toLowerCase().includes(query.toLowerCase()) || x.institution_name?.toLowerCase().includes(query.toLowerCase()) || x.research_fields?.some(f=>f.toLowerCase().includes(query.toLowerCase())))); setMessage('Demo mode: connect Supabase to search verified researcher records. Demo records are fictional.') }
      else { const data = await searchResearchers(query); setResults(data); if (!data.length) setMessage('No matching researcher found in the current database.') }
    } catch (err) { setMessage(err instanceof Error ? err.message : 'Search failed. Check Supabase configuration and database policies.') }
    finally { setLoading(false) }
  }
  return <main className="app-shell">
    <header className="topbar"><a className="brand" href="/"><span className="brand-mark"><Activity size={21}/></span><span>ARI<small>ACADEMIC RESEARCH INTELLIGENCE</small></span></a><nav><a href="#explore">Explore</a><a href="#sources">Data Sources</a><span className="status"><i/> {isSupabaseConfigured?'Database connected':'Demo mode'}</span></nav></header>
    <section className="hero" id="explore"><div className="hero-glow"/><div className="eyebrow"><Sparkles size={14}/> INDONESIAN RESEARCH ECOSYSTEM</div><h1>Discover the people<br/><em>behind the research.</em></h1><p className="hero-copy">Explore researchers, publications, institutions, and academic impact across Indonesia.</p>
      <form className="search-box" onSubmit={runSearch}><Search size={21}/><input value={query} onChange={e=>setQuery(e.target.value)} placeholder="Search researcher, NIDN, university, or research topic..."/><button disabled={loading}>{loading?'Searching':'Search'} <ChevronRight size={17}/></button></form>
      <div className="search-hints">Try: researcher name · institution · Internet of Things · computer networks</div>
    </section>
    {message&&<div className="notice">{message}</div>}
    {results.length>0&&<section className="results"><div className="section-heading"><div><span className="eyebrow">SEARCH RESULTS</span><h2>Researchers found</h2></div><span>{results.length} records</span></div>{results.map(r=><ResearcherCard key={r.id} researcher={r} onSelect={setSelected}/>)}</section>}
    {selected&&<section className="profile-panel"><button className="back-button" onClick={()=>setSelected(null)}><ArrowLeft size={16}/> Back to results</button><div className="profile-head"><div className="avatar big">{selected.full_name.slice(0,1)}</div><div><span className="eyebrow">RESEARCHER PROFILE</span><h2>{selected.full_name}</h2><p>{selected.academic_title} · {selected.institution_name}</p></div></div><div className="metrics-grid">{[['SINTA',selected.sinta_id||'Not linked'],['Scopus Author ID',selected.scopus_author_id||'Not linked'],['Google Scholar',selected.google_scholar_id||'Not linked'],['ORCID',selected.orcid_id||'Not linked']].map(([k,v])=><div className="metric" key={k}><small>{k}</small><strong>{v}</strong></div>)}</div><p className="profile-note">Profile identifiers are displayed as stored. Publication metrics and works will appear when source records are synchronized.</p></section>}
    {!results.length&&!selected&&<section className="feature-grid"><article><span><Users/></span><h3>Researcher Profiles</h3><p>Find academic identities, affiliations, and research interests.</p></article><article><span><BookOpen/></span><h3>Research Output</h3><p>Discover articles, journals, proceedings, books, and datasets.</p></article><article><span><Activity/></span><h3>Research Impact</h3><p>Understand citations and source-specific academic metrics.</p></article><article><span><Building2/></span><h3>Institutions</h3><p>Explore universities and collaborative research networks.</p></article></section>}
    <section className="source-section" id="sources"><div className="section-heading"><div><span className="eyebrow">MULTI-SOURCE INTELLIGENCE</span><h2>One discovery layer. Multiple sources.</h2></div><Database size={24}/></div><p className="source-copy">ARI is designed to normalize academic records while preserving each source's identity, coverage, and retrieval date.</p><div className="source-chips">{sources.map(s=><span key={s}><ShieldCheck size={14}/>{s}</span>)}</div></section>
    <footer><div className="brand"><span className="brand-mark"><Activity size={18}/></span><span>ARI<small>RESEARCH DISCOVERY PLATFORM</small></span></div><span>Data must remain attributable, dated, and verifiable.</span><span>Built for the Indonesian research ecosystem <Globe2 size={14}/></span></footer>
  </main>
}
