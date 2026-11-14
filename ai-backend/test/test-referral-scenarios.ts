import mongoose from "mongoose";
import User from "../src/models/User";
import OtpVerification from "../src/models/OtpVerification";
import Payment from "../src/models/Payment";
import { POST as registerHandler } from "../src/app/v1/api/auth/register/route";
import { POST as verifyOtpHandler } from "../src/app/v1/api/auth/verify-otp/route";
import { GET as referralHandler } from "../src/app/v1/api/user/referral/route";
import { POST as claimShareHandler } from "../src/app/v1/api/user/referral/claim-share/route";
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

async function runReferralTests() {
    console.log("🚀 Starting Referral & Share Network Loop Test Suite...\n");

    await mongoose.connect(MONGO_URI);
    console.log("Connected to MongoDB successfully.\n");

    const timestamp = Date.now();
    const userA_email = `ref_user_a_${timestamp}@example.com`;
    const userA_name = `UserA_${timestamp.toString().slice(-4)}`;
    const userB_email = `ref_user_b_${timestamp}@example.com`;
    const userB_name = `UserB_${timestamp.toString().slice(-4)}`;
    const password = "Password123!";

    let userA_referralCode = "";
    let userA_token = "";
    let userA_id = "";

    try {
        // --- Step 1: Register and activate User A ---
        console.log("--- 1. Register User A ---");
        const regAReq = createMockRequest("http://localhost:3000/v1/api/auth/register", "POST", {
            username: userA_name,
            email: userA_email,
            password,
        });
        const regARes = await registerHandler(regAReq);
        if (regARes.status !== 201) throw new Error(`User A registration failed: ${regARes.status}`);

        const otpDocA = await OtpVerification.findOne({ email: userA_email }).sort({ createdAt: -1 });
        const userADoc = await User.findOne({ email: userA_email });
        if (!userADoc) throw new Error("User A not found");
        userA_id = userADoc.id;

        // Verify User A directly to activate
        userADoc.isEmailVerified = true;
        await userADoc.save();

        userA_token = generateToken({
            id: userADoc.id,
            username: userADoc.username,
            creditBalance: userADoc.creditBalance,
            paymentProcessing: false,
        });
        console.log("✅ [PASS] User A registered and activated.");

        // --- Step 2: Fetch User A referral dashboard ---
        console.log("\n--- 2. Fetch User A Referral Info ---");
        const refReqA = createMockRequest("http://localhost:3000/v1/api/user/referral", "GET", undefined, userA_token);
        const refResA = await referralHandler(refReqA);
        if (refResA.status !== 200) throw new Error(`Referral info fetch failed: ${refResA.status}`);
        const refDataA = await refResA.json();

        userA_referralCode = refDataA.referralCode;
        if (!userA_referralCode) throw new Error("Referral code not generated for User A");
        if (refDataA.referralCount !== 0) throw new Error("Initial referralCount must be 0");
        if (refDataA.canClaimDailyShare !== true) throw new Error("User A should be able to claim daily share");
        console.log(`✅ [PASS] User A referral code generated: ${userA_referralCode}, link: ${refDataA.referralLink}`);

        // --- Step 3: Claim daily share reward (+1.0 credit) ---
        console.log("\n--- 3. User A Claim Daily Share Reward ---");
        const shareClaimReq1 = createMockRequest(
            "http://localhost:3000/v1/api/user/referral/claim-share",
            "POST",
            undefined,
            userA_token
        );
        const shareClaimRes1 = await claimShareHandler(shareClaimReq1);
        if (shareClaimRes1.status !== 200) throw new Error(`Share claim failed: ${shareClaimRes1.status}`);
        const shareData1 = await shareClaimRes1.json();
        if (shareData1.creditsEarned !== 1.0) throw new Error("Credits earned must be 1.0");
        console.log(`✅ [PASS] User A claimed +1.0 credit via share. New balance: ${shareData1.creditBalance}`);

        // --- Step 4: Verify 24h cooldown on daily share reward ---
        console.log("\n--- 4. Verify Cooldown on Repeated Share Claim ---");
        const shareClaimReq2 = createMockRequest(
            "http://localhost:3000/v1/api/user/referral/claim-share",
            "POST",
            undefined,
            userA_token
        );
        const shareClaimRes2 = await claimShareHandler(shareClaimReq2);
        if (shareClaimRes2.status !== 429) throw new Error(`Expected 429 cooldown, got: ${shareClaimRes2.status}`);
        console.log("✅ [PASS] Repeated share claim rejected with HTTP 429 cooldown.");

        // --- Step 5: Test invalid referral code on registration ---
        console.log("\n--- 5. Register with Invalid Referral Code ---");
        const invalidRefReq = createMockRequest("http://localhost:3000/v1/api/auth/register", "POST", {
            username: `temp_${timestamp}`,
            email: `temp_${timestamp}@example.com`,
            password,
            referralCode: "NONEXISTENT999",
        });
        const invalidRefRes = await registerHandler(invalidRefReq);
        if (invalidRefRes.status !== 400) throw new Error(`Expected 400 for invalid code, got: ${invalidRefRes.status}`);
        console.log("✅ [PASS] Registration with invalid referral code rejected (400).");

        // --- Step 6: Test self-referral rejection ---
        console.log("\n--- 6. Self Referral Attempt ---");
        const selfRefReq = createMockRequest("http://localhost:3000/v1/api/auth/register", "POST", {
            username: userA_name,
            email: `temp2_${timestamp}@example.com`,
            password,
            referralCode: userA_referralCode,
        });
        const selfRefRes = await registerHandler(selfRefReq);
        if (selfRefRes.status !== 400 && selfRefRes.status !== 409) {
            throw new Error(`Expected rejection for self-referral, got: ${selfRefRes.status}`);
        }
        console.log("✅ [PASS] Self-referral attempt rejected.");

        // --- Step 7: User B registers using User A's referral code ---
        console.log("\n--- 7. User B Registers with User A's Referral Code ---");
        const regBReq = createMockRequest("http://localhost:3000/v1/api/auth/register", "POST", {
            username: userB_name,
            email: userB_email,
            password,
            referralCode: userA_referralCode,
        });
        const regBRes = await registerHandler(regBReq);
        if (regBRes.status !== 201) throw new Error(`User B registration failed: ${regBRes.status}`);

        const userBDoc = await User.findOne({ email: userB_email });
        if (!userBDoc) throw new Error("User B not found");
        if (userBDoc.referredBy?.toString() !== userA_id) {
            throw new Error("User B referredBy does not match User A id");
        }
        console.log("✅ [PASS] User B registered and linked to User A as referrer.");

        // --- Step 8: User B verifies OTP & Triggers Referral Network Loop ---
        console.log("\n--- 8. User B Verifies OTP & Activates (Network Loop Trigger) ---");
        // Mock valid OTP
        const otpDocB = await OtpVerification.findOne({ email: userB_email }).sort({ createdAt: -1 });
        if (!otpDocB) throw new Error("OTP doc for User B not found");
        otpDocB.hashedOtp = await (await import("../src/helper/bcrypt-helper")).hashPassword("123456");
        await otpDocB.save();

        const verifyBReq = createMockRequest("http://localhost:3000/v1/api/auth/verify-otp", "POST", {
            email: userB_email,
            otp: "123456",
        });
        const verifyBRes = await verifyOtpHandler(verifyBReq);
        if (verifyBRes.status !== 200) throw new Error(`User B OTP verification failed: ${verifyBRes.status}`);
        const verifyBData = await verifyBRes.json();

        // Check Invitee bonus: initial credit (1.0) + invitee bonus (5.0) = 6.0
        if (verifyBData.creditBalance < 6.0) {
            throw new Error(`Expected User B balance >= 6.0, got: ${verifyBData.creditBalance}`);
        }
        if (verifyBData.referralRewardApplied !== true) {
            throw new Error("referralRewardApplied must be true");
        }
        console.log(`✅ [PASS] User B (invitee) verified and awarded +5 welcome bonus credits (Balance: ${verifyBData.creditBalance}).`);

        // --- Step 9: Verify User A (referrer) received +5 referral credits ---
        console.log("\n--- 9. Verify Referrer (User A) Reward ---");
        const updatedUserA = await User.findById(userA_id);
        if (!updatedUserA) throw new Error("Updated User A not found");
        if (updatedUserA.referralCount !== 1) {
            throw new Error(`Expected User A referralCount 1, got ${updatedUserA.referralCount}`);
        }
        if (updatedUserA.totalReferralCreditsEarned !== 5.0) {
            throw new Error(`Expected User A totalReferralCreditsEarned 5.0, got ${updatedUserA.totalReferralCreditsEarned}`);
        }
        console.log(`✅ [PASS] User A referral reward confirmed: count=1, totalCreditsEarned=+5.0, newBalance=${updatedUserA.creditBalance}.`);

        // --- Step 10: Verify Audit Transactions in Payment ---
        console.log("\n--- 10. Verify Audit Trail in Payment Collection ---");
        const referrerPayment = await Payment.findOne({
            userId: userA_id,
            productId: "referral_network_bonus",
        });
        if (!referrerPayment) throw new Error("Payment record for referrer not found");

        const inviteePayment = await Payment.findOne({
            userId: userBDoc._id,
            productId: "referral_welcome_bonus",
        });
        if (!inviteePayment) throw new Error("Payment record for invitee not found");
        console.log("✅ [PASS] Both referrer and invitee audit transactions logged successfully.");

        // --- Step 11: Verify Updated Dashboard for User A ---
        console.log("\n--- 11. Verify User A Dashboard Displays User B ---");
        const refReqA2 = createMockRequest("http://localhost:3000/v1/api/user/referral", "GET", undefined, userA_token);
        const refResA2 = await referralHandler(refReqA2);
        const refDataA2 = await refResA2.json();
        if (refDataA2.referralCount !== 1) throw new Error("referralCount in dashboard must be 1");
        if (refDataA2.recentReferrals.length === 0) throw new Error("recentReferrals in dashboard must not be empty");
        if (refDataA2.recentReferrals[0].username !== userB_name) {
            throw new Error(`Expected friend ${userB_name}, got ${refDataA2.recentReferrals[0].username}`);
        }
        console.log(`✅ [PASS] Dashboard reflects friend ${userB_name} joined (+5.0 credits earned).`);

        console.log("\n========================================");
        console.log("All Referral & Share Network Tests Passed! 🎉");
        console.log("========================================\n");
    } finally {
        // Clean up test users
        await User.deleteMany({ email: { $in: [userA_email, userB_email] } });
        await OtpVerification.deleteMany({ email: { $in: [userA_email, userB_email] } });
        await Payment.deleteMany({ userId: { $in: [userA_id] } });
        await mongoose.disconnect();
    }
}

runReferralTests().catch((err) => {
    console.error("❌ Test failed:", err);
    process.exit(1);
});
