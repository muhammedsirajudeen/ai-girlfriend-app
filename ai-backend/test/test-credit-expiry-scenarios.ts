import dotenv from "dotenv";
dotenv.config();

import mongoose from "mongoose";
import User, { IUserDocument } from "../src/models/User";
import {
    addRechargeCredits,
    checkAndExpireCredits,
    deductCredits,
    getCreditExpiryInfo,
} from "../src/helper/credit-helper";
import { POST as playStoreVerifyHandler } from "../src/app/v1/api/payment/playstore/verify/route";
import { GET as refreshCreditsHandler } from "../src/app/v1/api/user/refresh-credits/route";
import { GET as verifyAuthHandler } from "../src/app/v1/api/auth/verify/route";
import { POST as chatHandler } from "../src/app/v1/api/chat/route";
import { POST as ttsHandler } from "../src/app/v1/api/chat/tts/route";
import { POST as callHandler } from "../src/app/v1/api/chat/call/route";
import { PUT as updateCharacterHandler } from "../src/app/v1/api/character/[slug]/route";
import { POST as loginHandler } from "../src/app/v1/api/auth/login/route";
import { hashPassword } from "../src/helper/bcrypt-helper";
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

async function runCreditExpiryTests() {
    console.log("🚀 Starting Dynamic Credit Expiry (30 Days) Test Suite...\n");

    if (mongoose.connection.readyState === 0) {
        await mongoose.connect(MONGO_URI);
    }
    console.log("Connected to MongoDB successfully.\n");

    const timestamp = Date.now();
    const testEmail = `expiry_test_${timestamp}@example.com`;
    const testUsername = `ExpiryUser_${timestamp.toString().slice(-4)}`;

    let user: IUserDocument;
    let token: string;

    try {
        // --- 1. Create User with only free credits (1.0 default) ---
        console.log("--- 1. Initial User with Non-Expiring Free Credits ---");
        user = await User.create({
            username: testUsername,
            email: testEmail,
            password: await hashPassword("TestPass123!"),
            creditBalance: 1.0,
            isEmailVerified: true,
        });

        token = generateToken({
            id: user.id,
            username: user.username,
            creditBalance: user.creditBalance,
            paymentProcessing: false,
        });

        const initialExpiry = getCreditExpiryInfo(user);
        if (initialExpiry.hasExpiringCredits !== false || initialExpiry.expiryDaysRemaining !== null) {
            throw new Error(`Expected hasExpiringCredits: false for free credits, got: ${JSON.stringify(initialExpiry)}`);
        }
        console.log("✅ [PASS] Free credits have no expiration (hasExpiringCredits: false, expiryDaysRemaining: null).");

        // --- 2. User Recharges 50 Credits (30 Days Validity) ---
        console.log("\n--- 2. User Recharges 50 Credits via Play Store ---");
        const rechargeReq = createMockRequest(
            "http://localhost:3000/v1/api/payment/playstore/verify",
            "POST",
            {
                productId: "credits_50",
                packageName: "com.ciltriq.arikil",
                purchaseToken: `token_expiry_test_${timestamp}`,
                orderId: `GPA.EXPIRY-${timestamp}`,
            },
            token
        );

        const rechargeRes = await playStoreVerifyHandler(rechargeReq);
        if (rechargeRes.status !== 200) {
            const err = await rechargeRes.text();
            throw new Error(`Recharge failed with status ${rechargeRes.status}: ${err}`);
        }

        const rechargeData = await rechargeRes.json();
        console.log("Recharge Response:", rechargeData);

        if (rechargeData.creditBalance !== 51.0) {
            throw new Error(`Expected balance 51.0 (1.0 + 50), got ${rechargeData.creditBalance}`);
        }
        if (rechargeData.expiryDaysRemaining !== 30) {
            throw new Error(`Expected expiryDaysRemaining to be 30, got ${rechargeData.expiryDaysRemaining}`);
        }
        if (rechargeData.expiringCredits !== 50.0) {
            throw new Error(`Expected expiringCredits to be 50.0, got ${rechargeData.expiringCredits}`);
        }
        if (!rechargeData.expiringBatches || rechargeData.expiringBatches.length !== 1 || rechargeData.expiringBatches[0].amount !== 50.0) {
            throw new Error(`Expected expiringBatches with 1 batch of 50.0, got ${JSON.stringify(rechargeData.expiringBatches)}`);
        }
        console.log("✅ [PASS] Recharge granted 50 credits with exactly 30 days validity and expiringBatches breakdown.");

        // --- 3. Refresh Credits Endpoint Returns Expiry Info ---
        console.log("\n--- 3. Refresh Credits Endpoint Returns Expiry Metadata ---");
        const refreshReq = createMockRequest(
            "http://localhost:3000/v1/api/user/refresh-credits",
            "GET",
            undefined,
            token
        );
        const refreshRes = await refreshCreditsHandler(refreshReq);
        if (refreshRes.status !== 200) {
            throw new Error(`refresh-credits failed: ${refreshRes.status}`);
        }
        const refreshData = await refreshRes.json();
        if (refreshData.expiryDaysRemaining !== 30) {
            throw new Error(`Expected refresh expiryDaysRemaining 30, got ${refreshData.expiryDaysRemaining}`);
        }
        if (refreshData.expiringCredits !== 50.0) {
            throw new Error(`Expected refresh expiringCredits 50.0, got ${refreshData.expiringCredits}`);
        }
        console.log("✅ [PASS] GET /user/refresh-credits returns expiryDaysRemaining: 30 and expiringCredits: 50.0.");

        // --- 4. Verify Auth Endpoint Returns Expiry Info ---
        console.log("\n--- 4. Verify Auth Endpoint GET /auth/verify Returns Expiry Info ---");
        const verifyReq = createMockRequest(
            "http://localhost:3000/v1/api/auth/verify",
            "GET",
            undefined,
            token
        );
        const verifyRes = await verifyAuthHandler(verifyReq);
        if (verifyRes.status !== 200) {
            throw new Error(`auth/verify failed: ${verifyRes.status}`);
        }
        const verifyData = await verifyRes.json();
        if (verifyData.user.expiryDaysRemaining !== 30) {
            throw new Error(`Expected auth verify expiryDaysRemaining 30, got ${verifyData.user.expiryDaysRemaining}`);
        }
        console.log("✅ [PASS] GET /auth/verify returns expiryDaysRemaining on user profile.");

        // --- 5. FIFO Credit Deduction (Expiring Credits Used First) ---
        console.log("\n--- 5. Test FIFO Deduction (Expiring Credits Consumed First) ---");
        const userDoc = await User.findById(user.id);
        if (!userDoc) throw new Error("User not found");

        // Deduct 10 credits (e.g. 40 messages or 2.5 calls)
        const deductSuccess = deductCredits(userDoc, 10.0);
        await userDoc.save();

        if (!deductSuccess) throw new Error("Credit deduction failed");
        if (userDoc.creditBalance !== 41.0) {
            throw new Error(`Expected balance 41.0, got ${userDoc.creditBalance}`);
        }

        const afterDeductExpiry = getCreditExpiryInfo(userDoc);
        if (afterDeductExpiry.expiringCredits !== 40.0) {
            throw new Error(`Expected expiringCredits reduced to 40.0, got ${afterDeductExpiry.expiringCredits}`);
        }
        console.log("✅ [PASS] FIFO deduction consumed 10 credits from expiring recharge batch (remaining: 40.0, total: 41.0).");

        // --- 6. Simulate 31 Days Passed (Expiration Trigger) ---
        console.log("\n--- 6. Simulate 31 Days Passed: Recharged Credits Expire ---");
        const futureDate = new Date(Date.now() + 31 * 24 * 60 * 60 * 1000);

        const { expiredCredits, hasExpired } = checkAndExpireCredits(userDoc, futureDate);
        await userDoc.save();

        if (!hasExpired) throw new Error("Expected hasExpired to be true after 31 days");
        if (expiredCredits !== 40.0) {
            throw new Error(`Expected expiredCredits 40.0, got ${expiredCredits}`);
        }
        // User had 41.0 total (1.0 non-expiring free + 40.0 expiring). After expiration, balance must be 1.0!
        if (userDoc.creditBalance !== 1.0) {
            throw new Error(`Expected balance to be 1.0 (non-expiring preserved), got ${userDoc.creditBalance}`);
        }
        console.log(`✅ [PASS] Expired exactly 40.0 recharge credits. Non-expiring free credit preserved (Balance: ${userDoc.creditBalance}).`);

        const postExpiryInfo = getCreditExpiryInfo(userDoc, futureDate);
        if (postExpiryInfo.hasExpiringCredits !== false || postExpiryInfo.expiringCredits !== 0) {
            throw new Error(`Expected 0 expiring credits post-expiry, got: ${JSON.stringify(postExpiryInfo)}`);
        }
        console.log("✅ [PASS] Post-expiry status shows hasExpiringCredits: false.");

        // --- 7. Lazy Expiry Pre-Checks Across Chat, TTS, Call, Character Update & Login ---
        console.log("\n--- 7. Expiry Pre-Checks Across Routes Without Prior refresh-credits ---");
        const setExpiredBalance = async (totalBalance: number, expiredRemaining: number) => {
            const pastExpiry = new Date(Date.now() - 24 * 60 * 60 * 1000);
            await User.updateOne(
                { _id: user._id },
                {
                    $set: {
                        creditBalance: totalBalance,
                        creditBatches: [
                            {
                                credits: expiredRemaining,
                                remaining: expiredRemaining,
                                expiresAt: pastExpiry,
                                createdAt: new Date(Date.now() - 31 * 24 * 60 * 60 * 1000),
                                paymentId: `expired_${timestamp}`,
                            },
                        ],
                    },
                }
            );
        };

        // 7a. Chat route rejects with 402 and persists expired balance 0
        await setExpiredBalance(50.0, 50.0);
        const expiredChatRes = await chatHandler(
            createMockRequest("http://localhost:3000/v1/api/chat", "POST", { chat: "hi" }, token)
        );
        if (expiredChatRes.status !== 402) {
            throw new Error(`Expected 402 from /chat when only expired credits remain, got ${expiredChatRes.status}`);
        }
        const afterChatUser = await User.findById(user._id);
        if (!afterChatUser || afterChatUser.creditBalance !== 0) {
            throw new Error(`Expected /chat pre-check to persist balance 0, got ${afterChatUser?.creditBalance}`);
        }
        console.log("✅ [PASS] POST /chat expired stale batch upfront and rejected with 402.");

        // 7b. TTS route rejects with 402 and persists expired balance 0
        const prevGeminiKey = process.env.GEMINI_KEY;
        if (!process.env.GEMINI_KEY && !process.env.ELEVENLABS_API_KEY) {
            process.env.GEMINI_KEY = "test-gemini-key";
        }
        try {
            await setExpiredBalance(50.0, 50.0);
            const expiredTtsRes = await ttsHandler(
                createMockRequest("http://localhost:3000/v1/api/chat/tts", "POST", { text: "hello" }, token)
            );
            if (expiredTtsRes.status !== 402) {
                throw new Error(`Expected 402 from /chat/tts when only expired credits remain, got ${expiredTtsRes.status}`);
            }
            const afterTtsUser = await User.findById(user._id);
            if (!afterTtsUser || afterTtsUser.creditBalance !== 0) {
                throw new Error(`Expected /chat/tts pre-check to persist balance 0, got ${afterTtsUser?.creditBalance}`);
            }
            console.log("✅ [PASS] POST /chat/tts expired stale batch upfront and rejected with 402.");
        } finally {
            if (prevGeminiKey === undefined) delete process.env.GEMINI_KEY;
            else process.env.GEMINI_KEY = prevGeminiKey;
        }

        // 7c. Call route rejects with 402 and persists expired balance 0
        const prevBolnaKey = process.env.BOLNA_API_KEY;
        const prevBolnaAgent = process.env.BOLNA_AGENT_ID;
        process.env.BOLNA_API_KEY ||= "test-bolna-key";
        process.env.BOLNA_AGENT_ID ||= "test-bolna-agent";
        try {
            await setExpiredBalance(50.0, 50.0);
            const expiredCallRes = await callHandler(
                createMockRequest("http://localhost:3000/v1/api/chat/call", "POST", { phoneNumber: "+919876543210" }, token)
            );
            if (expiredCallRes.status !== 402) {
                throw new Error(`Expected 402 from /chat/call when only expired credits remain, got ${expiredCallRes.status}`);
            }
            const afterCallUser = await User.findById(user._id);
            if (!afterCallUser || afterCallUser.creditBalance !== 0) {
                throw new Error(`Expected /chat/call pre-check to persist balance 0, got ${afterCallUser?.creditBalance}`);
            }
            console.log("✅ [PASS] POST /chat/call expired stale batch upfront and rejected with 402.");
        } finally {
            if (prevBolnaKey === undefined) delete process.env.BOLNA_API_KEY;
            else process.env.BOLNA_API_KEY = prevBolnaKey;
            if (prevBolnaAgent === undefined) delete process.env.BOLNA_AGENT_ID;
            else process.env.BOLNA_AGENT_ID = prevBolnaAgent;
        }

        // 7d. Character update route rejects with 402 and persists expired balance 0
        await setExpiredBalance(50.0, 50.0);
        const expiredCharRes = await updateCharacterHandler(
            createMockRequest("http://localhost:3000/v1/api/character/fakeid", "PUT", { characterName: "Maya" }, token)
        );
        if (expiredCharRes.status !== 402) {
            throw new Error(`Expected 402 from PUT /character/[slug] when only expired credits remain, got ${expiredCharRes.status}`);
        }
        const afterCharUser = await User.findById(user._id);
        if (!afterCharUser || afterCharUser.creditBalance !== 0) {
            throw new Error(`Expected PUT /character/[slug] pre-check to persist balance 0, got ${afterCharUser?.creditBalance}`);
        }
        console.log("✅ [PASS] PUT /character/[slug] expired stale batch upfront and rejected with 402.");

        // 7e. Login returns post-expiry balance (preserves 1.0 free credit) and persists it
        await setExpiredBalance(51.0, 50.0);
        const expiredLoginRes = await loginHandler(
            createMockRequest("http://localhost:3000/v1/api/auth/login", "POST", {
                identifier: testEmail,
                password: "TestPass123!",
            })
        );
        if (expiredLoginRes.status !== 200) {
            throw new Error(`Expected 200 from /auth/login, got ${expiredLoginRes.status}`);
        }
        const expiredLoginData = await expiredLoginRes.json();
        if (expiredLoginData.user.creditBalance !== 1.0) {
            throw new Error(`Expected /auth/login creditBalance 1.0 after expiry, got ${expiredLoginData.user.creditBalance}`);
        }
        const afterLoginUser = await User.findById(user._id);
        if (!afterLoginUser || afterLoginUser.creditBalance !== 1.0) {
            throw new Error(`Expected /auth/login to persist balance 1.0, got ${afterLoginUser?.creditBalance}`);
        }
        console.log("✅ [PASS] POST /auth/login expired stale batch, preserved 1.0 free credit, and persisted balance.");

        // Cleanup
        await User.deleteOne({ _id: user._id });
        console.log("\n🧹 Test user cleaned up.");

        console.log("\n========================================");
        console.log("All Credit Expiry (30 Days) Tests Passed! 🎉");
        console.log("========================================\n");
    } finally {
        await mongoose.disconnect();
    }
}

runCreditExpiryTests().catch((err) => {
    console.error("❌ Test failed:", err);
    process.exit(1);
});
