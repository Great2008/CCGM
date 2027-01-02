import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom'
import { Capacitor } from '@capacitor/core'
import { useEffect, useState } from 'react'
import { AuthProvider, useAuth } from './contexts/AuthContext'
import { ThemeProvider } from './contexts/ThemeContext'
import { useNativeSetup } from './hooks/useNativeSetup'
import { syncContentIfNeeded } from './lib/contentSync'
import AppSplash from './components/AppSplash'
import UpdatePrompt from './components/UpdatePrompt'
import Navbar from './components/Navbar'
import Footer from './components/Footer'
import Home from './pages/Home'
import Sermons from './pages/Sermons'
import Events from './pages/Events'
import About from './pages/About'
import Contact from './pages/Contact'
import Gallery from './pages/Gallery'
import Blog from './pages/Blog'
import Newsletter from './pages/Newsletter'
import MealTicket from './pages/MealTicket'
import Bible from './pages/Bible'
import Hymnal from './pages/Hymnal'
import Devotional from './pages/Devotional'
import Podcast from './pages/Podcast'
import Timeline from './pages/Timeline'
import Live from './pages/Live'
import PushPrompt from './components/PushPrompt'
import SabbathSchool from './pages/SabbathSchool'
import Notifications from './pages/Notifications'
import FindChurch from './pages/FindChurch'
import PrayerWall from './pages/PrayerWall'
import Studio from './pages/Studio'
import Profile from './pages/Profile'
import Search from './pages/Search'
import Certificate from './pages/Certificate'
import Guidelines from './pages/Guidelines'
import Verify from './pages/Verify'
import Programme from './pages/Programme'
import SuspensionNotice from './components/SuspensionNotice'
import AppShell from './app/AppShell'
import AppHome from './app/AppHome'
import AppSectionPage from './app/AppSectionPage'
import { BookOpen, Sunrise, Mic2, ClipboardList, Music2, Radio, PlayCircle, Globe2, HandHeart, CalendarDays, CalendarRange, Church } from 'lucide-react'

const WORD_ITEMS = [
  { to: '/bible', icon: BookOpen, title: 'Holy Bible', detail: 'Read and search the King James Version, including offline.' },
  { to: '/devotional', icon: Sunrise, title: 'Daily devotional', detail: 'Daily reflections for a growing life of faith.' },
  { to: '/podcast', icon: Mic2, title: 'A Moment a Day', detail: 'A short audio word of faith and encouragement.' },
  { to: '/sabbath-school', icon: ClipboardList, title: 'Sabbath School', detail: 'Study the weekly lesson and related resources.' },
]

const WORSHIP_ITEMS = [
  { to: '/hymnal', icon: Music2, title: 'Hymnal', detail: 'Explore hymns, sacred songs and available audio.' },
  { to: '/sermons', icon: Mic2, title: 'Sermons', detail: 'Listen to and revisit messages from the ministry.' },
  { to: '/live', icon: Radio, title: 'Live services', detail: 'Watch live and scheduled church broadcasts.' },
  { to: '/studio', icon: PlayCircle, title: 'Media library', detail: 'Browse video programmes and playlists.' },
]

const FELLOWSHIP_ITEMS = [
  { to: '/timeline', icon: Globe2, title: 'Church community', detail: 'Updates and encouragement from the CCGM community.' },
  { to: '/prayer-wall', icon: HandHeart, title: 'Prayer wall', detail: 'Share a request and encourage others in prayer.' },
  { to: '/events', icon: CalendarDays, title: 'Events', detail: 'Discover upcoming church events.' },
  { to: '/programme', icon: CalendarRange, title: 'Programmes', detail: 'View programme schedules and sessions.' },
  { to: '/find-church', icon: Church, title: 'Find an assembly', detail: 'Find a CCGM worship location.' },
]

function AppRoutes() {
  return (
    <Routes>
      <Route element={<AppShell />}>
        <Route index element={<AppHome />} />
        <Route path="word" element={<AppSectionPage eyebrow="SCRIPTURE & GROWTH" title="The Word" description="Build a steady rhythm of reading, learning and growing in the Word of God." items={WORD_ITEMS} />} />
        <Route path="worship" element={<AppSectionPage eyebrow="WORSHIP & MEDIA" title="Worship" description="Resources to support personal worship and shared church services." items={WORSHIP_ITEMS} />} />
        <Route path="fellowship" element={<AppSectionPage eyebrow="LIFE TOGETHER" title="Fellowship" description="Stay connected with church life, prayer, programmes and upcoming events." items={FELLOWSHIP_ITEMS} />} />
        <Route path="profile" element={<Profile />} />
        <Route path="notifications" element={<Notifications />} />
        <Route path="bible" element={<Bible />} />
        <Route path="hymnal" element={<Hymnal />} />
        <Route path="devotional" element={<Devotional />} />
        <Route path="podcast" element={<Podcast />} />
        <Route path="sabbath-school" element={<SabbathSchool />} />
        <Route path="sermons" element={<Sermons />} />
        <Route path="live" element={<Live />} />
        <Route path="studio" element={<Studio />} />
        <Route path="timeline" element={<Timeline />} />
        <Route path="prayer-wall" element={<PrayerWall />} />
        <Route path="events" element={<Events />} />
        <Route path="programme" element={<Programme />} />
        <Route path="meal-ticket" element={<MealTicket />} />
        <Route path="find-church" element={<FindChurch />} />
        <Route path="newsletter" element={<Newsletter />} />
        <Route path="about" element={<About />} />
        <Route path="contact" element={<Contact />} />
        <Route path="gallery" element={<Gallery />} />
        <Route path="blog" element={<Blog />} />
        <Route path="blog/:id" element={<Blog />} />
        <Route path="search" element={<Search />} />
        <Route path="certificate" element={<Certificate />} />
        <Route path="verify" element={<Verify />} />
        <Route path="guidelines" element={<Guidelines />} />
        <Route path="*" element={<Navigate to="/" replace />} />
      </Route>
    </Routes>
  )
}

function WebsiteRoutes() {
  return (
    <Routes>
      <Route path="/" element={<Home />} />
      <Route path="/sermons" element={<Sermons />} />
      <Route path="/events" element={<Events />} />
      <Route path="/about" element={<About />} />
      <Route path="/contact" element={<Contact />} />
      <Route path="/gallery" element={<Gallery />} />
      <Route path="/blog" element={<Blog />} />
      <Route path="/blog/:id" element={<Blog />} />
      <Route path="/newsletter" element={<Newsletter />} />
      <Route path="/meal-ticket" element={<MealTicket />} />
      <Route path="/bible" element={<Bible />} />
      <Route path="/hymnal" element={<Hymnal />} />
      <Route path="/devotional" element={<Devotional />} />
      <Route path="/podcast" element={<Podcast />} />
      <Route path="/timeline" element={<Timeline />} />
      <Route path="/live" element={<Live />} />
      <Route path="/sabbath-school" element={<SabbathSchool />} />
      <Route path="/notifications" element={<Notifications />} />
      <Route path="/find-church" element={<FindChurch />} />
      <Route path="/prayer-wall" element={<PrayerWall />} />
      <Route path="/studio" element={<Studio />} />
      <Route path="/profile" element={<Profile />} />
      <Route path="/search" element={<Search />} />
      <Route path="/certificate" element={<Certificate />} />
      <Route path="/verify" element={<Verify />} />
      <Route path="/programme" element={<Programme />} />
      <Route path="/guidelines" element={<Guidelines />} />
    </Routes>
  )
}

function AppInner() {
  const { user } = useAuth()
  const [splashDone, setSplashDone] = useState(false)
  const isNativeApp = Capacitor.isNativePlatform()

  useNativeSetup()
  useEffect(() => { syncContentIfNeeded() }, [])

  useEffect(() => {
    const hideSplash = async () => {
      try {
        const { SplashScreen } = await import('@capacitor/splash-screen')
        await SplashScreen.hide({ fadeOutDuration: 0 })
      } catch {
        // Web experience has no native splash screen.
      }
    }
    hideSplash()
  }, [])

  return (
    <>
      {!splashDone && <AppSplash onDone={() => setSplashDone(true)} />}
      {!isNativeApp && <Navbar />}
      <main style={{ overflowX: 'hidden' }}>
        {isNativeApp ? <AppRoutes /> : <WebsiteRoutes />}
      </main>
      {!isNativeApp && <Footer />}
      <PushPrompt user={user} />
      <SuspensionNotice />
      {splashDone && <UpdatePrompt />}
    </>
  )
}

export default function App() {
  return (
    <ThemeProvider>
      <AuthProvider>
        <BrowserRouter>
          <AppInner />
        </BrowserRouter>
      </AuthProvider>
    </ThemeProvider>
  )
}
