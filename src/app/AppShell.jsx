import { Link, NavLink, Outlet } from 'react-router-dom'
import { useAuth } from '../contexts/AuthContext'
import { House, BookOpen, Music2, Users, UserRound, Bell } from 'lucide-react'

const TABS = [
  { to: '/', label: 'Home', icon: House, end: true },
  { to: '/word', label: 'Word', icon: BookOpen },
  { to: '/worship', label: 'Worship', icon: Music2 },
  { to: '/fellowship', label: 'Fellowship', icon: Users },
  { to: '/profile', label: 'Profile', icon: UserRound },
]

export default function AppShell() {
  const { profile } = useAuth()
  const displayName = profile?.display_name || profile?.full_name?.split(' ')[0]

  return (
    <div className="ccg-app-shell">
      <header className="ccg-app-header">
        <Link to="/" className="ccg-app-brand" aria-label="CCG World home">
          <img src="/logo.png" alt="" />
          <span>
            <strong>CCG World</strong>
            <small>{displayName ? `Welcome, ${displayName}` : 'Faith. Fellowship. Growth.'}</small>
          </span>
        </Link>
        <Link to="/notifications" className="ccg-app-notifications" aria-label="Open notifications">
          <Bell size={21} strokeWidth={1.9} aria-hidden="true" />
        </Link>
      </header>

      <main className="ccg-app-main">
        <Outlet />
      </main>

      <nav className="ccg-app-tabbar" aria-label="Main app navigation">
        {TABS.map(tab => (
          <NavLink
            key={tab.to}
            to={tab.to}
            end={tab.end}
            className={({ isActive }) => `ccg-app-tab${isActive ? ' is-active' : ''}`}
          >
            <span className="ccg-app-tab-icon" aria-hidden="true"><tab.icon size={21} strokeWidth={1.9} /></span>
            <span>{tab.label}</span>
          </NavLink>
        ))}
      </nav>
    </div>
  )
}
