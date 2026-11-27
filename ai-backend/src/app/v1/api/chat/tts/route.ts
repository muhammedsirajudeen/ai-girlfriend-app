import { NextRequest, NextResponse } from "next/server";
import getUserGivenAccessToken from "@/helper/userHelper";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import Payment from "@/models/Payment";

const TTS_COST = 2;

// ElevenLabs Voice IDs
// Community library Malayalam voices added to user's account:
const PRIMARY_FEMALE_VOICE = process.env.ELEVENLABS_FEMALE_VOICE_ID || "OVkoEbwxsYHiSRMFV9t3"; // Samitha (Malayalam)
const PRIMARY_MALE_VOICE = process.env.ELEVENLABS_MALE_VOICE_ID || "Eclv6jJwMbGUhEki9Bro"; // Manikandan (Malayalam)

// Premade fallback voices (allowed on ElevenLabs free tier without 402 error)
const FALLBACK_FEMALE_VOICE = "EXAVITQu4vr4xnSDxMaL"; // Sarah
const FALLBACK_MALE_VOICE = "pNInz6obpgDQGcFmaJgB"; // Adam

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

class TTSError extends Error {
    status: number;
    constructor(message: string, status: number) {
        super(message);
        this.status = status;
        this.name = "TTSError";
    }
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
                similarity_boost: 0.75,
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
    const apiKey = process.env.ELEVENLABS_API_KEY;
    if (!apiKey) {
        return NextResponse.json(
            { message: "ElevenLabs API key is not configured on server" },
            { status: 500 }
        );
    }

    const user = await getUserGivenAccessToken(req);
    if (!user) {
        return NextResponse.json({ message: "Unauthorized" }, { status: 401 });
    }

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
    const isMale = (characterName || "").trim().toLowerCase() === "arjun";
    const primaryVoiceId = isMale ? PRIMARY_MALE_VOICE : PRIMARY_FEMALE_VOICE;
    const fallbackVoiceId = isMale ? FALLBACK_MALE_VOICE : FALLBACK_FEMALE_VOICE;

    let audioBuffer: Buffer;
    try {
        audioBuffer = await fetchElevenLabsTTS(textToSpeak, primaryVoiceId, apiKey);
    } catch (err: unknown) {
        const status = err instanceof TTSError ? err.status : undefined;
        const errMsg = err instanceof Error ? err.message : String(err);
        if (status === 402 || status === 404 || primaryVoiceId !== fallbackVoiceId) {
            console.warn(
                `Primary voice ${primaryVoiceId} failed (status: ${status}), falling back to ${fallbackVoiceId}`
            );
            try {
                audioBuffer = await fetchElevenLabsTTS(textToSpeak, fallbackVoiceId, apiKey);
            } catch (fallbackErr: unknown) {
                const fallbackMsg = fallbackErr instanceof Error ? fallbackErr.message : String(fallbackErr);
                console.error("Fallback TTS also failed:", fallbackMsg);
                return NextResponse.json(
                    { message: "Failed to generate audio voice message" },
                    { status: 502 }
                );
            }
        } else {
            console.error("TTS generation error:", errMsg);
            return NextResponse.json(
                { message: "Failed to generate audio voice message" },
                { status: 502 }
            );
        }
    }

    // Deduct 1.5 credits
    user.creditBalance = Number(Math.max(0, (user.creditBalance || 0) - TTS_COST).toFixed(2));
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
