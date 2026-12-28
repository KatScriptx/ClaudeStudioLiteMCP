// Shared helper for Fandom's MediaWiki API (needs Node 18+ for fetch)
const HEADERS = { "User-Agent": "ClaudeStudioLiteMCP/1.0" };

async function wikiApi(wiki, params) {
  if (!/^[a-z0-9-]+$/.test(wiki)) throw new Error("Invalid wiki name");
  const url = new URL(`https://${wiki}.fandom.com/api.php`);
  url.search = new URLSearchParams({ format: "json", formatversion: "2", ...params });
  const res = await fetch(url, { headers: HEADERS, signal: AbortSignal.timeout(15000) });
  if (!res.ok) throw new Error(`Wiki returned HTTP ${res.status}`);
  const data = await res.json();
  if (data.error) throw new Error(data.error.info);
  return data;
}

module.exports = { wikiApi, HEADERS };
