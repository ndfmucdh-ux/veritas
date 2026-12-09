import { useEffect, useState } from "react";
import { base44 } from "@/api/base44Client";
import { aiLangName } from "@/lib/aiLanguage";

// Verses written in English are translated once per language and remembered on the device.
export default function useLocalizedVerses(verses, lang, cacheId) {
  const [localized, setLocalized] = useState(verses);

  useEffect(() => {
    if (lang === "en") { setLocalized(verses); return; }
    const key = `veritas_verses_${cacheId}_${lang}`;
    try {
      const hit = JSON.parse(localStorage.getItem(key) || "null");
      if (Array.isArray(hit) && hit.length === verses.length) { setLocalized(hit); return; }
    } catch { /* ignore */ }
    setLocalized(verses.map(v => ({ ...v, text: "…" })));
    let alive = true;
    base44.integrations.Core.InvokeLLM({
      prompt: `Translate these Bible verses into ${aiLangName(lang)} using a standard ${aiLangName(lang)} Bible wording (not a literal machine translation). Translate the book name in "ref" and the one-word "theme" too, keeping chapter and verse numbers.\n${JSON.stringify(verses.map(({ ref, text, theme }) => ({ ref, text, theme })))}`,
      response_json_schema: {
        type: "object",
        properties: { verses: { type: "array", items: { type: "object", properties: { ref: { type: "string" }, text: { type: "string" }, theme: { type: "string" } } } } },
      },
    }).then((res) => {
      if (!alive) return;
      const out = res?.verses;
      if (Array.isArray(out) && out.length === verses.length) {
        const merged = verses.map((v, i) => ({ ...v, ref: out[i].ref || v.ref, text: out[i].text || v.text, theme: out[i].theme || v.theme, enRef: v.ref }));
        localStorage.setItem(key, JSON.stringify(merged));
        setLocalized(merged);
      } else setLocalized(verses);
    }).catch(() => alive && setLocalized(verses));
    return () => { alive = false; };
  }, [lang, cacheId, verses]);

  return localized;
}