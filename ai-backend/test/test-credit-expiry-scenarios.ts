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
            password: "hashedpassword123",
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
