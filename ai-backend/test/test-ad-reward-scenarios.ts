import dotenv from "dotenv";
dotenv.config();

import mongoose from "mongoose";
import User from "../src/models/User";
import Payment from "../src/models/Payment";
import { POST as rewardAdHandler } from "../src/app/v1/api/user/reward-ad/route";
import { generateToken } from "../src/helper/jwt-helper";
import { NextRequest } from "next/server";

const MONGO_URI =
    process.env.MONGODB_URI ||
    "mongodb://root:example@localhost:27018/girlfriend?authSource=admin";

function createMockRequest(url: string, method: string, body?: unknown, token?: string): NextRequest {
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

async function runAdRewardTests() {
    console.log("🚀 Starting Ad Reward (0.5 Credits) Test Suite...\n");

    if (mongoose.connection.readyState === 0) {
        await mongoose.connect(MONGO_URI);
    }
    console.log("Connected to MongoDB successfully.\n");

    const timestamp = Date.now();
    const testEmail = `ad_reward_${timestamp}@example.com`;
    const testUsername = `AdUser_${timestamp.toString().slice(-4)}`;

    try {
        // --- 1. Test Unauthenticated Request ---
        console.log("--- 1. Unauthenticated Request ---");
        const noAuthReq = createMockRequest("http://localhost:3000/v1/api/user/reward-ad", "POST");
        const noAuthRes = await rewardAdHandler(noAuthReq);
        if (noAuthRes.status !== 401) {
            throw new Error(`Expected status 401 without auth header, got ${noAuthRes.status}`);
        }
        console.log("✅ [PASS] Request without token rejected with 401.");

        // --- 2. Test Invalid Token ---
        console.log("\n--- 2. Invalid Token Request ---");
        const badAuthReq = createMockRequest("http://localhost:3000/v1/api/user/reward-ad", "POST", undefined, "invalid-token-1234");
        const badAuthRes = await rewardAdHandler(badAuthReq);
        if (badAuthRes.status !== 401) {
            throw new Error(`Expected status 401 with invalid token, got ${badAuthRes.status}`);
        }
        console.log("✅ [PASS] Request with invalid token rejected with 401.");

        // --- 3. Create test user with initial balance ---
        console.log("\n--- 3. Create Test User ---");
        const initialBalance = 10.0;
        const user = await User.create({
            username: testUsername,
            email: testEmail,
            password: "hashedpassword123",
            creditBalance: initialBalance,
            isEmailVerified: true,
        });

        const token = generateToken({
            id: user.id,
            username: user.username,
            creditBalance: user.creditBalance,
            paymentProcessing: false,
        });
        console.log(`✅ [PASS] Test user created with balance: ${initialBalance}`);

        // --- 4. Claim First Ad Reward (+0.5 credits) ---
        console.log("\n--- 4. Claim First Ad Reward (+0.5 credits) ---");
        const claimReq1 = createMockRequest("http://localhost:3000/v1/api/user/reward-ad", "POST", undefined, token);
        const claimRes1 = await rewardAdHandler(claimReq1);
        if (claimRes1.status !== 200) {
            throw new Error(`Ad reward claim 1 failed with status ${claimRes1.status}`);
        }

        const data1 = await claimRes1.json();
        console.log("Response 1:", data1);

        if (data1.creditsEarned !== 0.5) {
            throw new Error(`Expected creditsEarned to be 0.5, got ${data1.creditsEarned}`);
        }
        if (data1.creditBalance !== 10.5) {
            throw new Error(`Expected creditBalance to be 10.5, got ${data1.creditBalance}`);
        }
        if (data1.message !== "Ad reward granted! +0.5 credits added.") {
            throw new Error(`Unexpected message: ${data1.message}`);
        }
        console.log("✅ [PASS] First ad reward credited exactly +0.5 credits (10.0 -> 10.5).");

        // --- 5. Verify User and Payment Record in DB ---
        console.log("\n--- 5. Verify Database Records ---");
        const updatedUser = await User.findById(user._id);
        if (!updatedUser || updatedUser.creditBalance !== 10.5) {
            throw new Error(`DB user credit balance mismatch: expected 10.5, got ${updatedUser?.creditBalance}`);
        }

        const paymentRecord1 = await Payment.findOne({
            userId: user._id,
            productId: "rewarded_ad",
        });
        if (!paymentRecord1) {
            throw new Error("Payment record for rewarded_ad was not found");
        }
        if (paymentRecord1.credits !== 0.5) {
            throw new Error(`Payment record credits expected 0.5, got ${paymentRecord1.credits}`);
        }
        if (paymentRecord1.amount !== 0) {
            throw new Error(`Payment record amount expected 0, got ${paymentRecord1.amount}`);
        }
        if (paymentRecord1.metadata?.description !== "Watched rewarded ad (+0.5 credits)") {
            throw new Error(`Payment metadata description expected 'Watched rewarded ad (+0.5 credits)', got '${paymentRecord1.metadata?.description}'`);
        }
        console.log("✅ [PASS] DB user balance and Payment audit record verified (+0.5 credits).");

        // --- 6. Claim Second Ad Reward to verify stacking ---
        console.log("\n--- 6. Claim Second Ad Reward (+0.5 credits stacking) ---");
        const claimReq2 = createMockRequest("http://localhost:3000/v1/api/user/reward-ad", "POST", undefined, token);
        const claimRes2 = await rewardAdHandler(claimReq2);
        if (claimRes2.status !== 200) {
            throw new Error(`Ad reward claim 2 failed with status ${claimRes2.status}`);
        }

        const data2 = await claimRes2.json();
        console.log("Response 2:", data2);

        if (data2.creditsEarned !== 0.5) {
            throw new Error(`Expected creditsEarned to be 0.5, got ${data2.creditsEarned}`);
        }
        if (data2.creditBalance !== 11.0) {
            throw new Error(`Expected creditBalance to be 11.0, got ${data2.creditBalance}`);
        }
        console.log("✅ [PASS] Second ad reward credited +0.5 credits (10.5 -> 11.0).");

        const paymentsCount = await Payment.countDocuments({
            userId: user._id,
            productId: "rewarded_ad",
        });
        if (paymentsCount !== 2) {
            throw new Error(`Expected 2 payment records, got ${paymentsCount}`);
        }
        console.log("✅ [PASS] Both ad rewards recorded in Payment history.");

        // Cleanup test data
        await User.deleteOne({ _id: user._id });
        await Payment.deleteMany({ userId: user._id });
        console.log("\n🧹 Test user and payments cleaned up.");

        console.log("\n========================================");
        console.log("All Ad Reward (0.5 Credits) Tests Passed! 🎉");
        console.log("========================================\n");
    } finally {
        await mongoose.disconnect();
    }
}

runAdRewardTests().catch((err) => {
    console.error("❌ Test failed:", err);
    process.exit(1);
});
