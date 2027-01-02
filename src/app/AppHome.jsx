import { Link } from 'react-router-dom'
import { useAuth } from '../contexts/AuthContext'
import DailyVerseBanner from '../components/DailyVerseBanner'
import { BookOpen, Sunrise, Mic2, Music2, ClipboardList, ArrowRight } from 'lucide-react'

const QUICK_LINKS = [
  { to: '/bible', icon: BookOpen, title: 'Read the Bible', detail: 'Continue in the Word' },
  { to: '/devotional', icon: Sunrise, title: 'Daily devotional', detail: 'A moment for reflection' },
  { to: '/podcast', icon: Mic2, title: 'A Moment a Day', detail: 'Listen to daily encouragement' },
  { to: '/hymnal', icon: Music2, title: 'Hymnal', detail: 'Songs and sacred music' },
  { to: '/sabbath-school', icon: ClipboardList, title: 'Sabbath School', detail: 'Study this week’s lesson' },
]

export default function AppHome() {
  const { profile } = useAuth()
  const name = profile?.display_name || profile?.full_name?.split(' ')[0]

  return (
    <div className="ccg-app-page">
      <section className="ccg-app-welcome">
        <p className="ccg-app-eyebrow">YOUR DAILY WALK</p>
        <h1>{name ? `Welcome back, ${name}.` : 'Welcome to CCG World.'}</h1>
        <p>Make room for the Word, grow in faith, and stay connected with the church family.</p>
      </section>

      <DailyVerseBanner />

      <section className="ccg-app-section">
        <div className="ccg-app-section-heading">
          <div>
            <p className="ccg-app-eyebrow">A GOOD PLACE TO BEGIN</p>
            <h2>Continue your walk</h2>
          </div>
          <Link to="/word">Explore Word</Link>
        </div>
        <div className="ccg-app-quick-grid">
          {QUICK_LINKS.map(item => (
            <Link to={item.to} className="ccg-app-quick-card" key={item.to}>
              <span className="ccg-app-quick-icon" aria-hidden="true"><item.icon size={25} strokeWidth={1.8} /></span>
              <strong>{item.title}</strong>
              <small>{item.detail}</small>
            </Link>
          ))}
        </div>
      </section>

      <section className="ccg-app-feature-row">
        <div>
          <p className="ccg-app-eyebrow">WORSHIP TOGETHER</p>
          <h2>Stay connected to the life of the church.</h2>
          <p>Find programmes, upcoming events, live services and opportunities to encourage one another.</p>
        </div>
        <Link to="/fellowship" className="ccg-app-primary-link">Explore Fellowship <ArrowRight size={17} aria-hidden="true" /></Link>
      </section>
    </div>
  )
}
