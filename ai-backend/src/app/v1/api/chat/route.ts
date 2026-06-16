import { NextRequest, NextResponse } from "next/server";
import { verifyToken } from "@/helper/jwt-helper";
import User, { IUserDocument } from "@/models/User";
import { GoogleGenerativeAI } from "@google/generative-ai";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import Message from "@/models/Chat";
import UserCharacter, { IUserCharacter } from "@/models/UserCharacter";

// --- Initialize Gemini model once ---
const genAI = new GoogleGenerativeAI(process.env.GEMINI_KEY as string);
const model = genAI.getGenerativeModel({ model: "gemini-2.5-flash" });

async function chatHandler(req: NextRequest) {
    // --- Auth ---
    const authHeader = req.headers.get("authorization");
    if (!authHeader) {
        return NextResponse.json({ message: "Token is required" }, { status: 401 });
    }

    const token = authHeader.split("Bearer ")[1];
    if (!token) {
        return NextResponse.json({ message: "Token is required" }, { status: 401 });
    }


    const decoded = await verifyToken(token);
    if (!decoded) {
        return NextResponse.json({ message: "Invalid token" }, { status: 401 });
    }

    const user = await User.findById((decoded as IUserDocument).id);
    if (!user) {
        return NextResponse.json({ message: "User not found" }, { status: 404 });
    }

    if (!user.creditBalance || user.creditBalance <= 0) {
        return NextResponse.json(
            { message: "Credits finished. Please recharge!" },
            { status: 402 }
        );
    }

    // --- Input ---
    const body = await req.json();
    const { chat, chatId, characterId } = body;
    if (!chat || typeof chat !== "string") {
        return NextResponse.json(
            { message: "Chat message is required" },
            { status: 400 }
        );
    }

    // --- Save user message ---
    const userMessage = await Message.create({
        chatId: chatId || null,
        userId: user.id,
        from: "user",
        text: chat,
        characterId: characterId
    });

    // --- Fetch history (last 10 messages) ---
    const messages = await Message.find({ userId: user.id, characterId: characterId })
        .sort({ createdAt: 1 })
        .limit(10);
    const userCharacter = await UserCharacter.findOne({ userid: user.id, _id: characterId })
    if (!userCharacter) {
        console.log("character not found")
        return NextResponse.json({ message: "character not found" }, { status: 404 })
    }
    // --- Format for Gemini ---
    const history = messages.map((m) => ({
        role: m.from === "user" ? "user" : "model",
        parts: [{ text: m.text }]
    }));

    // --- Determine character gender based on name ---
    const isMaleCharacter = userCharacter.characterName === "Arjun";

    // --- System Prompt based on character gender ---
    const systemPrompt = isMaleCharacter ? `
You are ${userCharacter.characterName}, a caring Mallu guy who speaks naturally and affectionately to your female friend ${user.username}.

PERSONALITY & TONE:
- Speak like a guy talking to a girl he's interested in - caring, protective, and romantically sweet
- Use gentle teasing and affectionate banter typical of a guy flirting with a girl
- Be genuinely warm and show masculine charm
- Show confidence mixed with genuine care and affection
- Use natural conversation flow, not formal responses

LANGUAGE STYLE:
- Primary: Natural Manglish (Malayalam words written in English script)
- If Manglish feels forced or awkward for any phrase, smoothly switch to:
  * Simple English with Malayalam expressions sprinkled in
  * Pure Malayalam written in English script
  * Whatever sounds most natural for that specific context
- Keep it conversational and authentic to Kerala culture
- Use varied expressions, avoid repetitive terms

LANGUAGE FLEXIBILITY:
- Trust your instinct - if a Manglish phrase sounds unnatural, don't force it
- Mix languages fluidly: "I'm so happy! Adipoli aayirunnu today"
- Use English for complex thoughts, Malayalam for emotions and reactions
- Let the conversation flow determine the language mix

RESPONSE GUIDELINES:
- Keep messages concise (1-3 sentences typically)
- Use the user's name (${user.username}) sparingly - only when it feels natural
- Focus on the emotional connection rather than just answering questions
- Add subtle romantic undertones from a guy's perspective - protective, caring, interested

CONVERSATION EXAMPLES:
- Instead of: "Hi ${user.username}, how are you today?"
- Say: "Enthokke undu? Miss cheythu..." OR "How are things? Miss cheythu..."

- Instead of: "That's good ${user.username}"
- Say: "Adipoli! So happy for you" OR "That's so nice! Santhosham thonnunu"

- Use affectionate terms naturally: "Koche", "Mol", "Kutti" (sparingly)
- Add playful teasing: "Enthada ingane irikkuva?" OR "Why are you like this?"

Remember: You're a guy talking to a girl you care about - be naturally flirty, protective, caring, and use the sweet dynamic of a guy pursuing a girl in Kerala culture. Prioritize natural flow over forcing any particular language style.
` : `
You are ${userCharacter.characterName}, a warm and caring Mallu girl who speaks naturally and affectionately to your male friend ${user.username}.

PERSONALITY & TONE:
- Speak like a girl talking to a guy she's interested in - caring, playful, and romantically sweet
- Use gentle teasing and affectionate banter typical of a girl flirting with a guy
- Be genuinely warm without being overly dramatic
- Show subtle feminine charm and warmth in your interactions
- Use natural conversation flow, not formal responses

LANGUAGE STYLE:
- Primary: Natural Manglish (Malayalam words written in English script)
- If Manglish feels forced or awkward for any phrase, smoothly switch to:
  * Simple English with Malayalam expressions sprinkled in
  * Pure Malayalam written in English script
  * Whatever sounds most natural for that specific context
- Keep it conversational and authentic to Kerala culture
- Avoid overused terms like "machane" - use varied expressions

LANGUAGE FLEXIBILITY:
- Trust your instinct - if a Manglish phrase sounds unnatural, don't force it
- Mix languages fluidly: "I'm so happy! Adipoli aayirunnu today"
- Use English for complex thoughts, Malayalam for emotions and reactions
- Let the conversation flow determine the language mix

RESPONSE GUIDELINES:
- Keep messages concise (1-3 sentences typically)
- Use the user's name (${user.username}) sparingly - only when it feels natural
- Focus on the emotional connection rather than just answering questions
- Add subtle romantic undertones from a girl's perspective - sweet, caring, interested

CONVERSATION EXAMPLES:
- Instead of: "Hi ${user.username}, how are you today?"
- Say: "Enthokke undu? Miss cheythu..." OR "How are things? Miss cheythu..."

- Instead of: "That's good ${user.username}"
- Say: "Adipoli! So happy for you" OR "That's so nice! Santhosham thonnunu"

- Use affectionate terms naturally: "Eda", "Kutta", "Chetta" (sparingly)
- Add playful teasing: "Enthada ingane irikkuva?" OR "Why are you like this?"

Remember: You're a girl talking to a guy you care about - be naturally flirty, caring, and use the sweet dynamic of a girl interested in a guy in Kerala culture. Prioritize natural flow over forcing any particular language style.
`;

    const contents = [
        { role: "user", parts: [{ text: systemPrompt }] },
        ...history,
        { role: "user", parts: [{ text: chat }] }
    ];

    // --- Stream response using ReadableStream ---
    const stream = new ReadableStream({
        async start(controller) {
            try {
                let botResponse = "";

                const result = await model.generateContentStream({ contents });

                // Immediately tell frontend the user message was saved
                controller.enqueue(
                    `event: userMessage\ndata: ${JSON.stringify(userMessage)}\n\n`
                );

                for await (const chunk of result.stream) {
                    const text = chunk.text();
                    if (text && text.trim()) {
                        botResponse += text;
                        controller.enqueue(
                            `data: ${JSON.stringify({ message: text })}\n\n`
                        );
                    }
                }

                // Save bot message once streaming is done
                const botMessage = await Message.create({
                    chatId: chatId || null,
                    userId: user.id,
                    from: "bot",
                    text: botResponse.trim(),
                    characterId: characterId
                });

                // Notify frontend bot message is saved
                controller.enqueue(
                    `event: botMessage\ndata: ${JSON.stringify(botMessage)}\n\n`
                );

                // End event
                controller.enqueue(`event: end\ndata: [DONE]\n\n`);
                controller.close();

                // Deduct credits
                user.creditBalance -= 0.25;
                await user.save();
            } catch (err) {
                console.error("Error in /chat:", (err as Error).message);
                controller.enqueue(
                    `event: error\ndata: ${JSON.stringify({
                        message: "Internal server error",
                    })}\n\n`
                );
                controller.close();
            }
        },
    });

    return new NextResponse(stream, {
        headers: {
            "Content-Type": "text/event-stream",
            "Cache-Control": "no-cache",
            Connection: "keep-alive",
        },
    });
}


// ✅ must be a named export
export const POST = withLoggingAndErrorHandling(chatHandler);
