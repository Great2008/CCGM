import { Link } from 'react-router-dom'
import { ArrowRight } from 'lucide-react'

export default function AppSectionPage({ eyebrow, title, description, items }) {
  return (
    <div className="ccg-app-page">
      <section className="ccg-app-welcome">
        <p className="ccg-app-eyebrow">{eyebrow}</p>
        <h1>{title}</h1>
        <p>{description}</p>
      </section>

      <div className="ccg-app-feature-list">
        {items.map(item => (
          <Link to={item.to} className="ccg-app-feature-card" key={item.to}>
            <span className="ccg-app-feature-icon" aria-hidden="true"><item.icon size={23} strokeWidth={1.8} /></span>
            <span className="ccg-app-feature-copy">
              <strong>{item.title}</strong>
              <small>{item.detail}</small>
            </span>
            <span className="ccg-app-feature-arrow" aria-hidden="true"><ArrowRight size={18} /></span>
          </Link>
        ))}
      </div>
    </div>
  )
}
