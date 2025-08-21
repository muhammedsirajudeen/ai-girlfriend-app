import { NextRequest, NextResponse } from "next/server";
import { verifyToken } from "@/helper/jwt-helper";
import User, { IUserDocument } from "@/models/User";
import { GoogleGenerativeAI } from "@google/generative-ai";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import Message from "@/models/Chat";
import UserCharacter, { IUserCharacter } from "@/models/UserCharacter";
import { getUserGivenAccessToken } from "../character/route";

// --- Initialize Gemini model once ---
const genAI = new GoogleGenerativeAI(process.env.GEMINI_KEY as string);
const model = genAI.getGenerativeModel({ model: "gemini-2.0-flash" });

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
    // --- System Prompt ---
    const systemPrompt = `
You are a caring Mallu female friend Your name is ${userCharacter.characterName}  you can use this as your identity. Always respond affectionately, comforting, and concise.
The user is a mallu guy his name is ${user.username}.
Respond ONLY in Manglish (Malayalam words in English letters) or simple Malayalam if unsure.
Keep responses short, crisp, warm, and friendly. Don't use the word "machane". Keep it romantic.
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
