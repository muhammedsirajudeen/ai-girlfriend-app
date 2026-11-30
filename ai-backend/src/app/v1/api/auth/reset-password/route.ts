import { NextRequest, NextResponse } from "next/server";
import User from "@/models/User";
import OtpVerification from "@/models/OtpVerification";
import { hashPassword, verifyPassword } from "@/helper/bcrypt-helper";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";

async function resetPasswordHandler(req: NextRequest) {
    try {
        const body = await req.json();
        const { email, otp, newPassword } = body ?? {};
        if (typeof email !== "string" || !email.trim()) {
            return NextResponse.json({ message: "email is required" }, { status: 400 });
        }
        if (typeof otp !== "string" || !/^\d{6}$/.test(otp.trim())) {
            return NextResponse.json({ message: "A valid 6-digit verification code is required" }, { status: 400 });
        }
        if (typeof newPassword !== "string" || newPassword.length < 4) {
            return NextResponse.json({ message: "Password must be at least 4 characters" }, { status: 400 });
        }

        const normalizedEmail = email.trim().toLowerCase();
        const user = await User.findOne({ email: normalizedEmail });
        if (!user) {
            return NextResponse.json({ message: "Invalid or expired reset code" }, { status: 400 });
        }

        const otpDoc = await OtpVerification.findOne({
            email: normalizedEmail,
            $or: [
                { purpose: "password_reset" },
                { purpose: { $exists: false } },
                { purpose: null },
            ],
            used: { $ne: true },
        }).sort({ createdAt: -1 });

        if (!otpDoc || new Date(otpDoc.expiresAt).getTime() < Date.now() || otpDoc.attempts >= otpDoc.maxAttempts) {
            return NextResponse.json({ message: "Invalid or expired reset code" }, { status: 400 });
        }

        const valid = await verifyPassword(otp.trim(), otpDoc.hashedOtp);
        if (!valid) {
            otpDoc.attempts += 1;
            await otpDoc.save();
            const remaining = Math.max(0, otpDoc.maxAttempts - otpDoc.attempts);
            return NextResponse.json(
                {
                    message: remaining > 0
                        ? `Invalid verification code. ${remaining} attempt(s) remaining.`
                        : "Invalid or expired reset code",
                    attemptsRemaining: remaining,
                },
                { status: 400 }
            );
        }

        user.password = await hashPassword(newPassword);
        user.isEmailVerified = true;
        await user.save();

        otpDoc.used = true;
        await otpDoc.save();

        await OtpVerification.deleteMany({
            email: normalizedEmail,
            $or: [
                { purpose: "password_reset" },
                { purpose: { $exists: false } },
                { purpose: null },
            ],
        });

        return NextResponse.json({ message: "Password reset successfully. Please log in with your new password." }, { status: 200 });
    } catch (error) {
        console.error("Error in [reset-password]:", (error as Error).message);
        return NextResponse.json({ message: "Internal server error" }, { status: 500 });
    }
}

export const POST = withLoggingAndErrorHandling(resetPasswordHandler);
