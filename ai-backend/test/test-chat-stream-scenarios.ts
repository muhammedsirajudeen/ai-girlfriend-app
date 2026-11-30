import dotenv from "dotenv";
dotenv.config();

import mongoose from "mongoose";
import User from "../src/models/User";
import UserCharacter from "../src/models/UserCharacter";
import Message from "../src/models/Chat";
import { POST as chatHandler } from "../src/app/v1/api/chat/route";
import { GET as getChatHandler } from "../src/app/v1/api/chat/[slug]/route";
import { generateToken } from "../src/helper/jwt-helper";
import { NextRequest } from "next/server";

const MONGO_URI =
    process.env.MONGODB_URI ||
    "mongodb://root:example@localhost:27018/girlfriend?authSource=admin";

function createMockRequest(
    url: string,
    method: string,
    body?: unknown,
    token?: string
): NextRequest {
    const headers: Record<string, string> = {
        "content-type": "application/json",
    };
    if (token) {
        headers["authorization"] = `Bearer ${token}`;
    }

    return new NextRequest(new URL(url, "http://localhost:3000"), {
        method,
        headers,
        body: body ? JSON.stringify(body) : undefined,
    });
}

async function runChatStreamTests() {
    console.log("🚀 Starting Chat Streaming & Latency Test Suite...\n");

    if (mongoose.connection.readyState === 0) {
        await mongoose.connect(MONGO_URI);
    }
    console.log("Connected to MongoDB successfully.\n");

    const timestamp = Date.now();
    const testEmail = `chat_test_${timestamp}@example.com`;
    const testUsername = `ChatUser_${timestamp.toString().slice(-4)}`;

    let user: any;
    let character: any;
    let token: string;

    try {
        // --- 1. Unauthorized Check ---
        console.log("--- 1. Unauthorized Request Check ---");
        const noAuthReq = createMockRequest("http://localhost:3000/v1/api/chat", "POST", { chat: "hi" });
        const noAuthRes = await chatHandler(noAuthReq);
        if (noAuthRes.status !== 401) {
            throw new Error(`Expected 401 without auth token, got ${noAuthRes.status}`);
        }
        console.log("✅ [PASS] Request without token rejected (401).");

        // --- 2. Create User with 0 Credits (Insufficient Credits Check) ---
        console.log("\n--- 2. Insufficient Credits Check (402) ---");
        user = await User.create({
            username: testUsername,
            email: testEmail,
            password: "hashedpassword123",
            creditBalance: 0,
            isEmailVerified: true,
        });

        token = generateToken({
            id: user.id,
            username: user.username,
            creditBalance: 0,
            paymentProcessing: false,
        });

        const noCreditReq = createMockRequest("http://localhost:3000/v1/api/chat", "POST", { chat: "hi" }, token);
        const noCreditRes = await chatHandler(noCreditReq);
        if (noCreditRes.status !== 402) {
            throw new Error(`Expected 402 for 0 credits, got ${noCreditRes.status}`);
        }
        const noCreditData = await noCreditRes.json();
        if (!noCreditData.message.includes("Credits finished")) {
            throw new Error(`Expected 'Credits finished' message, got: ${noCreditData.message}`);
        }
        console.log("✅ [PASS] 0 credit request properly rejected with HTTP 402 Payment Required.");

        // --- 3. Top up Credits and Create Character ---
        console.log("\n--- 3. Setup Test User Character & Credits ---");
        user.creditBalance = 10.0;
        await user.save();

        character = await UserCharacter.create({
            userid: user.id,
            characterName: "Maya",
            characterAge: 21,
            characterPhoto: "https://example.com/maya.jpg",
            relationship: "Girlfriend",
            tags: ["Loving", "Playful", "Sweet"],
        });
        console.log(`✅ [PASS] Created character Maya (ID: ${character.id}) and credited 10.0 balance.`);

        // --- 4. Test Chat Streaming & Latency ---
        console.log("\n--- 4. Live Chat Streaming & Response Latency ---");
        const chatReq = createMockRequest(
            "http://localhost:3000/v1/api/chat",
            "POST",
            {
                chat: "Food kazhicho muthe?",
                characterId: character.id,
            },
            token
        );

        const startTime = Date.now();
        const chatRes = await chatHandler(chatReq);
        if (chatRes.status !== 200) {
            const errBody = await chatRes.text();
            throw new Error(`Chat stream failed with status ${chatRes.status}: ${errBody}`);
        }

        // Verify headers
        const contentType = chatRes.headers.get("content-type");
        const accelBuffering = chatRes.headers.get("x-accel-buffering");
        if (!contentType || !contentType.includes("text/event-stream")) {
            throw new Error(`Expected text/event-stream content-type, got: ${contentType}`);
        }
        if (accelBuffering !== "no") {
            throw new Error(`Expected X-Accel-Buffering: no, got: ${accelBuffering}`);
        }
        console.log("✅ [PASS] Response has SSE headers and X-Accel-Buffering: no.");

        // Consume stream and measure time-to-first-token
        let firstChunkTime = 0;
        let streamedText = "";
        let hasUserMessageEvent = false;
        let hasBotMessageEvent = false;
        let streamFinishedCleanly = false;

        const reader = chatRes.body?.getReader();
        if (!reader) throw new Error("Response body is not a ReadableStream");

        const decoder = new TextDecoder();
        let buffer = "";

        while (true) {
            const { done, value } = await reader.read();
            if (done) break;

            if (firstChunkTime === 0) {
                firstChunkTime = Date.now() - startTime;
            }

            buffer += decoder.decode(value, { stream: true });
            const lines = buffer.split("\n");
            buffer = lines.pop() || "";

            for (const line of lines) {
                const trimmed = line.trim();
                if (trimmed.startsWith("event: userMessage")) {
                    hasUserMessageEvent = true;
                }
                if (trimmed.startsWith("event: botMessage")) {
                    hasBotMessageEvent = true;
                }
                if (trimmed.startsWith("data:")) {
                    const dataStr = trimmed.substring(5).trim();
                    if (dataStr === "[DONE]") {
                        streamFinishedCleanly = true;
                    } else {
                        try {
                            const parsed = JSON.parse(dataStr);
                            if (parsed.message) {
                                streamedText += parsed.message;
                            }
                        } catch {
                            // ignore raw chunks
                        }
                    }
                }
            }
        }

        const totalTime = Date.now() - startTime;
        console.log(`⏱️ Latency metrics: Time-to-first-chunk: ${firstChunkTime}ms | Total-time: ${totalTime}ms`);
        console.log(`💬 Streamed AI Response: "${streamedText.trim()}"`);

        if (!hasUserMessageEvent) throw new Error("Missing userMessage event");
        if (!hasBotMessageEvent) throw new Error("Missing botMessage event");
        if (!streamFinishedCleanly) throw new Error("Stream did not finish with [DONE]");
        if (streamedText.trim().length === 0) throw new Error("Stream produced empty response text");
        if (firstChunkTime > 3000) {
            console.warn(`⚠️ First chunk took ${firstChunkTime}ms, consider further tuning`);
        } else {
            console.log(`⚡ Fast response: First chunk arrived in ${firstChunkTime}ms (< 3000ms threshold).`);
        }

        console.log("✅ [PASS] Streaming events (userMessage, chunks, botMessage, [DONE]) verified.");

        // --- 5. Verify Credit Deduction (0.25 credit) ---
        console.log("\n--- 5. Verify Credit Deduction ---");
        const refreshedUser = await User.findById(user.id);
        if (!refreshedUser) throw new Error("User not found after chat");
        const expectedBalance = 9.75;
        if (refreshedUser.creditBalance !== expectedBalance) {
            throw new Error(`Expected balance ${expectedBalance}, got ${refreshedUser.creditBalance}`);
        }
        console.log(`✅ [PASS] Balance deducted from 10.00 to ${refreshedUser.creditBalance} (-0.25).`);

        // --- 6. Verify Chat History Endpoint GET /chat/[slug] ---
        console.log("\n--- 6. Verify Chat History Endpoint GET /chat/[slug] ---");
        const historyReq = createMockRequest(
            `http://localhost:3000/v1/api/chat/${character.id}`,
            "GET",
            undefined,
            token
        );
        const historyRes = await getChatHandler(historyReq);
        if (historyRes.status !== 200) {
            throw new Error(`GET /chat/[slug] failed with status ${historyRes.status}`);
        }
        const historyData = await historyRes.json();
        if (!Array.isArray(historyData.chats) || historyData.chats.length < 2) {
            throw new Error(`Expected at least 2 messages in history, got ${historyData.chats?.length}`);
        }

        const userMsg = historyData.chats.find((m: any) => m.from === "user");
        const botMsg = historyData.chats.find((m: any) => m.from === "bot");
        if (!userMsg || userMsg.text !== "Food kazhicho muthe?") {
            throw new Error("User message not properly saved in history");
        }
        if (!botMsg || !botMsg.text) {
            throw new Error("Bot message not properly saved in history");
        }
        console.log(`✅ [PASS] Chat history returned ${historyData.chats.length} messages accurately.`);

        // --- Cleanup ---
        await User.deleteOne({ _id: user._id });
        await UserCharacter.deleteOne({ _id: character._id });
        await Message.deleteMany({ userId: user._id });
        console.log("\n🧹 Test user, character, and messages cleaned up.");

        console.log("\n========================================");
        console.log("All Chat Stream & Latency Tests Passed! 🎉");
        console.log("========================================\n");
    } finally {
        await mongoose.disconnect();
    }
}

runChatStreamTests().catch((err) => {
    console.error("❌ Test failed:", err);
    process.exit(1);
});
