// app/v1/api/auth/verify-otp/route.ts
import { NextRequest, NextResponse } from "next/server";
import User from "@/models/User";
import OtpVerification from "@/models/OtpVerification";
import UserCharacter from "@/models/UserCharacter";
import { verifyPassword } from "@/helper/bcrypt-helper";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";

async function verifyOtpHandler(req: NextRequest) {
    try {
        const body = await req.json();
        const { email, otp } = body;

        if (!email || typeof email !== "string" || !email.trim()) {
            return NextResponse.json({ message: "email is required" }, { status: 400 });
        }
        if (!otp || typeof otp !== "string" || !otp.trim()) {
            return NextResponse.json({ message: "verification code is required" }, { status: 400 });
        }

        const normalizedEmail = email.trim().toLowerCase();
        const trimmedOtp = otp.trim();

        // 1. Find the user
        const user = await User.findOne({ email: normalizedEmail });
        if (!user) {
            return NextResponse.json({ message: "User not found" }, { status: 404 });
        }

        if (user.isEmailVerified) {
            return NextResponse.json(
                { message: "Email is already verified. You can log in." },
                { status: 200 }
            );
        }

        // 2. Find the latest OTP record
        const otpDoc = await OtpVerification.findOne({
            email: normalizedEmail,
            used: false,
        }).sort({ createdAt: -1 });

        if (!otpDoc) {
            return NextResponse.json(
                { message: "No active verification code found. Please request a new code." },
                { status: 400 }
            );
        }

        // 3. Check expiration
        if (new Date() > otpDoc.expiresAt) {
            return NextResponse.json(
                { message: "Verification code has expired. Please request a new code." },
                { status: 400 }
            );
        }

        // 4. Check attempts
        if (otpDoc.attempts >= otpDoc.maxAttempts) {
            return NextResponse.json(
                { message: "Maximum verification attempts exceeded. Please request a new code." },
                { status: 400 }
            );
        }

        // 5. Compare OTP
        const isValid = await verifyPassword(trimmedOtp, otpDoc.hashedOtp);

        if (!isValid) {
            otpDoc.attempts += 1;
            await otpDoc.save();
            const remaining = Math.max(0, otpDoc.maxAttempts - otpDoc.attempts);
            return NextResponse.json(
                {
                    message: remaining > 0
                        ? `Invalid verification code. ${remaining} attempt(s) remaining.`
                        : "Maximum verification attempts exceeded. Please request a new code.",
                    attemptsRemaining: remaining,
                },
                { status: 400 }
            );
        }

        // 6. Mark OTP as used
        otpDoc.used = true;
        await otpDoc.save();

        // 7. Activate user
        user.isEmailVerified = true;
        await user.save();

        // 8. Create default characters if not already created
        const existingCharactersCount = await UserCharacter.countDocuments({ userid: user.id });
        if (existingCharactersCount === 0) {
            const defaultCharacters = [
                {
                    characterName: "Maya",
                    characterPhoto: "https://muhammedsirajudeen.github.io/static-assets/Maya.jpg",
                    tags: ["Beautiful"],
                },
                {
                    characterName: "Keerthi",
                    characterPhoto: "https://muhammedsirajudeen.github.io/static-assets/Keerthi.jpg",
                    tags: ["Soft", "Caring"],
                },
                {
                    characterName: "Anjali",
                    characterPhoto: "https://muhammedsirajudeen.github.io/static-assets/Anjali.jpg",
                    tags: ["Bold", "Dominant"],
                },
                {
                    characterName: "Arjun",
                    characterPhoto: "https://muhammedsirajudeen.github.io/static-assets/Arjun.png",
                    tags: ["Bold", "Dominant"],
                },
            ];

            for (const character of defaultCharacters) {
                await UserCharacter.create({ ...character, userid: user.id });
            }
        }

        return NextResponse.json(
            {
                message: "Email verified successfully! You can now log in.",
                email: user.email,
                username: user.username,
            },
            { status: 200 }
        );
    } catch (error) {
        const controllerError = error as Error;
        console.error(`Error in [verify-otp]: ${controllerError.message}`);
        return NextResponse.json(
            { message: "Internal server error" },
            { status: 500 }
        );
    }
}

export const POST = withLoggingAndErrorHandling(verifyOtpHandler);
