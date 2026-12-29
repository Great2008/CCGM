import { Link } from 'react-router-dom'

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
            <span className="ccg-app-feature-icon" aria-hidden="true">{item.icon}</span>
            <span className="ccg-app-feature-copy">
              <strong>{item.title}</strong>
              <small>{item.detail}</small>
            </span>
            <span className="ccg-app-feature-arrow" aria-hidden="true">→</span>
          </Link>
        ))}
      </div>
    </div>
  )
}
