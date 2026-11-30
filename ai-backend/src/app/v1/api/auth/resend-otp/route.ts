// app/v1/api/auth/resend-otp/route.ts
import { NextRequest, NextResponse } from "next/server";
import crypto from "crypto";
import User from "@/models/User";
import OtpVerification from "@/models/OtpVerification";
import { hashPassword } from "@/helper/bcrypt-helper";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import { sendOtpEmail } from "@/helper/mail-helper";

const COOLDOWN_MS = 60 * 1000; // 60 seconds cooldown

async function resendOtpHandler(req: NextRequest) {
    try {
        const body = await req.json();
        const { email } = body;

        if (!email || typeof email !== "string" || !email.trim()) {
            return NextResponse.json({ message: "email is required" }, { status: 400 });
        }

        const normalizedEmail = email.trim().toLowerCase();

        // 1. Find the user
        const user = await User.findOne({ email: normalizedEmail });
        if (!user) {
            return NextResponse.json({ message: "User not found" }, { status: 404 });
        }

        if (user.isEmailVerified) {
            return NextResponse.json(
                { message: "Email is already verified. You can log in." },
                { status: 400 }
            );
        }

        // 2. Check cooldown on latest email verification OTP
        const latestOtp = await OtpVerification.findOne({
            email: normalizedEmail,
            $or: [{ purpose: "email_verification" }, { purpose: { $exists: false } }, { purpose: null }],
        }).sort({ createdAt: -1 });

        if (latestOtp) {
            const timeSinceLastResend = Date.now() - new Date(latestOtp.lastResentAt).getTime();
            if (timeSinceLastResend < COOLDOWN_MS) {
                const waitSeconds = Math.ceil((COOLDOWN_MS - timeSinceLastResend) / 1000);
                return NextResponse.json(
                    {
                        message: `Please wait ${waitSeconds} seconds before requesting a new code.`,
                        retryAfter: waitSeconds,
                    },
                    { status: 429 }
                );
            }
        }

        // 3. Generate new 6-digit OTP
        const otp = crypto.randomInt(100000, 1000000).toString();
        const hashedOtp = await hashPassword(otp);

        // 4. Invalidate previous email verification OTPs
        await OtpVerification.deleteMany({
            email: normalizedEmail,
            $or: [{ purpose: "email_verification" }, { purpose: { $exists: false } }, { purpose: null }],
        });

        // 5. Store new hashed OTP
        await OtpVerification.create({
            email: normalizedEmail,
            purpose: "email_verification",
            hashedOtp,
            expiresAt: new Date(Date.now() + 10 * 60 * 1000), // 10 minutes
            attempts: 0,
            maxAttempts: 5,
            lastResentAt: new Date(),
            used: false,
        });

        // 6. Send email
        await sendOtpEmail(normalizedEmail, otp, user.username);

        return NextResponse.json(
            { message: "New verification code sent to your email." },
            { status: 200 }
        );
    } catch (error) {
        const controllerError = error as Error;
        console.error(`Error in [resend-otp]: ${controllerError.message}`);
        return NextResponse.json(
            { message: "Internal server error" },
            { status: 500 }
        );
    }
}

export const POST = withLoggingAndErrorHandling(resendOtpHandler);
