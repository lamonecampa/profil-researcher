import { ArrowUpRight, Building2, GraduationCap } from 'lucide-react'
import type { Researcher } from '../types'

export default function ResearcherCard({ researcher, onSelect }: { researcher: Researcher; onSelect: (r: Researcher) => void }) {
  return <button className="researcher-card" onClick={() => onSelect(researcher)}>
    <div className="avatar">{researcher.full_name.split(/\s+/).slice(0,2).map(x => x[0]).join('').toUpperCase()}</div>
    <div className="researcher-info"><h3>{researcher.full_name}</h3>
      <p><GraduationCap size={14}/>{researcher.academic_title || 'Researcher'}</p>
      <p><Building2 size={14}/>{researcher.institution_name || 'Institution not listed'}</p>
      <div className="tag-row">{(researcher.research_fields || []).slice(0,3).map(x => <span className="tag" key={x}>{x}</span>)}</div>
    </div><ArrowUpRight className="card-arrow" size={18}/>
  </button>
}
