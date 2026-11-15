import dotenv from "dotenv";
dotenv.config();

import mongoose from "mongoose";
import User from "../src/models/User";
import OtpVerification from "../src/models/OtpVerification";
import UserCharacter from "../src/models/UserCharacter";
import { hashPassword } from "../src/helper/bcrypt-helper";
import { verifyToken } from "../src/helper/jwt-helper";
import { POST as registerHandler } from "../src/app/v1/api/auth/register/route";
import { POST as verifyOtpHandler } from "../src/app/v1/api/auth/verify-otp/route";
import { POST as resendOtpHandler } from "../src/app/v1/api/auth/resend-otp/route";
import { POST as loginHandler } from "../src/app/v1/api/auth/login/route";
import { NextRequest } from "next/server";

function createMockRequest(url: string, body: unknown): NextRequest {
    return new NextRequest(new URL(url, "http://localhost:3000"), {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(body),
    });
}

async function runAllScenarios() {
    console.log("🚀 Starting Auth Scenarios Test Suite...\n");

    const mongoUri = process.env.MONGODB_URI || "mongodb://root:example@localhost:27018/girlfriend?authSource=admin";
    if (mongoose.connection.readyState === 0) {
        await mongoose.connect(mongoUri);
    }
    console.log("Connected to MongoDB successfully.\n");

    const TEST_PREFIX = `test_${Date.now()}`;
    const user1Email = `${TEST_PREFIX}_user1@example.com`;
    const user1Username = `${TEST_PREFIX}_user1`;
    const user1Password = "Password123!";
    const legacyUsername = `${TEST_PREFIX}_legacy`;
    const legacyPassword = "LegacyPassword123!";

    let passedTests = 0;
    let failedTests = 0;

    function assert(condition: boolean, testName: string, details?: unknown) {
        if (condition) {
            console.log(`✅ [PASS] ${testName}`);
            passedTests++;
        } else {
            console.error(`❌ [FAIL] ${testName}`, details || "");
            failedTests++;
        }
    }

    try {
        // Cleanup any stale test data
        await User.deleteMany({ username: { $regex: TEST_PREFIX } });
        await OtpVerification.deleteMany({ email: { $regex: TEST_PREFIX } });

        // Setup legacy user (User without email, simulating existing user prior to email feature)
        const legacyUser = await User.create({
            username: legacyUsername,
            password: await hashPassword(legacyPassword),
            creditBalance: 10.0,
        });

        // -------------------------------------------------------------
        // Scenario 1: Successful registration with a valid email
        // -------------------------------------------------------------
        const regReq1 = createMockRequest("http://localhost:3000/v1/api/auth/register", {
            username: user1Username,
            email: user1Email,
            password: user1Password,
        });
        const regRes1 = await registerHandler(regReq1);
        const regData1 = await regRes1.json();
        assert(regRes1.status === 201, "Scenario 1: Successful registration with a valid email", regData1);

        // -------------------------------------------------------------
        // Scenario 2: Successful OTP delivery (generated and stored hashed)
        // -------------------------------------------------------------
        const otpRecord1 = await OtpVerification.findOne({ email: user1Email, used: false });
        assert(
            otpRecord1 !== null &&
            otpRecord1.hashedOtp !== null &&
            otpRecord1.hashedOtp !== "" &&
            otpRecord1.expiresAt.getTime() > Date.now(),
            "Scenario 2: Successful OTP delivery & hashed storage"
        );

        // Find actual OTP value by testing 6 digits against hashedOtp (for automated test verification)
        // Or create a known test OTP to verify
        // Let's create a known test OTP: "654321"
        const knownOtp = "654321";
        const hashedKnownOtp = await hashPassword(knownOtp);
        await OtpVerification.updateOne({ _id: otpRecord1!._id }, { hashedOtp: hashedKnownOtp });

        // -------------------------------------------------------------
        // Scenario 4: Registration with an already-used username
        // -------------------------------------------------------------
        const dupUserReq = createMockRequest("http://localhost:3000/v1/api/auth/register", {
            username: legacyUsername, // already belongs to legacy user
            email: `${TEST_PREFIX}_diff@example.com`,
            password: "SomePassword123",
        });
        const dupUserRes = await registerHandler(dupUserReq);
        assert(dupUserRes.status === 409, "Scenario 4: Registration with an already-used username rejected (409)");

        // -------------------------------------------------------------
        // Scenario 5: Registration with an already-used email
        // -------------------------------------------------------------
        // First activate user1 to test verified email collision
        // (Unverified re-registration is allowed to let user retry, verified is rejected)
        const tempUser = await User.findOne({ email: user1Email });
        tempUser!.isEmailVerified = true;
        await tempUser!.save();

        const dupEmailReq = createMockRequest("http://localhost:3000/v1/api/auth/register", {
            username: `${TEST_PREFIX}_newname`,
            email: user1Email,
            password: "SomePassword123",
        });
        const dupEmailRes = await registerHandler(dupEmailReq);
        assert(dupEmailRes.status === 409, "Scenario 5: Registration with an already-used email rejected (409)");

        // Reset user1 to unverified for OTP verification testing
        tempUser!.isEmailVerified = false;
        await tempUser!.save();

        // -------------------------------------------------------------
        // Scenario 6: Registration with invalid/short password
        // -------------------------------------------------------------
        const shortPassReq = createMockRequest("http://localhost:3000/v1/api/auth/register", {
            username: `${TEST_PREFIX}_short`,
            email: `${TEST_PREFIX}_short@example.com`,
            password: "12",
        });
        const shortPassRes = await registerHandler(shortPassReq);
        assert(shortPassRes.status === 400, "Scenario 6: Registration with invalid password rejected (400)");

        // -------------------------------------------------------------
        // Scenario 7: Verification using an incorrect OTP
        // -------------------------------------------------------------
        const wrongOtpReq = createMockRequest("http://localhost:3000/v1/api/auth/verify-otp", {
            email: user1Email,
            otp: "000000",
        });
        const wrongOtpRes = await verifyOtpHandler(wrongOtpReq);
        const wrongOtpData = await wrongOtpRes.json();
        assert(wrongOtpRes.status === 400 && wrongOtpData.attemptsRemaining === 4, "Scenario 7: Verification using incorrect OTP rejected with attempts count");

        // -------------------------------------------------------------
        // Scenario 8: Verification using an expired OTP
        // -------------------------------------------------------------
        // Temporarily set OTP expiresAt in the past
        await OtpVerification.updateOne({ _id: otpRecord1!._id }, { expiresAt: new Date(Date.now() - 1000) });
        const expiredOtpReq = createMockRequest("http://localhost:3000/v1/api/auth/verify-otp", {
            email: user1Email,
            otp: knownOtp,
        });
        const expiredOtpRes = await verifyOtpHandler(expiredOtpReq);
        assert(expiredOtpRes.status === 400, "Scenario 8: Verification using expired OTP rejected (400)");

        // Restore expiresAt and set attempts to max (5)
        await OtpVerification.updateOne(
            { _id: otpRecord1!._id },
            { expiresAt: new Date(Date.now() + 10 * 60 * 1000), attempts: 5 }
        );

        // -------------------------------------------------------------
        // Scenario 9: Repeated OTP verification attempts
        // -------------------------------------------------------------
        const maxAttemptsReq = createMockRequest("http://localhost:3000/v1/api/auth/verify-otp", {
            email: user1Email,
            otp: knownOtp,
        });
        const maxAttemptsRes = await verifyOtpHandler(maxAttemptsReq);
        assert(maxAttemptsRes.status === 400, "Scenario 9: Repeated OTP verification attempts rejected after max attempts");

        // Reset attempts for subsequent tests
        await OtpVerification.updateOne({ _id: otpRecord1!._id }, { attempts: 0 });

        // -------------------------------------------------------------
        // Scenario 10: OTP resend cooldown (60 seconds)
        // -------------------------------------------------------------
        const resendReq1 = createMockRequest("http://localhost:3000/v1/api/auth/resend-otp", {
            email: user1Email,
        });
        const resendRes1 = await resendOtpHandler(resendReq1);
        const resendData1 = await resendRes1.json();
        assert(resendRes1.status === 429 && resendData1.retryAfter > 0, "Scenario 10: OTP resend within 60s rejected with 429 cooldown", resendData1);

        // -------------------------------------------------------------
        // Scenario 14: Login attempt with an unverified email
        // -------------------------------------------------------------
        const unverifiedLoginReq = createMockRequest("http://localhost:3000/v1/api/auth/login", {
            identifier: user1Email,
            password: user1Password,
        });
        const unverifiedLoginRes = await loginHandler(unverifiedLoginReq);
        assert(unverifiedLoginRes.status === 403, "Scenario 14: Login attempt with unverified email rejected (403)");

        // -------------------------------------------------------------
        // Scenario 3: Successful OTP verification & account activation
        // -------------------------------------------------------------
        // Set a fresh valid OTP
        const validOtp = "123456";
        await OtpVerification.updateOne(
            { _id: otpRecord1!._id },
            { hashedOtp: await hashPassword(validOtp), attempts: 0, expiresAt: new Date(Date.now() + 10 * 60 * 1000) }
        );
        const verifySuccessReq = createMockRequest("http://localhost:3000/v1/api/auth/verify-otp", {
            email: user1Email,
            otp: validOtp,
        });
        const verifySuccessRes = await verifyOtpHandler(verifySuccessReq);
        const user1Updated = await User.findOne({ email: user1Email });
        const charCount = await UserCharacter.countDocuments({ userid: user1Updated!.id });

        assert(
            verifySuccessRes.status === 200 &&
            user1Updated?.isEmailVerified === true &&
            charCount === 4,
            "Scenario 3: Successful OTP verification, account activated & default characters created"
        );

        // -------------------------------------------------------------
        // Scenario 11: Login using username
        // -------------------------------------------------------------
        const loginUsernameReq = createMockRequest("http://localhost:3000/v1/api/auth/login", {
            identifier: user1Username,
            password: user1Password,
        });
        const loginUsernameRes = await loginHandler(loginUsernameReq);
        const loginUsernameData = await loginUsernameRes.json();
        assert(loginUsernameRes.status === 200 && loginUsernameData.token !== undefined, "Scenario 11: Login using username successful (200)");

        // -------------------------------------------------------------
        // Scenario 12: Login using email
        // -------------------------------------------------------------
        const loginEmailReq = createMockRequest("http://localhost:3000/v1/api/auth/login", {
            identifier: user1Email,
            password: user1Password,
        });
        const loginEmailRes = await loginHandler(loginEmailReq);
        const loginEmailData = await loginEmailRes.json();
        assert(loginEmailRes.status === 200 && loginEmailData.token !== undefined, "Scenario 12: Login using email successful (200)");

        // -------------------------------------------------------------
        // Scenario 13: Existing user login without an email address (backward compatibility)
        // -------------------------------------------------------------
        const legacyLoginReq = createMockRequest("http://localhost:3000/v1/api/auth/login", {
            identifier: legacyUsername,
            password: legacyPassword,
        });
        const legacyLoginRes = await loginHandler(legacyLoginReq);
        const legacyLoginData = await legacyLoginRes.json();
        assert(
            legacyLoginRes.status === 200 &&
            legacyLoginData.token !== undefined &&
            legacyUser.email === undefined,
            "Scenario 13: Existing user without email can log in successfully (backward compatibility)"
        );

        // -------------------------------------------------------------
        // Scenario 15: Existing sessions and token verification remain unaffected
        // -------------------------------------------------------------
        const decodedToken = await verifyToken(loginUsernameData.token);
        assert(
            decodedToken !== null &&
            (decodedToken as Record<string, unknown>).id === user1Updated!.id,
            "Scenario 15: JWT token verification and session authentication unaffected"
        );

        // -------------------------------------------------------------
        // Scenario 16: Registration with gender stores and returns gender
        // -------------------------------------------------------------
        const femaleUsername = `${TEST_PREFIX}_female`;
        const femaleEmail = `${TEST_PREFIX}_female@example.com`;
        const femaleReq = createMockRequest("http://localhost:3000/v1/api/auth/register", {
            username: femaleUsername,
            email: femaleEmail,
            password: "FemalePassword123!",
            gender: "Female",
        });
        const femaleRes = await registerHandler(femaleReq);
        const femaleData = await femaleRes.json();
        const savedFemaleUser = await User.findOne({ email: femaleEmail });
        assert(
            femaleRes.status === 201 &&
            femaleData.gender === "female" &&
            savedFemaleUser?.gender === "female",
            "Scenario 16: Registration with gender stores normalized gender in user model"
        );

        // -------------------------------------------------------------
        // Scenario 17: Registration with invalid gender rejected (400)
        // -------------------------------------------------------------
        const invalidGenderReq = createMockRequest("http://localhost:3000/v1/api/auth/register", {
            username: `${TEST_PREFIX}_inv`,
            email: `${TEST_PREFIX}_inv@example.com`,
            password: "ValidPassword123!",
            gender: "other_invalid",
        });
        const invalidGenderRes = await registerHandler(invalidGenderReq);
        assert(
            invalidGenderRes.status === 400,
            "Scenario 17: Registration with invalid gender rejected (400)"
        );

    } finally {
        // Cleanup test records
        await User.deleteMany({ username: { $regex: TEST_PREFIX } });
        await OtpVerification.deleteMany({ email: { $regex: TEST_PREFIX } });
        await UserCharacter.deleteMany({ userid: { $in: await User.find({ username: { $regex: TEST_PREFIX } }).distinct("_id") } });
        await mongoose.disconnect();
    }

    console.log(`\n========================================`);
    console.log(`Test Results: ${passedTests} Passed, ${failedTests} Failed`);
    console.log(`========================================\n`);

    if (failedTests > 0) {
        process.exit(1);
    }
}

runAllScenarios().catch((err) => {
    console.error("Fatal error during test execution:", err);
    process.exit(1);
});
