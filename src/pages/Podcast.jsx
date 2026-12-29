import { useEffect, useMemo, useState } from 'react'
import supabase from '../lib/supabase'
import SEO from '../components/SEO'
import { ShareButtonLight } from '../components/ShareButton'
import { APP_URL } from '../lib/config'

function todayInNigeria() {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Africa/Lagos', year: 'numeric', month: '2-digit', day: '2-digit',
  }).formatToParts(new Date())
  const value = Object.fromEntries(parts.map(part => [part.type, part.value]))
  return `${value.year}-${value.month}-${value.day}`
}

function formatDate(date) {
  if (!date) return ''
  return new Date(`${date}T12:00:00Z`).toLocaleDateString('en-NG', {
    timeZone: 'Africa/Lagos', weekday: 'long', month: 'long', day: 'numeric', year: 'numeric',
  })
}

function mondayFor(dateString) {
  const date = new Date(`${dateString}T12:00:00Z`)
  const day = date.getUTCDay()
  date.setUTCDate(date.getUTCDate() + (day === 0 ? -6 : 1 - day))
  return date
}

function weekLabel(monday) {
  const sunday = new Date(monday)
  sunday.setUTCDate(sunday.getUTCDate() + 6)
  const thisMonday = mondayFor(todayInNigeria())
  const weeksAgo = Math.round((thisMonday - monday) / (7 * 86400000))
  if (weeksAgo === 0) return 'This week'
  if (weeksAgo === 1) return 'Last week'
  const options = { month: 'short', day: 'numeric' }
  return `Week of ${monday.toLocaleDateString('en-NG', { ...options, timeZone: 'UTC' })} – ${sunday.toLocaleDateString('en-NG', { ...options, timeZone: 'UTC' })}`
}

export default function Podcast() {
  const [episodes, setEpisodes] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [expanded, setExpanded] = useState({})
  const [search, setSearch] = useState('')
  const [weekFilter, setWeekFilter] = useState('all')

  useEffect(() => {
    let active = true
    const loadEpisodes = async () => {
      setLoading(true)
      setError('')
      const { data, error: queryError } = await supabase
        .from('podcast_episodes')
        .select('id, episode_date, title, script, audio_url, duration_seconds, status')
        .eq('published', true)
        .lte('episode_date', todayInNigeria())
        .order('episode_date', { ascending: false })
        .limit(60)
      if (!active) return
      if (queryError) setError('We could not load the episodes. Please check your connection and try again.')
      else setEpisodes(data || [])
      setLoading(false)
    }
    loadEpisodes()
    return () => { active = false }
  }, [])

  const weekOptions = useMemo(() => {
    const weeks = new Map()
    episodes.forEach(episode => {
      const monday = mondayFor(episode.episode_date)
      const key = monday.toISOString().slice(0, 10)
      if (!weeks.has(key)) weeks.set(key, { key, monday })
    })
    return [...weeks.values()].sort((a, b) => b.monday - a.monday)
  }, [episodes])

  const filtered = useMemo(() => episodes.filter(episode => {
    const matchesSearch = !search || (episode.title || '').toLowerCase().includes(search.toLowerCase())
    const matchesWeek = weekFilter === 'all' || mondayFor(episode.episode_date).toISOString().slice(0, 10) === weekFilter
    return matchesSearch && matchesWeek
  }), [episodes, search, weekFilter])

  const today = todayInNigeria()

  return (
    <div className="amad-page">
      <SEO title="A Moment a Day" />
      <header className="amad-hero">
        <span className="amad-eyebrow">DAILY ENCOURAGEMENT</span>
        <div className="amad-mic" aria-hidden="true">🎙️</div>
        <h1>A Moment a Day</h1>
        <p>Start your day with a word of faith, hope, and encouragement.</p>
        <span className="amad-hero-note">A little time in the Word. A lasting impact on your day.</span>
      </header>
      <main className="amad-content">
        <div className="amad-heading">
          <div>
            <span className="amad-eyebrow amad-eyebrow-dark">LISTEN • REFLECT • GROW</span>
            <h2>Daily episodes</h2>
          </div>
          <span className="amad-count">{episodes.length} available</span>
        </div>
        <div className="amad-filters">
          <input type="search" value={search} onChange={event => setSearch(event.target.value)} placeholder="Search episode titles" aria-label="Search episodes" />
          <select value={weekFilter} onChange={event => setWeekFilter(event.target.value)} aria-label="Filter episodes by week">
            <option value="all">All weeks</option>
            {weekOptions.map(({ key, monday }) => <option key={key} value={key}>{weekLabel(monday)}</option>)}
          </select>
        </div>
        {loading && <p className="amad-state">Loading daily encouragement…</p>}
        {!loading && error && <p className="amad-state amad-error">{error}</p>}
        {!loading && !error && filtered.length === 0 && <p className="amad-state">{episodes.length ? 'No episodes match your search.' : 'New episodes are being prepared. Please check back soon.'}</p>}
        <div className="amad-episodes">
          {filtered.map(episode => {
            const isToday = episode.episode_date === today
            return (
              <article className={`amad-episode${isToday ? ' amad-episode-today' : ''}`} key={episode.id}>
                <div className="amad-episode-top">
                  <time dateTime={episode.episode_date}>{formatDate(episode.episode_date)}</time>
                  {isToday && <span className="amad-today-pill">TODAY</span>}
                </div>
                <h3>{episode.title}</h3>
                {episode.audio_url ? (
                  <audio controls preload="metadata" src={episode.audio_url}>Your browser does not support audio playback.</audio>
                ) : (
                  <p className="amad-audio-pending">{isToday ? "Today's audio is still being prepared. Please check back shortly." : 'Audio is not available for this episode yet.'}</p>
                )}
                <div className="amad-episode-actions">
                  <button type="button" onClick={() => setExpanded(current => ({ ...current, [episode.id]: !current[episode.id] }))}>{expanded[episode.id] ? 'Hide reflection' : 'Read along'}</button>
                  <ShareButtonLight title={episode.title} text={`Listen to “${episode.title}” from A Moment a Day on CCG World: ${APP_URL}/podcast`} includeLink={false} label="Share episode" />
                  {episode.duration_seconds > 0 && <span className="amad-duration">{Math.ceil(episode.duration_seconds / 60)} min</span>}
                </div>
                {expanded[episode.id] && episode.script && <p className="amad-script">{episode.script}</p>}
              </article>
            )
          })}
        </div>
      </main>
    </div>
  )
}
