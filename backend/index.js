const PORT = 8787;
const M3U_URL = "https://iptv-org.github.io/iptv/countries/br.m3u";
const PROXY_BASE = `http://127.0.0.1:${PORT}/proxy?url=`;
let POBRE = process.env.SINAL_PLAY_POBRE_URL ?? "https://www.pobreflixtv.gold";
const POBRE_TLDS = ["gold", "social", "singles", "uno", "ink", "bike", "one", "site", "cx", "tv", "cc", "to"];
let pobreResolvedAt = 0;

function extractPobreBase(html) {
  const m = html.match(/https:\/\/www\.pobreflixtv\.([a-z]+)\//);
  return m ? `https://www.pobreflixtv.${m[1]}` : null;
}

async function resolvePobre() {
  if (Date.now() - pobreResolvedAt < 30 * 60 * 1000) return POBRE;
  const candidates = [POBRE, ...POBRE_TLDS.map(t => `https://www.pobreflixtv.${t}`)];
  const seen = new Set();
  for (const base of candidates) {
    if (seen.has(base)) continue;
    seen.add(base);
    try {
      const r = await fetch(base + "/filmes/", { headers: { "User-Agent": "Mozilla/5.0" }, signal: AbortSignal.timeout(8000) });
      if (!r.ok) continue;
      const html = await r.text();
      const detected = extractPobreBase(html);
      if (detected) { POBRE = detected; pobreResolvedAt = Date.now(); return POBRE; }
    } catch (_) {}
  }
  pobreResolvedAt = Date.now();
  return POBRE;
}


function enc(s) { return encodeURIComponent(s); }

async function fetchUpstream(url, extraHeaders = {}) {
  return fetch(url, { headers: { "User-Agent": "Mozilla/5.0", "Referer": POBRE + "/", ...extraHeaders } });
}

function isPlaylist(ct, url) {
  return (ct && (ct.includes("mpegurl") || ct.includes("m3u"))) ||
    url.endsWith(".m3u8") || url.endsWith(".m3u");
}

const AD_HOST = /(^|\.)((doubleclick|googlesyndication|googleadservices|adservice|popads|popcash|propellerads|adsterra|taboola|outbrain|onclick|adnxs|criteo|bet365|1xbet|casino)\.|(ads?\.|ad[sv]?\.|track\.|popup\.|pop\.))/i;
function isPrivateHost(hostname) {
  const h = hostname.toLowerCase();
  if (h === "localhost" || h.endsWith(".localhost")) return true;
  // IPv4
  const m = h.match(/^(\\d{1,3})\\.(\\d{1,3})\\.(\\d{1,3})\\.(\\d{1,3})$/);
  if (m) {
    const [a, b] = [parseInt(m[1], 10), parseInt(m[2], 10)];
    if (a === 127) return true;
    if (a === 10) return true;
    if (a === 172 && b >= 16 && b <= 31) return true;
    if (a === 192 && b === 168) return true;
    if (a === 169 && b === 254) return true;
    if (a === 0) return true;
  }
  return false;
}
function isAllowedTarget(raw) {
  try {
    const u = new URL(raw);
    if (u.protocol !== "http:" && u.protocol !== "https:") return false;
    if (isPrivateHost(u.hostname)) return false;
    return true;
  } catch {
    return false;
  }
}

// Cache do M3U (todos os canais) por 10 minutos.
let cachedM3uText = null;
let cachedM3uOriginal = null;
let cachedM3uAt = 0;
const M3U_CACHE_TTL = 10 * 60 * 1000;

// Status de verificacao dos canais (url -> 'online'|'offline'|'unknown').
let channelStatus = {};
let channelStatusAt = 0;
const STATUS_TTL = 10 * 60 * 1000;
let statusRunning = false;

async function checkStream(url) {
  // Tenta HEAD primeiro.
  try {
    const c = new AbortController();
    const t = setTimeout(() => c.abort(), 4000);
    const r = await fetch(url, { method: 'HEAD', headers: { 'User-Agent': 'Mozilla/5.0' }, signal: c.signal });
    clearTimeout(t);
    const ok = r.ok || r.status === 206;
    try { r.body && r.body.cancel(); } catch (_) {}
    if (ok) return true;
    if (r.status !== 405 && r.status !== 403 && r.status !== 400) {
      try { r.body && r.body.cancel(); } catch (_) {}
      return false;
    }
  } catch (_) {}
  // Fallback: GET com Range pequeno.
  try {
    const c = new AbortController();
    const t = setTimeout(() => c.abort(), 5000);
    const r = await fetch(url, { headers: { 'User-Agent': 'Mozilla/5.0', 'Range': 'bytes=0-512' }, signal: c.signal });
    clearTimeout(t);
    const ok = r.ok || r.status === 206;
    try { r.body && r.body.cancel(); } catch (_) {}
    return ok;
  } catch (_) {
    return false;
  }
}

async function checkStreamStatus(url) {
  // Verificacao conservadora: so marca offline em falhas definitivas.
  // Timeouts/ambiguidades viram 'unknown' para nao eliminar canais que funcionam.
  // HEAD
  try {
    const c = new AbortController();
    const t = setTimeout(() => c.abort(), 5000);
    const r = await fetch(url, { method: 'HEAD', headers: { 'User-Agent': 'Mozilla/5.0' }, signal: c.signal, redirect: 'follow' });
    clearTimeout(t);
    const st = r.status;
    try { r.body && r.body.cancel(); } catch (_) {}
    if (r.ok || st === 206) return 'online';
    if (st === 404 || st === 410) return 'offline';
    if (st === 405 || st === 403 || st === 400) {
      // ambiguo: tenta GET
    } else if (st >= 500) {
      return 'unknown';
    }
  } catch (e) {
    const msg = String(e);
    if (msg.includes('ECONNREFUSED') || msg.includes('ENOTFOUND') || msg.includes('getaddrinfo') || msg.includes('EAI_AGAIN')) {
      return 'offline';
    }
    return 'unknown';
  }
  // GET com Range pequeno
  try {
    const c = new AbortController();
    const t = setTimeout(() => c.abort(), 5000);
    const r = await fetch(url, { headers: { 'User-Agent': 'Mozilla/5.0', 'Range': 'bytes=0-512' }, signal: c.signal, redirect: 'follow' });
    clearTimeout(t);
    const st = r.status;
    try { r.body && r.body.cancel(); } catch (_) {}
    if (r.ok || st === 206) return 'online';
    if (st === 404 || st === 410) return 'offline';
    return 'unknown';
  } catch (e) {
    const msg = String(e);
    if (msg.includes('ECONNREFUSED') || msg.includes('ENOTFOUND') || msg.includes('getaddrinfo') || msg.includes('EAI_AGAIN')) {
      return 'offline';
    }
    return 'unknown';
  }
}

async function verifyChannels(entries) {
  if (statusRunning) return;
  statusRunning = true;
  try {
    const status = {};
    const batchSize = 20;
    for (let i = 0; i < entries.length; i += batchSize) {
      const batch = entries.slice(i, i + batchSize);
      await Promise.all(batch.map(async (e) => {
        status[e.url] = await checkStreamStatus(e.url);
      }));
    }
    channelStatus = status;
    channelStatusAt = Date.now();
  } finally {
    statusRunning = false;
  }
}

function parseM3uEntries(text) {
  const lines = text.split(/\r?\n/);
  const entries = [];
  let currentInfo = null;
  for (const line of lines) {
    const t = line.trim();
    if (!t) continue;
    if (t.startsWith('#EXTM3U')) continue;
    if (t.startsWith('#')) {
      if (t.startsWith('#EXTINF')) currentInfo = line;
      continue;
    }
    if (currentInfo) {
      entries.push({ info: currentInfo, url: t });
      currentInfo = null;
    } else {
      entries.push({ info: null, url: t });
    }
  }
  return entries;
}

function rewriteAllM3u(text) {
  const base = new URL(M3U_URL);
  const out = text.split(/\r?\n/).map((line) => {
    const t = line.trim();
    if (!t || t.startsWith('#')) {
      if (t.includes('URI="')) {
        return t.replace(/URI="([^"]+)"/g, (_, uri) => {
          const abs = new URL(uri, base).toString();
          return `URI="${PROXY_BASE}${enc(abs)}"`;
        });
      }
      return line;
    }
    const abs = new URL(t, base).toString();
    return `${PROXY_BASE}${enc(abs)}`;
  }).join('\n');
  return out;
}

async function buildFilteredM3u(text) {
  const base = new URL(M3U_URL);
  const entries = parseM3uEntries(text);
  const working = [];
  const batchSize = 50;
  for (let i = 0; i < entries.length; i += batchSize) {
    const batch = entries.slice(i, i + batchSize);
    const results = await Promise.all(batch.map(async (e) => {
      const ok = await checkStream(e.url);
      return ok ? e : null;
    }));
    for (const r of results) if (r) working.push(r);
  }
  const outLines = ['#EXTM3U'];
  for (const e of working) {
    if (e.info) {
      const infoLine = e.info.includes('URI="')
        ? e.info.replace(/URI="([^"]+)"/g, (_, uri) => {
            const abs = new URL(uri, base).toString();
            return `URI="${PROXY_BASE}${enc(abs)}"`;
          })
        : e.info;
      outLines.push(infoLine);
    }
    const abs = new URL(e.url, base).toString();
    outLines.push(`${PROXY_BASE}${enc(abs)}`);
  }
  const out = outLines.join('\n');
  cachedM3uText = out;
  cachedM3uAt = Date.now();
  return out;
}

async function handleM3u() {
  const url = new URL(req.url);
  const force = url.searchParams.get("refresh") === "1";
  const now = Date.now();
  if (!force && cachedM3uText && (now - cachedM3uAt) < M3U_CACHE_TTL) {
    // Dispara verificacao se status estiver velho, usando texto original cacheado.
    if (cachedM3uOriginal && !statusRunning && (now - channelStatusAt) > STATUS_TTL) {
      verifyChannels(parseM3uEntries(cachedM3uOriginal)).catch(() => {});
    }
    return new Response(cachedM3uText, {
      headers: { 'Content-Type': 'application/vnd.apple.mpegurl', 'Access-Control-Allow-Origin': '*' },
    });
  }
  const res = await fetchUpstream(M3U_URL);
  const text = await res.text();
  const out = rewriteAllM3u(text);
  cachedM3uText = out;
  cachedM3uOriginal = text;
  cachedM3uAt = Date.now();
  // Verifica canais em background (nao remove da lista; apenas status).
  const entries = parseM3uEntries(text);
  if (!statusRunning && (Date.now() - channelStatusAt) > STATUS_TTL) {
    verifyChannels(entries).catch(() => {});
  }
  return new Response(out, {
    headers: { 'Content-Type': 'application/vnd.apple.mpegurl', 'Access-Control-Allow-Origin': '*' },
  });
}

async function handleProxy(req) {
  const url = new URL(req.url);
  const target = url.searchParams.get("url");
  if (!target) return new Response("missing url", { status: 400 });
  if (!isAllowedTarget(target)) return new Response("invalid url", { status: 400, headers: { "Access-Control-Allow-Origin": "*" } });
  if (isAdUrl(target)) return new Response("", { status: 204, headers: { "Access-Control-Allow-Origin": "*" } });
  const res = await fetchUpstream(target);
  const ct = res.headers.get("content-type") || "";
  if (isPlaylist(ct, target)) {
    const text = await res.text();
    const base = new URL(target);
    const out = text.split(/\r?\n/).map((line) => {
      const t = line.trim();
      if (!t || t.startsWith("#")) {
        if (t.includes('URI="')) {
          return t.replace(/URI="([^"]+)"/g, (_, uri) => {
            const abs = new URL(uri, base).toString();
            return `URI="${PROXY_BASE}${enc(abs)}"`;
          });
        }
        return line;
      }
      const abs = new URL(t, base).toString();
      return `${PROXY_BASE}${enc(abs)}`;
    }).join("\n");
    return new Response(out, {
      headers: { "Content-Type": "application/vnd.apple.mpegurl", "Access-Control-Allow-Origin": "*" },
    });
  }
  const headers = {
    "Content-Type": ct || "video/mp2t",
    "Access-Control-Allow-Origin": "*",
    "Accept-Ranges": res.headers.get("accept-ranges") || "bytes",
  };
  const cr = res.headers.get("content-range");
  if (cr) headers["Content-Range"] = cr;
  const cl = res.headers.get("content-length");
  if (cl) headers["Content-Length"] = cl;
  return new Response(res.body, {
    status: res.status,
    headers,
  });
}

function parseItems(html) {
  const items = [];
  const seen = new Set();
  const re = /href="(https:\/\/www\.pobreflixtv\.(?:[a-z]+)\/(?:filmes|series)\/online\/[^"]+)"[^>]*>[\s\S]*?<img[^>]*src="([^"]+)"[^>]*alt="Assistir ([^"]+)"/g;
  let m;
  while ((m = re.exec(html)) !== null) {
    const url = m[1];
    const poster = m[2];
    const title = m[3].replace(/^Assistir\s*/i, "").trim();
    const idMatch = url.match(/-(\d+)\/?$/);
    const id = idMatch ? idMatch[1] : url;
    if (seen.has(id)) continue;
    seen.add(id);
    items.push({ id, title, url, poster });
  }
  return items;
}

async function scrapeList(path) {
  await resolvePobre();
  let res;
  try {
    res = await fetchUpstream(POBRE + path);
    if (!res.ok) throw new Error(res.status);
  } catch (_) {
    pobreResolvedAt = 0;
    await resolvePobre();
    res = await fetchUpstream(POBRE + path);
  }
  const html = await res.text();
  const detected = extractPobreBase(html);
  if (detected && detected !== POBRE) { POBRE = detected; pobreResolvedAt = Date.now(); }
  return parseItems(html);
}

async function handleExtractVideo(req) {
  const url = new URL(req.url);
  const embedUrl = url.searchParams.get("url");
  if (!embedUrl) return new Response("missing url", { status: 400 });
  if (!embedUrl.includes("mxdrop")) {
    return new Response(JSON.stringify({ directUrl: null, reason: "no compatible server" }), {
      headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" },
    });
  }
  try {
    const res = await fetch(embedUrl, { headers: { "User-Agent": "Mozilla/5.0", "Referer": POBRE + "/" } });
    const cookie = res.headers.get("set-cookie") || "";
    const html = await res.text();
    const m = html.match(/<script>\s*MDCore\.ref.*?eval\(function.*?<\/script>/s);
    if (!m) {
      return new Response(JSON.stringify({ directUrl: null, reason: "no compatible server" }), { headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" } });
    }
    const script = m[0];
    // Extrai a URL direta por regex, sem executar codigo remoto.
    let wurl = null;
    const urlMatch = script.match(/https?:\/\/[^"'\s]+\.(?:mp4|m3u8|webm|mkv)(?:\?[^"'\s]*)?/i);
    if (urlMatch) wurl = urlMatch[0];
    if (!wurl) {
      const wurlMatch = script.match(/wurl\s*[:=]\s*["']([^"']+)["']/i);
      if (wurlMatch) wurl = wurlMatch[1];
    }
    if (!wurl) {
      return new Response(JSON.stringify({ directUrl: null, reason: "extraction failed" }), { headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" } });
    }
    if (wurl.startsWith("//")) wurl = "https:" + wurl;
    try {
      const t = await fetch(wurl, { method: "HEAD", headers: { "User-Agent": "Mozilla/5.0", "Referer": embedUrl, "Cookie": cookie } });
      if (!t.ok) {
        return new Response(JSON.stringify({ directUrl: null }), { headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" } });
      }
    } catch (_) {
      return new Response(JSON.stringify({ directUrl: null }), { headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" } });
    }
    return new Response(JSON.stringify({ directUrl: wurl }), {
      headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" },
    });
  } catch (e) {
    return new Response(JSON.stringify({ directUrl: null, error: String(e) }), {
      headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" },
    });
  }
}

async function handleVideoProxy(req) {
  const url = new URL(req.url);
  const target = url.searchParams.get("url");
  if (!target) return new Response("missing url", { status: 400 });
  if (!isAllowedTarget(target)) return new Response("invalid url", { status: 400, headers: { "Access-Control-Allow-Origin": "*" } });
  if (isAdUrl(target)) return new Response("", { status: 204, headers: { "Access-Control-Allow-Origin": "*" } });
  const idMatch = target.match(/\/([a-z0-9]+)\.mp4/i);
  const id = idMatch ? idMatch[1] : null;
  let cookie = "";
  let referer = POBRE + "/";
  if (id) {
    referer = `https://mxdrop.click/e/${id}`;
    try {
      const er = await fetch(referer, { headers: { "User-Agent": "Mozilla/5.0", "Referer": POBRE + "/" } });
      cookie = er.headers.get("set-cookie") || "";
      await er.text();
    } catch (_) {}
  }
  const range = req.headers.get("range");
  const fetchHeaders = { "User-Agent": "Mozilla/5.0", "Referer": referer, "Cookie": cookie };
  if (range) fetchHeaders["Range"] = range;
  let res;
  try {
    res = await fetch(target, { headers: fetchHeaders });
  } catch (e) {
    return new Response("upstream fetch failed: " + String(e), { status: 502, headers: { "Access-Control-Allow-Origin": "*" } });
  }
  if (!res.ok && res.status !== 206) {
    const txt = await res.text().catch(() => "");
    return new Response(txt || ("upstream status " + res.status), { status: res.status, headers: { "Access-Control-Allow-Origin": "*" } });
  }
  const ct = res.headers.get("content-type") || "video/mp4";
  const headers = {
    "Content-Type": ct,
    "Access-Control-Allow-Origin": "*",
    "Accept-Ranges": res.headers.get("accept-ranges") || "bytes",
  };
  const cr = res.headers.get("content-range");
  if (cr) headers["Content-Range"] = cr;
  const cl = res.headers.get("content-length");
  if (cl) headers["Content-Length"] = cl;
  // Stream do body para começar a reprodução imediatamente (evita ERR_EMPTY_RESPONSE por latência/bufferização).
  return new Response(res.body, {
    status: res.status,
    headers,
  });
}

async function handlePlayerData(req) {
  const url = new URL(req.url);
  const id = url.searchParams.get("id");
  if (!id) return new Response("missing id", { status: 400 });
  await resolvePobre();
  const res = await fetch(`${POBRE}/index.php?app=videobox&module=video&controller=view&do=playerData&id=${id}`, {
    headers: { "User-Agent": "Mozilla/5.0", "Referer": `${POBRE}/`, "X-Requested-With": "XMLHttpRequest" },
  });
  const text = await res.text();
  return new Response(text, {
    status: res.status,
    headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" },
  });
}

async function handleSearch(req) {
  const url = new URL(req.url);
  const q = (url.searchParams.get("q") || "").trim();
  const type = url.searchParams.get("type") || "todos";
  const genre = url.searchParams.get("genre") || "";
  const year = url.searchParams.get("year") || "";
  const page = url.searchParams.get("page") || "1";
  if (!q) {
    return new Response(JSON.stringify([]), { headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" } });
  }
  await resolvePobre();
  const params = new URLSearchParams();
  params.set("q", q);
  params.set("type", type);
  if (genre) params.set("genre", genre);
  if (year) params.set("year", year);
  params.set("page", page);
  const ajaxUrl = `${POBRE}/index.php?app=videobox&module=video&controller=index&do=buscarContent&${params.toString()}`;
  try {
    const res = await fetch(ajaxUrl, { headers: { "User-Agent": "Mozilla/5.0", "Referer": POBRE + "/", "X-Requested-With": "XMLHttpRequest" } });
    const data = await res.json();
    const html = (data && data.html) ? data.html : "";
    const items = parseItems(html);
    return new Response(JSON.stringify(items), { headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" } });
  } catch (e) {
    return new Response(JSON.stringify({ error: String(e) }), { status: 500, headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" } });
  }
}

async function handleSeriesDetail(req) {
  const url = new URL(req.url);
  const seriesUrl = url.searchParams.get("url");
  if (!seriesUrl) return new Response("missing url", { status: 400 });
  const season = url.searchParams.get("season") || "1";
  const audio = url.searchParams.get("audio") || "Dublado";
  const fetchUrl = seriesUrl + (seriesUrl.includes("?") ? "&" : "?") + `season=${encodeURIComponent(season)}&audio=${encodeURIComponent(audio)}`;
  try {
    const res = await fetchUpstream(fetchUrl);
    const html = await res.text();
    const titleMatch = html.match(/<h1[^>]*class="type"[^>]*>([\s\S]*?)<\/h1>/) || html.match(/<h1[^>]*>([\s\S]*?)<\/h1>/);
    const title = titleMatch ? titleMatch[1].replace(/<[^>]+>/g, "").trim() : "";
    const posterMatch = html.match(/vbItemImage[\s\S]*?<img[^>]*src="([^"]+)"/);
    const poster = posterMatch ? posterMatch[1] : null;
    const synMatch = html.match(/class="sinopse-text"[^>]*>([\s\S]*?)<\/p>/);
    const synopsis = synMatch ? synMatch[1].replace(/<[^>]+>/g, "").trim() : "";
    const seasons = [];
    const seen = new Set();
    const seasonRe = /data-season="(\d+)" data-for-audio="(Dublado|Legendado)"/g;
    let m;
    while ((m = seasonRe.exec(html)) !== null) {
      if (m[2] === audio && !seen.has(m[1])) {
        seen.add(m[1]);
        seasons.push(parseInt(m[1], 10));
      }
    }
    seasons.sort((a, b) => a - b);
    const episodes = [];
    const epRe = /vbEpisodeCard" data-role="episode" data-title="([^"]*)" data-number="([^"]*)"[\s\S]*?href="(https:\/\/www\.pobreflixtv\.(?:[a-z]+)\/episodios\/online\/[^"\"]+)"/g;
    while ((m = epRe.exec(html)) !== null) {
      const epUrl = m[3];
      const idMatch = epUrl.match(/-(\d+)\/?$/);
      episodes.push({ title: m[1], number: m[2], url: epUrl, id: idMatch ? idMatch[1] : epUrl });
    }
    const body = JSON.stringify({ title, poster, synopsis, seasons, episodes, currentSeason: parseInt(season, 10), currentAudio: audio });
    return new Response(body, { headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" } });
  } catch (e) {
    return new Response(JSON.stringify({ error: String(e) }), { status: 500, headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" } });
  }
}

const server = Bun.serve({
  port: PORT,
  idleTimeout: 120,
  async fetch(req) {
    const url = new URL(req.url);
    if (req.method === "OPTIONS") {
      return new Response(null, { headers: { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Methods": "*", "Access-Control-Allow-Headers": "*" } });
    }
    if (url.pathname === "/m3u") {
      try { return await handleM3u(); }
      catch (e) { console.error('m3u error', e); return new Response('m3u error: ' + String(e), { status: 500, headers: { 'Access-Control-Allow-Origin': '*' } }); }
    }
    if (url.pathname === "/channelStatus") {
      return new Response(JSON.stringify(channelStatus), { headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' } });
    }
    if (url.pathname === "/proxy") return handleProxy(req);
    if (url.pathname === "/movies") {
      const page = parseInt(url.searchParams.get("page") || "1", 10);
      const path = page > 1 ? `/filmes/page/${page}/` : "/filmes/";
      const items = await scrapeList(path);
      return new Response(JSON.stringify(items), { headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" } });
    }
    if (url.pathname === "/series") {
      const page = parseInt(url.searchParams.get("page") || "1", 10);
      const path = page > 1 ? `/series/page/${page}/` : "/series/";
      const items = await scrapeList(path);
      return new Response(JSON.stringify(items), { headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" } });
    }
    if (url.pathname === "/search") return handleSearch(req);
    if (url.pathname === "/seriesDetail") return handleSeriesDetail(req);
    if (url.pathname === "/playerData") return handlePlayerData(req);
    if (url.pathname === "/extractVideo") return handleExtractVideo(req);
    if (url.pathname === "/videoProxy") {
      try { return await handleVideoProxy(req); }
      catch (e) { return new Response("proxy error: " + String(e), { status: 502, headers: { "Access-Control-Allow-Origin": "*" } }); }
    }
    return new Response("not found", { status: 404 });
  },
});
console.log(`backend listening on http://127.0.0.1:${PORT}`);