// One place that tells every AI-generated text which language to write in (app language: en, es, fr, pt, de).
export const AI_LANG_NAME = { en: "English", es: "Spanish", fr: "French", pt: "Portuguese", de: "German" };

export const aiLangName = (lang) => AI_LANG_NAME[lang] || "English";

// Instruction to put at the start of any prompt. Book names and verse wording follow the same language.
export const aiLangInstruction = (lang) =>
  `Respond entirely in ${aiLangName(lang)}, including titles, reflections, prayers, themes and Bible book names. Quote Scripture in a standard ${aiLangName(lang)} Bible wording.`;