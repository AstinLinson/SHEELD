#ifndef WEB_DASHBOARD_H
#define WEB_DASHBOARD_H

#include <Arduino.h>

// Full offline HTML dashboard stored in flash (PROGMEM)
// Served at http://192.168.4.1 when connected to SHEELD_Device WiFi AP
const char DASHBOARD_HTML[] PROGMEM = R"rawhtml(
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8"/>
<meta name="viewport" content="width=device-width,initial-scale=1.0"/>
<title>SHEELD | Hidden Camera Detector</title>
<style>
  :root {
    --bg: #0a0c12;
    --surface: #12151f;
    --card: #181c2a;
    --border: rgba(255,255,255,0.07);
    --accent: #4f6ef7;
    --accent-glow: rgba(79,110,247,0.35);
    --safe: #22c55e;
    --safe-glow: rgba(34,197,94,0.3);
    --alert: #ef4444;
    --alert-glow: rgba(239,68,68,0.4);
    --text: #e2e8f0;
    --muted: #64748b;
    --font: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
  }

  *, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }

  body {
    background: var(--bg);
    color: var(--text);
    font-family: var(--font);
    min-height: 100vh;
    display: flex;
    flex-direction: column;
    align-items: center;
  }

  /* ---- HEADER ---- */
  header {
    width: 100%;
    background: var(--surface);
    border-bottom: 1px solid var(--border);
    padding: 16px 24px;
    display: flex;
    align-items: center;
    gap: 12px;
    position: sticky;
    top: 0;
    z-index: 10;
  }

  .logo {
    width: 36px; height: 36px;
    background: var(--accent);
    border-radius: 10px;
    display: flex; align-items: center; justify-content: center;
    font-size: 18px; font-weight: 800; color: #fff;
    box-shadow: 0 0 16px var(--accent-glow);
  }

  .header-title {
    font-size: 20px;
    font-weight: 700;
    letter-spacing: 2px;
    color: #fff;
  }

  .header-sub {
    margin-left: auto;
    font-size: 11px;
    color: var(--muted);
    text-transform: uppercase;
    letter-spacing: 1px;
  }

  /* ---- LAYOUT ---- */
  main {
    width: 100%;
    max-width: 520px;
    padding: 24px 16px;
    display: flex;
    flex-direction: column;
    gap: 16px;
  }

  /* ---- STATUS CARD ---- */
  .status-card {
    background: var(--card);
    border: 1px solid var(--border);
    border-radius: 20px;
    padding: 32px;
    text-align: center;
    position: relative;
    overflow: hidden;
    transition: box-shadow 0.4s ease, border-color 0.4s ease;
  }

  .status-card.safe {
    box-shadow: 0 0 40px rgba(34,197,94,0.15);
    border-color: rgba(34,197,94,0.25);
  }

  .status-card.alert {
    box-shadow: 0 0 60px rgba(239,68,68,0.25);
    border-color: rgba(239,68,68,0.35);
    animation: pulse-border 1.2s ease-in-out infinite;
  }

  @keyframes pulse-border {
    0%,100% { box-shadow: 0 0 40px rgba(239,68,68,0.2); }
    50%      { box-shadow: 0 0 80px rgba(239,68,68,0.5); }
  }

  .status-label {
    font-size: 11px;
    letter-spacing: 3px;
    color: var(--muted);
    text-transform: uppercase;
    margin-bottom: 12px;
  }

  .status-badge {
    font-size: 52px;
    font-weight: 900;
    letter-spacing: 4px;
    text-transform: uppercase;
    transition: color 0.4s, text-shadow 0.4s;
  }

  .status-badge.safe {
    color: var(--safe);
    text-shadow: 0 0 30px var(--safe-glow);
  }

  .status-badge.alert {
    color: var(--alert);
    text-shadow: 0 0 40px var(--alert-glow);
    animation: pulse-text 1.2s ease-in-out infinite;
  }

  @keyframes pulse-text {
    0%,100% { opacity: 1; }
    50%      { opacity: 0.75; }
  }

  /* ---- CONFIDENCE ---- */
  .confidence-section {
    margin-top: 24px;
    text-align: left;
  }

  .conf-header {
    display: flex;
    justify-content: space-between;
    margin-bottom: 8px;
    font-size: 12px;
  }

  .conf-title { color: var(--muted); text-transform: uppercase; letter-spacing: 1px; }
  .conf-value { font-weight: 700; color: var(--text); font-size: 14px; }

  .bar-track {
    width: 100%;
    height: 8px;
    background: rgba(255,255,255,0.08);
    border-radius: 99px;
    overflow: hidden;
  }

  .bar-fill {
    height: 100%;
    border-radius: 99px;
    background: linear-gradient(90deg, var(--safe), var(--accent));
    transition: width 0.6s cubic-bezier(0.4,0,0.2,1), background 0.4s;
    width: 0%;
  }

  .bar-fill.high { background: linear-gradient(90deg, #f59e0b, var(--alert)); }

  /* ---- SENSOR CARDS ---- */
  .grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 12px;
  }

  .sensor-card {
    background: var(--card);
    border: 1px solid var(--border);
    border-radius: 16px;
    padding: 20px;
    display: flex;
    flex-direction: column;
    gap: 4px;
  }

  .sensor-icon { font-size: 22px; margin-bottom: 6px; }
  .sensor-label { font-size: 10px; color: var(--muted); text-transform: uppercase; letter-spacing: 1px; }
  .sensor-value { font-size: 26px; font-weight: 700; color: #fff; }
  .sensor-unit  { font-size: 11px; color: var(--muted); }

  /* ---- SCAN STATE ---- */
  .scan-card {
    background: var(--card);
    border: 1px solid var(--border);
    border-radius: 16px;
    padding: 16px 20px;
    display: flex;
    align-items: center;
    gap: 12px;
  }

  .dot {
    width: 10px; height: 10px;
    border-radius: 50%;
    background: var(--safe);
    box-shadow: 0 0 10px var(--safe-glow);
    animation: blink 1.4s ease-in-out infinite;
  }

  @keyframes blink {
    0%,100% { opacity: 1; }
    50%      { opacity: 0.3; }
  }

  .scan-text { font-size: 13px; color: var(--text); font-weight: 600; }
  .scan-sub  { font-size: 11px; color: var(--muted); margin-left: auto; }

  /* ---- FOOTER ---- */
  footer {
    margin-top: 8px;
    font-size: 10px;
    color: var(--muted);
    text-align: center;
    padding-bottom: 24px;
    letter-spacing: 1px;
  }
</style>
</head>
<body>

<header>
  <div class="logo">S</div>
  <div class="header-title">SHEELD</div>
  <div class="header-sub">Hidden Camera Detector</div>
</header>

<main>

  <!-- Status + Confidence Card -->
  <div class="status-card safe" id="statusCard">
    <div class="status-label">Detection Status</div>
    <div class="status-badge safe" id="statusBadge">SAFE</div>

    <div class="confidence-section">
      <div class="conf-header">
        <span class="conf-title">Confidence Score</span>
        <span class="conf-value" id="confText">0%</span>
      </div>
      <div class="bar-track">
        <div class="bar-fill" id="confBar"></div>
      </div>
    </div>
  </div>

  <!-- RF + Thermal Grid -->
  <div class="grid">
    <div class="sensor-card">
      <div class="sensor-icon">📡</div>
      <div class="sensor-label">RF Signal</div>
      <div class="sensor-value" id="rfVal">---</div>
      <div class="sensor-unit">Analog Units</div>
    </div>
    <div class="sensor-card">
      <div class="sensor-icon">🌡</div>
      <div class="sensor-label">Temperature</div>
      <div class="sensor-value" id="tempVal">---</div>
      <div class="sensor-unit">°C</div>
    </div>
  </div>

  <!-- Scan State -->
  <div class="scan-card">
    <div class="dot" id="dot"></div>
    <div class="scan-text" id="scanText">Scanning...</div>
    <div class="scan-sub" id="lastUpdate">--:--:--</div>
  </div>

</main>

<footer>SHEELD &nbsp;·&nbsp; Offline Mode &nbsp;·&nbsp; 192.168.4.1</footer>

<script>
  function update() {
    fetch('/data')
      .then(r => r.json())
      .then(d => {
        const isAlert = d.status === 'ALERT';
        const pct = Math.round(d.confidence * 100);

        // Status card
        const card  = document.getElementById('statusCard');
        const badge = document.getElementById('statusBadge');
        card.className  = 'status-card ' + (isAlert ? 'alert' : 'safe');
        badge.className = 'status-badge ' + (isAlert ? 'alert' : 'safe');
        badge.textContent = isAlert ? 'ALERT' : 'SAFE';

        // Confidence bar
        const bar = document.getElementById('confBar');
        bar.style.width = pct + '%';
        bar.className   = 'bar-fill' + (pct > 60 ? ' high' : '');
        document.getElementById('confText').textContent = pct + '%';

        // Sensor values
        document.getElementById('rfVal').textContent   = d.rf;
        document.getElementById('tempVal').textContent = d.temp.toFixed(1);

        // Scan state
        document.getElementById('scanText').textContent = d.scan;

        // Timestamp
        const now = new Date();
        document.getElementById('lastUpdate').textContent =
          now.toLocaleTimeString();
      })
      .catch(() => {
        document.getElementById('scanText').textContent = 'Reconnecting...';
      });
  }

  update();
  setInterval(update, 1000);
</script>

</body>
</html>
)rawhtml";

#endif // WEB_DASHBOARD_H
