const { z } = require("zod");
const { wikiApi, HEADERS } = require("./wikiApi");

module.exports = (server) => {
  server.tool(
    "fetch_wiki_images",
      "View images from a Fandom wiki, from one page or the whole wiki.",
      {
        wiki: z.string().default("stealanegg"),
        page: z.string().optional().describe("Page title; omit for all wiki images"),
        limit: z.number().int().min(1).max(8).default(4),
        cursor: z.string().optional().describe("next_cursor from the last call"),
      },
    async ({ wiki = "stealanegg", page, limit = 4, cursor }) => {
      try {
        const params = {
          action: "query",
          prop: "imageinfo",
          iiprop: "url|mime",
          iiurlwidth: "800",
          ...(page
            ? { generator: "images", titles: page, redirects: "1", gimlimit: String(limit) }
            : { generator: "allimages", gailimit: String(limit) }),
          ...(cursor ? JSON.parse(cursor) : {}),
        };
        const data = await wikiApi(wiki, params);
        const content = [];

        for (const file of data.query?.pages ?? []) {
          const info = file.imageinfo?.[0];
          if (!info?.mime?.startsWith("image/")) continue;
          content.push({ type: "text", text: `${file.title}\n${info.url}` });
          try {
            const res = await fetch(info.thumburl || info.url, {
              headers: HEADERS,
              signal: AbortSignal.timeout(15000),
            });
            const mimeType = res.headers.get("content-type")?.split(";")[0];
            if (!res.ok || !/^image\/(png|jpeg|gif|webp)$/.test(mimeType)) {
              throw new Error(`HTTP ${res.status}, type ${mimeType}`);
            }
            const bytes = Buffer.from(await res.arrayBuffer());
            if (bytes.length > 1_000_000) throw new Error("image too large");
            content.push({ type: "image", data: bytes.toString("base64"), mimeType });
          } catch (err) {
            content.push({ type: "text", text: `Could not load: ${err.message}` });
          }
        }

        if (!content.length) content.push({ type: "text", text: "No images in this batch." });
        if (data.continue) {
          content.push({ type: "text", text: `next_cursor: ${JSON.stringify(data.continue)}` });
        }
        return { content };
      } catch (err) {
        return { isError: true, content: [{ type: "text", text: err.message }] };
      }
    }
  );
}
