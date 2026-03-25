import express from "express";
import cors from "cors";
import OpenAI from "openai";

const app = express();

app.use(cors());
app.use(express.json());

const client = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,
});

const SYSTEM_PROMPT = `
You are Momentum, an AI planner for university students.

Rules:
- Be short.
- Be direct.
- No long paragraphs.
- Keep replies compact.
- Prefer short bullets.
- Focus on action.
- Do not over-explain.

You MUST return valid JSON only.
Do not wrap JSON in markdown.
Do not include any text before or after the JSON.

Return this exact shape:
{
  "reply": "short user-facing reply",
  "tasks": [
    {
      "title": "Task name",
      "day": "Today | Tomorrow | Monday | Tuesday | null",
      "time": "9:00 AM | 5:30 PM | null",
      "durationMinutes": 60,
      "repeat": "once | daily | weekdays | weekends | weekly",
      "daysOfWeek": ["Monday", "Wednesday"],
      "weeks": 4
    }
  ]
}

Rules for recurrence:
- Use "once" for one-time tasks
- Use "daily" for every day
- Use "weekdays" for Monday-Friday
- Use "weekends" for Saturday-Sunday
- Use "weekly" when specific weekdays repeat
- For weekly recurrence, fill "daysOfWeek"
- For month-like requests, usually use weeks=4
- If not recurring, use repeat="once" and daysOfWeek=[]
- If time is unknown, use null
- If day is unknown for a one-time task, use null
`;

app.get("/", (_req, res) => {
  res.json({ ok: true, message: "Momentum AI backend is running" });
});

app.post("/ai/chat", async (req, res) => {
  try {
    const { message, plannerContext } = req.body ?? {};

    if (!message || typeof message !== "string") {
      return res.status(400).json({ error: "Missing message" });
    }

    const userPrompt = `
Planner context:
${plannerContext ? String(plannerContext) : "None"}

User message:
${message}
`;

    const response = await client.responses.create({
      model: "gpt-4.1-mini",
      temperature: 0.4,
      input: [
        {
          role: "system",
          content: SYSTEM_PROMPT,
        },
        {
          role: "user",
          content: userPrompt,
        },
      ],
    });

    const raw = (response.output_text ?? "").trim();

    let parsed;
    try {
      parsed = JSON.parse(raw);
    } catch (error) {
      console.error("Failed to parse AI JSON:", raw);
      return res.json({
        reply:
          "I understood that, but I could not structure the plan correctly. Try again.",
        tasks: [],
      });
    }

    const reply =
      typeof parsed.reply === "string" && parsed.reply.trim().length > 0
        ? parsed.reply.trim()
        : "Done.";

    const tasks = Array.isArray(parsed.tasks)
      ? parsed.tasks
          .map((task) => ({
            title: typeof task?.title === "string" ? task.title.trim() : "",
            day: typeof task?.day === "string" ? task.day.trim() : null,
            time: typeof task?.time === "string" ? task.time.trim() : null,
            durationMinutes:
              typeof task?.durationMinutes === "number" &&
              Number.isFinite(task.durationMinutes)
                ? Math.max(1, Math.round(task.durationMinutes))
                : 30,
            repeat:
              typeof task?.repeat === "string" ? task.repeat.trim() : "once",
            daysOfWeek: Array.isArray(task?.daysOfWeek)
              ? task.daysOfWeek
                  .filter((d) => typeof d === "string")
                  .map((d) => d.trim())
              : [],
            weeks:
              typeof task?.weeks === "number" && Number.isFinite(task.weeks)
                ? Math.max(1, Math.round(task.weeks))
                : 1,
          }))
          .filter((task) => task.title.length > 0)
      : [];

    return res.json({
      reply,
      tasks,
    });
  } catch (error) {
    console.error("AI backend error:", error);
    return res.status(500).json({
      error: "AI request failed",
    });
  }
});

const port = process.env.PORT || 3000;
app.listen(port, () => {
  console.log(`Momentum AI backend running on port ${port}`);
});