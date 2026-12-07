import Link from "next/link";
import Image from "next/image";
import { ArrowRight, Compass, MapPinned, Navigation, ShieldCheck } from "lucide-react";

const features = [
  { icon: MapPinned, title: "Know the campus", body: "Explore verified buildings, facilities and walking paths in one clear campus directory." },
  { icon: Navigation, title: "Find your way", body: "Plan a walk between campus destinations as verified route data becomes available." },
  { icon: ShieldCheck, title: "Trust the details", body: "Campus teams review location information and keep corrections visible to the people who need them." },
];

export default function Home() {
  return <main className="public-page">
    <header className="public-nav wrap">
      <Link className="brand" href="/" aria-label="ROVA home"><Image src="/logo.png" alt="" width={42} height={42} priority /><span>ROVA</span></Link>
      <nav aria-label="Main navigation"><Link href="#how-it-works">How it works</Link><Link href="/about">About</Link><Link href="/privacy">Privacy</Link></nav>
      <Link className="button button-primary button-small" href="/admin/sign-in">Admin sign in <ArrowRight size={15} /></Link>
    </header>
    <section className="hero wrap">
      <div className="hero-copy">
        <span className="eyebrow"><Compass size={15} /> CAMPUS WAYFINDING, MADE CLEAR</span>
        <h1>Find your way<br /><em>around campus.</em></h1>
        <p>ROVA helps students, staff and visitors discover campus places and get where they need to go, starting at the University of Ilorin.</p>
        <div className="hero-actions"><Link className="button button-primary" href="/directory">Explore the directory <ArrowRight size={16} /></Link><Link className="button button-quiet" href="#how-it-works">See how ROVA works</Link></div>
        <p className="hero-caption"><span className="status-dot" /> Campus data is being prepared and verified by the ROVA team.</p>
      </div>
      <div className="hero-map" aria-label="Illustration of a campus map">
        <div className="map-topline"><span><span className="map-symbol" /> UNILORIN · MAIN CAMPUS</span><span className="map-scale">SCHEMATIC</span></div>
        <div className="map-canvas">
          <div className="map-land land-one" /><div className="map-land land-two" /><div className="map-road road-one" /><div className="map-road road-two" /><div className="map-road road-three" />
          <span className="map-label label-a">PLACE A</span><span className="map-label label-b">PLACE B</span><span className="map-label label-c">WALKWAY</span>
          <span className="map-pin pin-a"><MapPinned size={17} /></span><span className="map-pin pin-b"><MapPinned size={17} /></span><span className="map-user"><span /></span>
          <div className="map-card"><span className="map-card-icon"><Navigation size={16} /></span><span><strong>Campus, at a glance</strong><small>Verified places will appear here</small></span></div>
        </div>
        <div className="map-legend"><span><i className="legend-place" /> Places</span><span><i className="legend-walk" /> Walkways</span><span>Illustration · no campus coordinates</span></div>
      </div>
    </section>
    <section className="feature-band" id="how-it-works"><div className="wrap"><div className="section-heading"><span className="eyebrow">A BETTER CAMPUS EXPERIENCE</span><h2>One campus. A clearer way through.</h2><p>Useful location information, grounded in campus data that is reviewed and maintained.</p></div>
      <div className="feature-grid">{features.map(({ icon: Icon, title, body }, index) => <article className="feature-card" key={title}><span className="feature-icon"><Icon size={20} /></span><span className="feature-index">0{index + 1}</span><h3>{title}</h3><p>{body}</p></article>)}</div>
    </div></section>
    <section className="public-cta wrap"><div><span className="eyebrow">CAMPUS DATA, KEPT WITH CARE</span><h2>Help make campus easier to navigate.</h2><p>ROVA’s admin workspace lets approved campus teams review locations, handle reports and maintain map data.</p></div><Link className="button button-dark" href="/admin/sign-in">Go to admin workspace <ArrowRight size={16} /></Link></section>
    <footer className="public-footer"><div className="wrap footer-inner"><Link className="brand footer-brand" href="/"><Image src="/logo.png" alt="" width={32} height={32} /><span>ROVA</span></Link><span>Find Your Way · University of Ilorin, Main Campus</span><nav aria-label="Legal"><Link href="/privacy">Privacy</Link><Link href="/terms">Terms</Link><Link href="/accessibility">Accessibility</Link><Link href="/cookies">Cookies</Link><Link href="/acceptable-use">Acceptable use</Link><Link href="/contact">Contact</Link></nav><small>© 2026 ROVA. Campus data is subject to verification.</small></div></footer>
  </main>;
}
