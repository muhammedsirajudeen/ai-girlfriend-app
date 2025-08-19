// app/api/chat/route.ts
import { NextRequest, NextResponse } from "next/server";
import { verifyToken } from "@/helper/jwt-helper";
import User, { IUserDocument } from "@/models/User";
import { GoogleGenerativeAI } from "@google/generative-ai";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";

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
    const { chat } = body;
    if (!chat || typeof chat !== "string") {
        return NextResponse.json(
            { message: "Chat message is required" },
            { status: 400 }
        );
    }

    // --- Prompt ---
    const prompt = `
You are a caring Mallu female friend. Always respond affectionately, comforting, and concise.
User said: "${chat}" the user is a mallu guy
Respond ONLY in Manglish (Malayalam words in English letters) or simple Malayalam if unsure about a word or sentence
use English User Experience is key.
Keep responses short, crisp, warm, and friendly. No extra formatting or notes. dont use the word machane keep it romantic
  `;

    // --- Stream response using ReadableStream ---
    const stream = new ReadableStream({
        async start(controller) {
            try {
                const result = await model.generateContentStream({
                    contents: [{ role: "user", parts: [{ text: prompt }] }],
                });

                for await (const chunk of result.stream) {
                    const text = chunk.text();
                    if (text && text.trim()) {
                        controller.enqueue(
                            `data: ${JSON.stringify({ message: text })}\n\n`
                        );
                    }
                }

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
