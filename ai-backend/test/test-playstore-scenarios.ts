import mongoose from "mongoose";
import User from "../src/models/User";
import Payment from "../src/models/Payment";
import { POST as verifyHandler } from "../src/app/v1/api/payment/playstore/verify/route";
import { GET as productsHandler } from "../src/app/v1/api/payment/playstore/products/route";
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

async function runPlayStoreTests() {
    console.log("🚀 Starting Play Store Payments Test Suite...\n");

    await mongoose.connect(MONGO_URI);
    console.log("Connected to MongoDB successfully.\n");

    const timestamp = Date.now();
    const testEmail = `play_user_${timestamp}@example.com`;
    const testUsername = `PlayUser_${timestamp.toString().slice(-4)}`;

    let userDoc: any;
    let userToken = "";

    try {
        // Setup test user
        userDoc = await User.create({
            username: testUsername,
            email: testEmail,
            password: "hashedpassword",
            creditBalance: 10.0,
            isEmailVerified: true,
        });

        userToken = generateToken({
            id: userDoc.id,
            username: userDoc.username,
            creditBalance: userDoc.creditBalance,
            paymentProcessing: false,
        });

        // --- 1. Test Products Listing ---
        console.log("--- 1. Fetch Play Store Products ---");
        const prodRes = await productsHandler();
        if (prodRes.status !== 200) throw new Error(`Products fetch failed: ${prodRes.status}`);
        const prodData = await prodRes.json();
        if (!Array.isArray(prodData.products) || prodData.products.length < 3) {
            throw new Error("Expected at least 3 products in products list");
        }
        console.log(`✅ [PASS] Play Store products fetched successfully (${prodData.products.length} products).`);

        // --- 2. Reject Missing Auth ---
        console.log("\n--- 2. Reject Missing Auth ---");
        const unauthReq = createMockRequest("http://localhost:3000/v1/api/payment/playstore/verify", "POST", {
            productId: "credits_50",
            purchaseToken: "token_abc",
        });
        const unauthRes = await verifyHandler(unauthReq);
        if (unauthRes.status !== 401) throw new Error(`Expected 401, got ${unauthRes.status}`);
        console.log("✅ [PASS] Missing token rejected (401).");

        // --- 3. Reject Invalid Product ID ---
        console.log("\n--- 3. Reject Invalid Product ID ---");
        const invalidProdReq = createMockRequest(
            "http://localhost:3000/v1/api/payment/playstore/verify",
            "POST",
            {
                productId: "invalid_product_xyz",
                purchaseToken: "token_abc",
            },
            userToken
        );
        const invalidProdRes = await verifyHandler(invalidProdReq);
        if (invalidProdRes.status !== 400) throw new Error(`Expected 400, got ${invalidProdRes.status}`);
        console.log("✅ [PASS] Invalid product ID rejected (400).");

        // --- 4. Verify Valid Purchase (credits_50) ---
        console.log("\n--- 4. Verify Valid Purchase (credits_50) ---");
        const orderId1 = `GPA.${timestamp}-0001`;
        const token1 = `play_token_${timestamp}_1`;
        const validReq1 = createMockRequest(
            "http://localhost:3000/v1/api/payment/playstore/verify",
            "POST",
            {
                productId: "credits_50",
                purchaseToken: token1,
                orderId: orderId1,
            },
            userToken
        );
        const validRes1 = await verifyHandler(validReq1);
        if (validRes1.status !== 200) throw new Error(`Expected 200, got ${validRes1.status}`);
        const validData1 = await validRes1.json();
        if (validData1.creditBalance !== 60.0) {
            throw new Error(`Expected creditBalance 60.0, got ${validData1.creditBalance}`);
        }
        if (validData1.creditsAdded !== 50) {
            throw new Error(`Expected creditsAdded 50, got ${validData1.creditsAdded}`);
        }

        // Verify Payment record
        const paymentRecord1 = await Payment.findOne({ paymentId: orderId1 });
        if (!paymentRecord1 || paymentRecord1.status !== "confirmed") {
            throw new Error("Payment record not found or not confirmed");
        }
        console.log(`✅ [PASS] credits_50 verified: +50 credits added (Balance: ${validData1.creditBalance}).`);

        // --- 5. Replay Protection (Idempotency) ---
        console.log("\n--- 5. Test Replay Protection (Idempotency) ---");
        const replayReq = createMockRequest(
            "http://localhost:3000/v1/api/payment/playstore/verify",
            "POST",
            {
                productId: "credits_50",
                purchaseToken: token1,
                orderId: orderId1,
            },
            userToken
        );
        const replayRes = await verifyHandler(replayReq);
        if (replayRes.status !== 200) throw new Error(`Expected 200, got ${replayRes.status}`);
        const replayData = await replayRes.json();
        if (replayData.alreadyProcessed !== true) {
            throw new Error("Expected alreadyProcessed to be true");
        }
        if (replayData.creditsAdded !== 0) {
            throw new Error("Credits should not be added again on replay");
        }
        if (replayData.creditBalance !== 60.0) {
            throw new Error(`Expected balance unchanged (60.0), got ${replayData.creditBalance}`);
        }
        console.log("✅ [PASS] Replay purchase detected and handled idempotently without double-crediting.");

        // --- 6. Verify Full Package SKU (com.ciltriq.arikil.credits_100) ---
        console.log("\n--- 6. Verify Package-Prefixed SKU (credits_100) ---");
        const orderId2 = `GPA.${timestamp}-0002`;
        const token2 = `play_token_${timestamp}_2`;
        const validReq2 = createMockRequest(
            "http://localhost:3000/v1/api/payment/playstore/verify",
            "POST",
            {
                productId: "com.ciltriq.arikil.credits_100",
                purchaseToken: token2,
                orderId: orderId2,
            },
            userToken
        );
        const validRes2 = await verifyHandler(validReq2);
        if (validRes2.status !== 200) throw new Error(`Expected 200, got ${validRes2.status}`);
        const validData2 = await validRes2.json();
        if (validData2.creditBalance !== 160.0) {
            throw new Error(`Expected balance 160.0 (60 + 100), got ${validData2.creditBalance}`);
        }
        console.log(`✅ [PASS] Package-prefixed SKU verified: +100 credits added (Balance: ${validData2.creditBalance}).`);

        // --- 7. Verify Legacy Dodo SKU mapping compatibility ---
        console.log("\n--- 7. Verify Legacy Dodo SKU Mapping ---");
        const orderId3 = `GPA.${timestamp}-0003`;
        const token3 = `play_token_${timestamp}_3`;
        const validReq3 = createMockRequest(
            "http://localhost:3000/v1/api/payment/playstore/verify",
            "POST",
            {
                productId: "pdt_0NUZKhBEJFZfVhgzJVwD0", // maps to 200 credits
                purchaseToken: token3,
                orderId: orderId3,
            },
            userToken
        );
        const validRes3 = await verifyHandler(validReq3);
        if (validRes3.status !== 200) throw new Error(`Expected 200, got ${validRes3.status}`);
        const validData3 = await validRes3.json();
        if (validData3.creditBalance !== 360.0) {
            throw new Error(`Expected balance 360.0 (160 + 200), got ${validData3.creditBalance}`);
        }
        console.log(`✅ [PASS] Legacy SKU mapped to 200 credits (Balance: ${validData3.creditBalance}).`);

        console.log("\n========================================");
        console.log("All Play Store Backend Tests Passed! 🎉");
        console.log("========================================\n");
    } finally {
        if (userDoc) {
            await User.findByIdAndDelete(userDoc._id);
            await Payment.deleteMany({ userId: userDoc._id });
        }
        await mongoose.disconnect();
    }
}

runPlayStoreTests().catch((err) => {
    console.error("❌ Test failed:", err);
    process.exit(1);
});
