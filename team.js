// Team coding: Opus leads and can hand single tasks to Gemini
const { z } = require("zod");

const reply = (text) => ({ content: [{ type: "text", text }] });

module.exports = (server) => {
  server.tool("ask_gemini",
    "Team coding: give Gemini ONE task, such as a UI design. Use only when the user asks for Gemini or the team, " +
    "or for UI design work where it saves credit. Gemini can't see the game or notes, so put everything it needs in context. " +
    "First read the note Team with read_note (if it exists), and afterwards add what changed with write_note. " +
    "Check Gemini's code before sending it to the game.",
    { task: z.string().max(4000), context: z.string().max(20000).optional() },
    async ({ task, context }) => {
      const key = process.env.GEMINI_API_KEY;
      if (!key) return reply("Set GEMINI_API_KEY in Render first");
      const model = process.env.GEMINI_MODEL || "gemini-3.8-flash";
      try {
        const res = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`, {
          method: "POST",
          headers: { "Content-Type": "application/json", "x-goog-api-key": key },
          body: JSON.stringify({
            systemInstruction: { parts: [{ text: "You help build a Roblox game. Do only the task given. Write Luau and keep the answer short. Your work is reviewed by another model before it runs." }] },
            contents: [{ role: "user", parts: [{ text: context ? `${task}\n\nContext:\n${context}` : task }] }],
          }),
          signal: AbortSignal.timeout(90000),
        });
        if (!res.ok) return reply(res.status === 429 ? "Gemini's free limit is used up for now" : `Gemini returned ${res.status}`);
        const data = await res.json();
        const text = (data.candidates?.[0]?.content?.parts || []).filter((p) => !p.thought).map((p) => p.text || "").join("");
        return reply(text || "Gemini sent nothing back");
      } catch (e) {
        return reply("Couldn't reach Gemini: " + e.message);
      }
    });
};
