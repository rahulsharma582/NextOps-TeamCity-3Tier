import React from 'react'
import { createRoot } from 'react-dom/client'
import './style.css'

// Empty by default: Nginx proxies same-origin API requests to the backend service.
const api = import.meta.env.VITE_API_BASE_URL || ''
function App() {
 const [status,setStatus]=React.useState('Checking API…')
 React.useEffect(()=>{fetch(api+'/health').then(r=>r.json()).then(d=>setStatus(d.status)).catch(()=>setStatus('API unavailable'))},[])
 return <main className="shell"><header><b className="mark">N</b> NextOps Platform <span className="badge">3-Tier Demo</span></header>
 <section className="hero"><p className="eyebrow">AZURE • TEAMCITY • TERRAFORM</p><h1>Ship reliably.<br/><em>Operate confidently.</em></h1>
 <p className="sub">A three-tier application with a React experience, FastAPI services and PostgreSQL data layer.</p>
 <div className="status">● API status: <strong>{status}</strong></div></section>
 <section className="cards"><article><small>01 / EXPERIENCE</small><h2>React UI</h2><p>Responsive frontend built with Vite.</p></article><article><small>02 / SERVICES</small><h2>FastAPI</h2><p>Python API with health and readiness endpoints.</p></article><article><small>03 / DATA</small><h2>PostgreSQL</h2><p>Relational persistence in a dedicated data tier.</p></article></section>
 <footer>Built for dev → QA → production promotion.</footer></main>
}
createRoot(document.getElementById('root')).render(<App />)
