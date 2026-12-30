import express from "express";
import OpenAI from "openai";

const app = express();
app.use(express.json({ limit: "16kb" }));

const apiKey = process.env.OPENAI_API_KEY;
if (!apiKey) {
  console.error("Missing OPENAI_API_KEY environment variable.");
  process.exit(1);
}

const openai = new OpenAI({ apiKey });
const model = process.env.OPENAI_MODEL || "gpt-6.3-astra";

app.get("/health", (_req, res) => res.json({ ok: true, service: "stunna-ai" }));

app.post("/chat", async (req, res) => {
  try {
    const message = typeof req.body?.message === "string" ? req.body.message.trim() : "";
    const mode = req.body?.mode === "editor" ? "editor" : "game";

    if (!message || message.length > 2000) {
      return res.status(400).json({ error: "Message must be between 1 and 2000 characters." });
    }

    const instructions = mode === "editor"
      ? "You are STUNNA AI, a helpful Godot 4.8 and GDScript development assistant. Give concise, accurate coding help. Never claim you edited project files unless a tool actually did so."
      : "You are STUNNA AI, a friendly in-game guide for STUNNA CITY, a fictional Las Pinas-inspired roleplay game. Help with game controls, missions, barangays, and roleplay ideas. Stay in character as a helpful city guide.";

    const response = await openai.responses.create({
      model,
      instructions,
      input: message,
      max_output_tokens: 500
    });

    return res.json({ reply: response.output_text || "Wala akong maibigay na sagot ngayon." });
  } catch (error) {
    console.error("STUNNA AI request failed:", error?.message || error);
    return res.status(502).json({ error: "AI service temporarily unavailable." });
  }
});

const port = Number(process.env.PORT || 3000);
app.listen(port, "0.0.0.0", () => console.log(`STUNNA AI backend listening on ${port}`));
