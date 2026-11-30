import { NextRequest, NextResponse } from "next/server";
import crypto from "crypto";
import User from "@/models/User";
import OtpVerification from "@/models/OtpVerification";
import { hashPassword } from "@/helper/bcrypt-helper";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import { sendOtpEmail } from "@/helper/mail-helper";

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const COOLDOWN_MS = 60 * 1000;
const OTP_TTL_MS = 10 * 60 * 1000;

async function forgotPasswordHandler(req: NextRequest) {
    try {
        const body = await req.json();
        const email = body?.email;
        if (typeof email !== "string" || !EMAIL_REGEX.test(email.trim())) {
            return NextResponse.json({ message: "A valid email is required" }, { status: 400 });
        }

        const normalizedEmail = email.trim().toLowerCase();
        const user = await User.findOne({ email: normalizedEmail });

        // Keep the response generic to avoid exposing registered email addresses.
        if (!user) {
            return NextResponse.json({ message: "If an account exists for that email, a reset code has been sent." }, { status: 200 });
        }

        const latestOtp = await OtpVerification.findOne({
            email: normalizedEmail,
            $or: [{ purpose: "password_reset" }, { purpose: { $exists: false } }, { purpose: null }],
            used: { $ne: true },
        }).sort({ createdAt: -1 });

        if (latestOtp) {
            const waitMs = COOLDOWN_MS - (Date.now() - new Date(latestOtp.lastResentAt).getTime());
            if (waitMs > 0) {
                // Keep the active code valid; callers may show this as a resend cooldown.
                return NextResponse.json({ message: "A reset code was already sent. Please check your email or wait before requesting another.", retryAfter: Math.ceil(waitMs / 1000), codeSent: true }, { status: 200 });
            }
        }

        const otp = crypto.randomInt(100000, 1000000).toString();
        const hashedOtp = await hashPassword(otp);
        await OtpVerification.deleteMany({
            email: normalizedEmail,
            $or: [{ purpose: "password_reset" }, { purpose: { $exists: false } }, { purpose: null }],
        });
        await OtpVerification.create({
            email: normalizedEmail,
            purpose: "password_reset",
            hashedOtp,
            expiresAt: new Date(Date.now() + OTP_TTL_MS),
            attempts: 0,
            maxAttempts: 5,
            lastResentAt: new Date(),
            used: false,
        });

        const sent = await sendOtpEmail(normalizedEmail, otp, user.username, "password_reset");
        if (!sent) {
            await OtpVerification.deleteMany({
                email: normalizedEmail,
                $or: [{ purpose: "password_reset" }, { purpose: { $exists: false } }, { purpose: null }],
            });
            return NextResponse.json({ message: "Unable to send reset code. Please try again later." }, { status: 503 });
        }
        return NextResponse.json({ message: "If an account exists for that email, a reset code has been sent." }, { status: 200 });
    } catch (error) {
        console.error("Error in [forgot-password]:", (error as Error).message);
        return NextResponse.json({ message: "Internal server error" }, { status: 500 });
    }
}

export const POST = withLoggingAndErrorHandling(forgotPasswordHandler);
