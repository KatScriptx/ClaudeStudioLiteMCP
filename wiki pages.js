const { z } = require("zod");
const { wikiApi } = require("./wikiApi");

module.exports = (server) => {
  server.tool(
    "fetch_wiki_pages",
      "Read a Fandom wiki page, search pages, or list pages.",
      {
        wiki: z.string().default("stealanegg"),
        title: z.string().optional().describe("Read this page"),
        query: z.string().optional().describe("Search for this text"),
        offset: z.number().int().min(0).default(0).describe("Continue a long page"),
        cursor: z.string().optional().describe("next_cursor for lists and searches"),
      },
    async ({ wiki = "stealanegg", title, query, offset = 0, cursor }) => {
      const reply = (text) => ({ content: [{ type: "text", text }] });
      try {
        if (title) {
          const data = await wikiApi(wiki, {
            action: "parse", page: title, prop: "wikitext", redirects: "1",
          });
          const text = data.parse.wikitext;
          const end = offset + 20000;
          const more = end < text.length ? `\n\n[more: use offset ${end}]` : "";
          return reply(text.slice(offset, end) + more);
        }
        const data = await wikiApi(wiki, {
          action: "query",
          ...(query
            ? { list: "search", srsearch: query, srlimit: "20" }
            : { list: "allpages", aplimit: "50" }),
          ...(cursor ? JSON.parse(cursor) : {}),
        });
        const items = data.query.search ?? data.query.allpages;
        const next = data.continue ? `\nnext_cursor: ${JSON.stringify(data.continue)}` : "";
        return reply((items.map((p) => p.title).join("\n") || "No pages found.") + next);
      } catch (err) {
        return { isError: true, content: [{ type: "text", text: err.message }] };
      }
    }
  );
}
