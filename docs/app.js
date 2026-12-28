const DMG_URL = "https://github.com/bhushcodes/MusifyForMAC/releases/download/v1.0.0/MusifyForMAC.dmg";

const tracks = [
  { id: 0, title: "Blinding Lights", artist: "The Weeknd", duration: "3:20", source: "YouTube Music" },
  { id: 1, title: "Starboy", artist: "The Weeknd, Daft Punk", duration: "3:50", source: "Offline FLAC" },
  { id: 2, title: "Midnight City", artist: "M83", duration: "4:03", source: "Spotify Sync" },
  { id: 3, title: "Lofi Chill Radio", artist: "24/7 Live Stream", duration: "LIVE", source: "Internet Radio" }
];

let currentTrackIndex = 0;
let isPlaying = false;
let activeTab = "home";

const themeToggle = document.getElementById("themeToggle");
if (themeToggle) {
  themeToggle.addEventListener("click", () => {
    const html = document.documentElement;
    const next = html.getAttribute("data-theme") === "light" ? "dark" : "light";
    html.setAttribute("data-theme", next);
    themeToggle.textContent = next === "light" ? "DARK MODE" : "LIGHT MODE";
  });
}

function renderSimContent() {
  const container = document.getElementById("simContent");
  if (!container) return;

  if (activeTab === "home") {
    container.innerHTML = `
      <div class="badge-row" style="justify-content:flex-start;margin-bottom:10px;">
        <span class="glass-badge badge-cyan">MUSIFY WORKSTATION</span>
        <span class="glass-badge badge-mint">AVAudioEngine</span>
      </div>
      <h3 style="font-family:'Space Grotesk',sans-serif;font-size:1.35rem;margin-bottom:4px;">Your desktop music studio.</h3>
      <p style="color:var(--text-muted);font-size:0.88rem;">Click any track below to preview the interactive Glassmorphism player.</p>
      <div class="sim-track-list">
        ${tracks.map((t, i) => `
          <div class="sim-track ${i === currentTrackIndex && isPlaying ? "playing" : ""}" data-track="${i}">
            <div>
              <div style="font-weight:700;font-size:0.92rem;">${t.title}</div>
              <div style="color:var(--text-muted);font-size:0.78rem;">${t.artist} • ${t.source}</div>
            </div>
            <div style="display:flex;align-items:center;gap:10px;">
              <span class="glass-badge">${t.duration}</span>
              <span class="glass-btn glass-btn-sm glass-btn-primary">${i === currentTrackIndex && isPlaying ? "Playing" : "Play"}</span>
            </div>
          </div>
        `).join("")}
      </div>
    `;
    container.querySelectorAll(".sim-track").forEach(el => {
      el.addEventListener("click", () => {
        currentTrackIndex = Number(el.dataset.track);
        isPlaying = true;
        updatePlayerBar();
        renderSimContent();
      });
    });
  } else if (activeTab === "sync") {
    container.innerHTML = `
      <span class="glass-badge badge-violet">SPOTIFY & APPLE MUSIC SYNC</span>
      <h3 style="font-family:'Space Grotesk',sans-serif;font-size:1.3rem;margin:10px 0 6px;">Copy & Sync Any Public Playlist</h3>
      <p style="color:var(--text-muted);font-size:0.88rem;margin-bottom:14px;">Paste a Spotify or Apple Music playlist URL in MusifyForMAC to recreate it locally and keep it synced with one click.</p>
      <div style="display:flex;gap:8px;flex-wrap:wrap;">
        <input id="simSyncInput" type="text" value="https://open.spotify.com/playlist/37i9dQZF1DXcBWIGoYBM5M" style="flex:1;min-width:220px;padding:10px 14px;border-radius:12px;border:1px solid var(--glass-border);background:rgba(255,255,255,0.08);color:var(--text);font-family:'JetBrains Mono',monospace;font-size:0.78rem;" />
        <button id="simSyncBtn" class="glass-btn glass-btn-sm glass-btn-mint" type="button">Test Match Preview</button>
      </div>
      <div id="simSyncResult" style="margin-top:12px;font-size:0.85rem;color:var(--cyan);"></div>
    `;
    const btn = document.getElementById("simSyncBtn");
    const res = document.getElementById("simSyncResult");
    btn?.addEventListener("click", () => {
      res.textContent = "✓ Matched 50/50 tracks from Spotify Embed & created 'Today's Top Hits' in MusifyForMAC.";
    });
  } else if (activeTab === "eq") {
    const freqs = ["31Hz", "62Hz", "125Hz", "250Hz", "500Hz", "1kHz", "2kHz", "4kHz", "8kHz", "16kHz"];
    const defaults = [5, 4, 2, -1, -2, 0, 2, 4, 5, 5];
    container.innerHTML = `
      <span class="glass-badge badge-coral">REAL AVAudioUnitEQ</span>
      <h3 style="font-family:'Space Grotesk',sans-serif;font-size:1.3rem;margin:10px 0 6px;">10-Band Parametric Equalizer</h3>
      <p style="color:var(--text-muted);font-size:0.86rem;">Built directly on CoreAudio's AVAudioEngine with 10 presets + custom presets.</p>
      <div class="eq-bars">
        ${freqs.map((f, idx) => `
          <div class="eq-col">
            <input type="range" min="-12" max="12" value="${defaults[idx]}" aria-label="${f}" />
            <span style="font-family:'JetBrains Mono',monospace;font-size:0.68rem;color:var(--text-muted);">${f}</span>
          </div>
        `).join("")}
      </div>
    `;
  }
}

function updatePlayerBar() {
  const track = tracks[currentTrackIndex];
  const titleEl = document.getElementById("simNowTitle");
  const artistEl = document.getElementById("simNowArtist");
  const playBtn = document.getElementById("simPlayBtn");
  if (titleEl) titleEl.textContent = track.title;
  if (artistEl) artistEl.textContent = track.artist;
  if (playBtn) playBtn.textContent = isPlaying ? "⏸ Pause" : "▶ Play";
}

document.querySelectorAll(".sim-tab").forEach(btn => {
  btn.addEventListener("click", () => {
    document.querySelectorAll(".sim-tab").forEach(b => b.classList.remove("active"));
    btn.classList.add("active");
    activeTab = btn.dataset.tab;
    renderSimContent();
  });
});

document.getElementById("simPlayBtn")?.addEventListener("click", () => {
  isPlaying = !isPlaying;
  updatePlayerBar();
  renderSimContent();
});

document.getElementById("simNextBtn")?.addEventListener("click", () => {
  currentTrackIndex = (currentTrackIndex + 1) % tracks.length;
  isPlaying = true;
  updatePlayerBar();
  renderSimContent();
});

document.getElementById("simPrevBtn")?.addEventListener("click", () => {
  currentTrackIndex = (currentTrackIndex - 1 + tracks.length) % tracks.length;
  isPlaying = true;
  updatePlayerBar();
  renderSimContent();
});

renderSimContent();
updatePlayerBar();
