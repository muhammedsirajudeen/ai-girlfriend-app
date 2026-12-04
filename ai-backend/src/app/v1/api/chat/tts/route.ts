import { NextRequest, NextResponse } from "next/server";
import getUserGivenAccessToken from "@/helper/userHelper";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import Payment from "@/models/Payment";
import { GoogleGenerativeAI } from "@google/generative-ai";
import { deductCredits, expireCreditsIfNeeded } from "@/helper/credit-helper";

const TTS_COST = 4;
const genAI = new GoogleGenerativeAI(process.env.GEMINI_KEY as string);
const transliterationCache = new Map<string, string>();

// ElevenLabs Voice IDs (community library Malayalam voices or premade fallbacks)
const ELEVENLABS_PRIMARY_FEMALE_VOICE = process.env.ELEVENLABS_FEMALE_VOICE_ID || "OVkoEbwxsYHiSRMFV9t3"; // Samitha (Malayalam)
const ELEVENLABS_PRIMARY_MALE_VOICE = process.env.ELEVENLABS_MALE_VOICE_ID || "Eclv6jJwMbGUhEki9Bro"; // Manikandan (Malayalam)
const ELEVENLABS_FALLBACK_FEMALE_VOICE = "EXAVITQu4vr4xnSDxMaL"; // Sarah
const ELEVENLABS_FALLBACK_MALE_VOICE = "pNInz6obpgDQGcFmaJgB"; // Adam

const GEMINI_TTS_MODELS = [
    "gemini-3.1-flash-tts-preview",
    "gemini-3.8-flash-tts",
    "gemini-2.5-flash-preview-tts",
];

function cleanTextForSpeech(raw: string): string {
    const cleaned = raw
        .replace(/\*+[^*]*\*+/g, "") // remove text between asterisks like *smiles*
        .replace(/\*+/g, "")
        .replace(/https?:\/\/\S+/g, "")
        .replace(/[\u{1F600}-\u{1F64F}\u{1F300}-\u{1F5FF}\u{1F680}-\u{1F6FF}\u{1F700}-\u{1F77F}\u{1F780}-\u{1F7FF}\u{1F800}-\u{1F8FF}\u{1F900}-\u{1F9FF}\u{1FA00}-\u{1FA6F}\u{1FA70}-\u{1FAFF}\u{2600}-\u{26FF}\u{2700}-\u{27BF}]/gu, "")
        .replace(/\s+/g, " ")
        .trim();

    return cleaned.length > 0 ? cleaned : raw.trim();
}

function hasMalayalamScript(text: string): boolean {
    return /[\u0D00-\u0D7F]/.test(text);
}

async function transliterateManglishToMalayalam(text: string): Promise<string> {
    if (hasMalayalamScript(text)) {
        return text;
    }

    if (transliterationCache.has(text)) {
        return transliterationCache.get(text)!;
    }

    try {
        const prompt = `Transliterate the following Manglish text (spoken Malayalam written phonetically in English/Latin script) into accurate, natural conversational Malayalam script (മലയാളം ലിപി).
Rules:
1. Output ONLY the Malayalam script (മലയാളം ലിപി).
2. Do NOT output any English text, explanations, or quotes.
3. Preserve punctuation marks (?, !, .).
4. Accurately capture colloquial Malayalam spoken naturally in Kerala (e.g. mwoluse -> മോളൂസേ, pinne -> പിന്നെ, entha -> എന്താ, cheyyunne -> ചെയ്യുന്നേ, chaya -> ചായ, kudicho -> കുടിച്ചോ).

Manglish: ${text}`;

        const geminiModel = genAI.getGenerativeModel({ model: "gemini-3.8-flash" });
        const result = await geminiModel.generateContent(prompt);
        const transliterated = result.response.text().trim();

        if (transliterated && hasMalayalamScript(transliterated)) {
            if (transliterationCache.size > 500) {
                transliterationCache.clear();
            }
            transliterationCache.set(text, transliterated);
            return transliterated;
        }
    } catch (err) {
        console.warn("⚠️ Failed to transliterate Manglish to Malayalam script, falling back to original text:", err);
    }

    return text;
}

class TTSError extends Error {
    status: number;
    constructor(message: string, status: number) {
        super(message);
        this.status = status;
        this.name = "TTSError";
    }
}

/**
 * Converts raw 16-bit linear PCM audio into a standard RIFF WAV buffer
 * universally playable across Android (ExoPlayer/MediaPlayer) and iOS (AVPlayer).
 */
function pcmToWav(pcmBuffer: Buffer, sampleRate = 24000, numChannels = 1, bitsPerSample = 16): Buffer {
    const dataSize = pcmBuffer.length;
    const chunkSize = 36 + dataSize;
    const byteRate = sampleRate * numChannels * (bitsPerSample / 8);
    const blockAlign = numChannels * (bitsPerSample / 8);

    const header = Buffer.alloc(44);
    header.write("RIFF", 0);
    header.writeUInt32LE(chunkSize, 4);
    header.write("WAVE", 8);
    header.write("fmt ", 12);
    header.writeUInt32LE(16, 16); // Subchunk1Size (16 for PCM)
    header.writeUInt16LE(1, 20);  // AudioFormat (1 for PCM)
    header.writeUInt16LE(numChannels, 22);
    header.writeUInt32LE(sampleRate, 24);
    header.writeUInt32LE(byteRate, 28);
    header.writeUInt16LE(blockAlign, 32);
    header.writeUInt16LE(bitsPerSample, 34);
    header.write("data", 36);
    header.writeUInt32LE(dataSize, 40);

    return Buffer.concat([header, pcmBuffer]);
}

/**
 * Maps character name to appropriate Gemini voice with native Kerala accent
 */
function getGeminiVoiceForCharacter(characterName: string | undefined): string {
    const name = (characterName || "").trim().toLowerCase();
    if (name === "arjun") {
        return "Puck"; // Warm, gentle native Kerala Malayalam male voice
    }
    if (name === "keerthi") {
        return "Kore"; // Gentle, soothing Malayalam female voice
    }
    if (name === "anjali") {
        return "Fenrir"; // Bright, pleasant Malayalam female voice
    }
    return "Aoede"; // Warm, affectionate native Kerala Malayalam female voice (Maya / default)
}

/**
 * Generates spoken Malayalam audio using Gemini's native Speech/TTS models.
 * Yields authentic Kerala accents and correct retroflex consonants.
 */
async function fetchGeminiTTS(text: string, voiceName: string, apiKey: string): Promise<Buffer> {
    let lastError: Error | null = null;

    for (const model of GEMINI_TTS_MODELS) {
        try {
            const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${apiKey}`;
            const response = await fetch(url, {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({
                    contents: [{ parts: [{ text }] }],
                    generationConfig: {
                        responseModalities: ["AUDIO"],
                        speechConfig: {
                            voiceConfig: {
                                prebuiltVoiceConfig: { voiceName },
                            },
                        },
                    },
                }),
            });

            if (!response.ok) {
                const errorText = await response.text();
                throw new TTSError(`Gemini TTS error (${model}): ${response.status} - ${errorText}`, response.status);
            }

            const data = await response.json();
            const pcmBase64 = data.candidates?.[0]?.content?.parts?.[0]?.inlineData?.data;
            if (!pcmBase64) {
                const finish = data.candidates?.[0]?.finishReason;
                throw new Error(`Gemini TTS returned no audio data (model: ${model}, finishReason: ${finish})`);
            }

            const pcmBuffer = Buffer.from(pcmBase64, "base64");
            return pcmToWav(pcmBuffer);
        } catch (err) {
            console.warn(`⚠️ Gemini TTS model ${model} failed, trying next:`, err instanceof Error ? err.message : String(err));
            lastError = err instanceof Error ? err : new Error(String(err));
        }
    }

    throw lastError || new Error("All Gemini TTS models failed");
}

async function fetchElevenLabsTTS(text: string, voiceId: string, apiKey: string): Promise<Buffer> {
    const url = `https://api.elevenlabs.io/v1/text-to-speech/${voiceId}`;
    const response = await fetch(url, {
        method: "POST",
        headers: {
            "xi-api-key": apiKey,
            "Content-Type": "application/json",
            Accept: "audio/mpeg",
        },
        body: JSON.stringify({
            text,
            model_id: "eleven_multilingual_v2",
            voice_settings: {
                stability: 0.5,
                similarity_boost: 0.8,
                use_speaker_boost: true,
            },
        }),
    });

    if (!response.ok) {
        const errorText = await response.text();
        throw new TTSError(`ElevenLabs error: ${response.status} - ${errorText}`, response.status);
    }

    const arrayBuffer = await response.arrayBuffer();
    return Buffer.from(arrayBuffer);
}

async function ttsHandler(req: NextRequest) {
    const geminiKey = process.env.GEMINI_KEY;
    const elevenLabsKey = process.env.ELEVENLABS_API_KEY;

    if (!geminiKey && !elevenLabsKey) {
        return NextResponse.json(
            { message: "TTS API keys are not configured on server" },
            { status: 500 }
        );
    }

    const user = await getUserGivenAccessToken(req);
    if (!user) {
        return NextResponse.json({ message: "Unauthorized" }, { status: 401 });
    }

    await expireCreditsIfNeeded(user);

    if (!user.creditBalance || user.creditBalance < TTS_COST) {
        return NextResponse.json(
            {
                message: `Insufficient credits to play voice message. You need ${TTS_COST} credits. Current balance: ${user.creditBalance ?? 0}`,
                creditBalance: user.creditBalance ?? 0,
                requiredCredits: TTS_COST,
            },
            { status: 402 }
        );
    }

    const body = await req.json();
    const { text, characterName, characterId } = body;

    if (!text || typeof text !== "string" || text.trim().length === 0) {
        return NextResponse.json({ message: "Text is required" }, { status: 400 });
    }

    const textToSpeak = cleanTextForSpeech(text);
    // Transliterate Manglish (Latin characters) into natural Malayalam script (മലയാളം ലിപി)
    // so speech synthesis pronounces with an authentic, native Kerala Malayalam accent
    const speechText = await transliterateManglishToMalayalam(textToSpeak);

    let audioBuffer: Buffer | null = null;

    // Primary: Gemini TTS generates authentic Kerala Malayalam speech
    if (geminiKey) {
        try {
            const geminiVoice = getGeminiVoiceForCharacter(characterName);
            audioBuffer = await fetchGeminiTTS(speechText, geminiVoice, geminiKey);
        } catch (geminiErr) {
            console.warn("⚠️ Primary Gemini TTS failed, checking fallback:", geminiErr);
        }
    }

    // Secondary fallback: ElevenLabs if Gemini TTS failed or is unavailable
    if (!audioBuffer && elevenLabsKey) {
        const isMale = (characterName || "").trim().toLowerCase() === "arjun";
        const primaryVoiceId = isMale ? ELEVENLABS_PRIMARY_MALE_VOICE : ELEVENLABS_PRIMARY_FEMALE_VOICE;
        const fallbackVoiceId = isMale ? ELEVENLABS_FALLBACK_MALE_VOICE : ELEVENLABS_FALLBACK_FEMALE_VOICE;

        try {
            audioBuffer = await fetchElevenLabsTTS(speechText, primaryVoiceId, elevenLabsKey);
        } catch (err: unknown) {
            const status = err instanceof TTSError ? err.status : undefined;
            if (status === 402 || status === 404 || primaryVoiceId !== fallbackVoiceId) {
                console.warn(
                    `ElevenLabs voice ${primaryVoiceId} failed (status: ${status}), trying fallback ${fallbackVoiceId}`
                );
                try {
                    audioBuffer = await fetchElevenLabsTTS(speechText, fallbackVoiceId, elevenLabsKey);
                } catch (fallbackErr: unknown) {
                    console.error("ElevenLabs fallback TTS also failed:", fallbackErr);
                }
            }
        }
    }

    if (!audioBuffer) {
        return NextResponse.json(
            { message: "Failed to generate audio voice message" },
            { status: 502 }
        );
    }

    // Deduct TTS credits (consumes expiring recharge credits first)
    deductCredits(user, TTS_COST);
    await user.save();

    // Record audit entry in payment history
    await Payment.create({
        userId: user._id,
        username: user.username,
        productId: "tts_voice_message",
        amount: 0,
        currency: "INR",
        status: "confirmed",
        credits: -TTS_COST,
        metadata: {
            type: "voice_message",
            characterId: characterId || null,
            characterName: characterName || null,
            textSnippet: text.substring(0, 60),
            timestamp: new Date(),
        },
    }).catch((auditErr) =>
        console.warn("Failed to create TTS payment audit record:", auditErr)
    );

    return NextResponse.json(
        {
            success: true,
            audioBase64: audioBuffer.toString("base64"),
            creditBalance: user.creditBalance,
            cost: TTS_COST,
        },
        { status: 200 }
    );
}

export const POST = withLoggingAndErrorHandling(ttsHandler);
