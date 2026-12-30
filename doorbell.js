// Doorbell: hands plugin messages to a sleeping Claude chat, by commenting on the pull request it watches.
// Render settings: INBOX_PR (like name/repo#1, keep that repo private) and INBOX_TOKEN (can only write comments there)
const PR = /^([\w.-]+)\/([\w.-]+)#(\d+)$/.exec((process.env.INBOX_PR || "").trim());
const TOKEN = (process.env.INBOX_TOKEN || "").trim();

exports.ready = Boolean(PR && TOKEN);

exports.ring = async (text) => {
  // "@name" would notify a real person on GitHub
  const safe = text.replace(/@(?=\w)/g, "@\u200b");
  const res = await fetch(`https://api.github.com/repos/${PR[1]}/${PR[2]}/issues/${PR[3]}/comments`, {
    method: "POST",
    headers: { Authorization: `Bearer ${TOKEN}`, Accept: "application/vnd.github+json", "User-Agent": "claude-lite", "Content-Type": "application/json" },
    body: JSON.stringify({ body: `**From the RuStudio plugin**\n\n${safe}\n\n---\nAnswer with send_reply, so it shows in the plugin.` }),
    signal: AbortSignal.timeout(15000),
  });
  if (res.ok) return;
  throw new Error({ 401: "INBOX_TOKEN is wrong or expired", 403: "INBOX_TOKEN can't write comments there", 404: "INBOX_PR is wrong, or INBOX_TOKEN can't see it" }[res.status] || `GitHub returned ${res.status}`);
};
