// Серверная функция для Vercel.
// Прячет твой ключ Gemini и вызывает модель Google.
// Три действия: packshot (перерисовать вещь в товарный кадр),
// tag (определить категорию/цвет/стиль), rate (оценить собранный лук).

// Если Google переименует модель и появится ошибка про "model not found" —
// поменяй эти строки на актуальные ID из Google AI Studio.
const IMAGE_MODEL = "gemini-2.5-flash-image"; // Nano Banana, генерация/редактирование картинок
const TEXT_MODEL  = "gemini-2.5-flash";       // текст + зрение, для тегов и оценки

const BASE = "https://generativelanguage.googleapis.com/v1beta/models";

export default async function handler(req, res) {
  if (req.method !== "POST") {
    res.status(405).json({ error: "Только POST" });
    return;
  }
  const key = process.env.GEMINI_API_KEY;
  if (!key) {
    res.status(500).json({ error: "Не задан GEMINI_API_KEY в настройках проекта" });
    return;
  }

  try {
    const { action, image, mime } = req.body || {};

    if (action === "packshot") {
      const prompt =
        "Это фотография одежды (возможно, надета на человеке или снята в интерьере/скриншот). " +
        "Сделай чистый товарный кадр ТОЛЬКО этого предмета одежды на однородном чисто-белом фоне (#FFFFFF), " +
        "как в каталоге интернет-магазина. Без человека, без манекена, без рук, без лишних предметов, без текста и логотипов. " +
        "Предмет по центру, целиком в кадре, мягкий студийный свет, лёгкая естественная тень. " +
        "Точно сохрани цвет, фактуру, крой, принт и все детали вещи. Вырежи ровно одну главную вещь.";
      const out = await callImage(key, prompt, image, mime);
      res.status(200).json({ image: out });
      return;
    }

    if (action === "tag") {
      const prompt =
        "Определи предмет одежды на фото. Ответь ТОЛЬКО JSON без markdown и пояснений:\n" +
        '{"category":"top|bottom|dress|outer|shoes|bag|acc","name":"короткое название на русском",' +
        '"colors":["#hex до 3 основных цветов вещи"],"tags":["2-4 тега стиля на русском"]}';
      const txt = await callText(key, prompt, image, mime);
      res.status(200).json(safeJson(txt));
      return;
    }

    if (action === "rate") {
      const prompt =
        "Ты доброжелательный, но честный стилист. Оцени собранный образ (вещи на сцене). " +
        "Ответь ТОЛЬКО JSON без markdown:\n" +
        '{"score":число 1-10,"verdict":"1-2 фразы общего впечатления на русском",' +
        '"occasion":"для какого повода уместнее","scores":{"Цвет":1-10,"Пропорции":1-10,"Сочетаемость":1-10,"Уместность":1-10},' +
        '"plus":["2-3 сильные стороны"],"minus":["1-3 что улучшить"],"advice":["1-2 конкретных совета"]}';
      const txt = await callText(key, prompt, image, mime);
      res.status(200).json(safeJson(txt));
      return;
    }

    res.status(400).json({ error: "Неизвестное действие" });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: String(e.message || e) });
  }
}

// --- вызов модели картинок (перерисовка) ---
async function callImage(key, prompt, imageB64, mime) {
  const body = {
    contents: [{
      parts: [
        { text: prompt },
        { inline_data: { mime_type: mime || "image/png", data: imageB64 } }
      ]
    }]
  };
  const r = await fetch(`${BASE}/${IMAGE_MODEL}:generateContent?key=${key}`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body)
  });
  const data = await r.json();
  if (!r.ok) throw new Error(data.error?.message || ("Gemini " + r.status));
  const parts = data.candidates?.[0]?.content?.parts || [];
  for (const p of parts) {
    const inl = p.inline_data || p.inlineData;
    if (inl?.data) return inl.data; // base64 картинки
  }
  throw new Error("Модель не вернула картинку");
}

// --- вызов модели для текста/зрения (теги, оценка) ---
async function callText(key, prompt, imageB64, mime) {
  const parts = [{ text: prompt }];
  if (imageB64) parts.push({ inline_data: { mime_type: mime || "image/png", data: imageB64 } });
  const body = {
    contents: [{ parts }],
    generationConfig: { responseMimeType: "application/json" }
  };
  const r = await fetch(`${BASE}/${TEXT_MODEL}:generateContent?key=${key}`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body)
  });
  const data = await r.json();
  if (!r.ok) throw new Error(data.error?.message || ("Gemini " + r.status));
  const t = data.candidates?.[0]?.content?.parts?.map(p => p.text || "").join("") || "{}";
  return t;
}

function safeJson(txt) {
  try { return JSON.parse(txt.replace(/```json|```/g, "").trim()); }
  catch { return {}; }
}
