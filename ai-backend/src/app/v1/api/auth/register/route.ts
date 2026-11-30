// app/api/auth/register/route.ts
import { NextRequest, NextResponse } from "next/server";
import crypto from "crypto";
import mongoose from "mongoose";
import User from "@/models/User";
import OtpVerification from "@/models/OtpVerification";
import { hashPassword } from "@/helper/bcrypt-helper";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import { sendOtpEmail } from "@/helper/mail-helper";
import { generateUniqueReferralCode } from "@/helper/referral-helper";

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

function escapeRegex(text: string): string {
    return text.replace(/[-[\]{}()*+?.,\\^$|#\s]/g, "\\$&");
}

async function registerHandler(req: NextRequest) {
    try {
        const body = await req.json();
        const { username, email, password, referralCode, gender } = body;

        // 1. Validate required fields
        if (!username || typeof username !== "string" || !username.trim()) {
            return NextResponse.json({ message: "username is required" }, { status: 400 });
        }
        if (!email || typeof email !== "string" || !email.trim()) {
            return NextResponse.json({ message: "email is required" }, { status: 400 });
        }
        if (!password || typeof password !== "string" || password.trim().length === 0) {
            return NextResponse.json({ message: "password is required" }, { status: 400 });
        }

        // Validate gender if provided
        let normalizedGender: string | undefined = undefined;
        if (gender !== undefined && gender !== null) {
            if (typeof gender === "string") {
                const cleanGender = gender.trim().toLowerCase();
                if (cleanGender === "male" || cleanGender === "female") {
                    normalizedGender = cleanGender;
                } else {
                    return NextResponse.json(
                        { message: "Gender must be either male or female" },
                        { status: 400 }
                    );
                }
            } else {
                return NextResponse.json(
                    { message: "Invalid gender format" },
                    { status: 400 }
                );
            }
        }

        const trimmedUsername = username.trim();
        const normalizedEmail = email.trim().toLowerCase();

        // Check referral code if provided
        let referrerUser = null;
        if (referralCode && typeof referralCode === "string" && referralCode.trim()) {
            const cleanCode = referralCode.trim().toUpperCase();
            referrerUser = await User.findOne({ referralCode: cleanCode });
            if (!referrerUser) {
                return NextResponse.json(
                    { message: "Invalid referral code. Please check and try again." },
                    { status: 400 }
                );
            }
            if (
                referrerUser.email === normalizedEmail ||
                referrerUser.username.toLowerCase() === trimmedUsername.toLowerCase()
            ) {
                return NextResponse.json(
                    { message: "You cannot use your own referral code" },
                    { status: 400 }
                );
            }
        }

        // 2. Validate email format
        if (!EMAIL_REGEX.test(normalizedEmail)) {
            return NextResponse.json({ message: "invalid email format" }, { status: 400 });
        }

        // 3. Validate password length
        if (password.length < 4) {
            return NextResponse.json(
                { message: "password must be at least 4 characters" },
                { status: 400 }
            );
        }

        // 4. Check username uniqueness
        const existingUsernameUser = await User.findOne({
            username: { $regex: new RegExp(`^${escapeRegex(trimmedUsername)}$`, "i") },
        });

        if (existingUsernameUser) {
            // If the user is verified, or belongs to a different email, reject
            if (existingUsernameUser.isEmailVerified !== false || existingUsernameUser.email !== normalizedEmail) {
                return NextResponse.json(
                    { message: "Username already taken" },
                    { status: 409 }
                );
            }
        }

        // 5. Check email uniqueness
        const existingEmailUser = await User.findOne({ email: normalizedEmail });
        if (existingEmailUser && existingEmailUser.isEmailVerified !== false) {
            return NextResponse.json(
                { message: "User with this email already exists" },
                { status: 409 }
            );
        }

        // 6. Hash password
        const hashedPassword = await hashPassword(password);

        // 7. Create or update unverified user record
        const newUserReferralCode = await generateUniqueReferralCode();
        let user = existingEmailUser;
        if (user) {
            user.username = trimmedUsername;
            user.password = hashedPassword;
            user.isEmailVerified = false;
            if (normalizedGender) user.gender = normalizedGender;
            if (referrerUser) user.referredBy = referrerUser._id as mongoose.Types.ObjectId;
            if (!user.referralCode) user.referralCode = newUserReferralCode;
            await user.save();
        } else {
            user = await User.create({
                username: trimmedUsername,
                email: normalizedEmail,
                password: hashedPassword,
                isEmailVerified: false,
                gender: normalizedGender,
                referralCode: newUserReferralCode,
                referredBy: referrerUser ? (referrerUser._id as mongoose.Types.ObjectId) : null,
            });
        }

        // 8. Generate 6-digit OTP
        const otp = crypto.randomInt(100000, 1000000).toString();
        const hashedOtp = await hashPassword(otp);

        // 9. Invalidate previous email verification OTPs for this email
        await OtpVerification.deleteMany({
            email: normalizedEmail,
            $or: [{ purpose: "email_verification" }, { purpose: { $exists: false } }, { purpose: null }],
        });

        // 10. Store hashed OTP with 10-minute expiry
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

        // 11. Send OTP email
        await sendOtpEmail(normalizedEmail, otp, trimmedUsername);

        return NextResponse.json(
            {
                message: "Registration initiated. Verification code sent to your email.",
                email: normalizedEmail,
                username: trimmedUsername,
                gender: user.gender,
            },
            { status: 201 }
        );
    } catch (error) {
        const controllerError = error as Error;
        console.error(`Error in [register]: ${controllerError.message}`);
        return NextResponse.json(
            { message: "Internal server error" },
            { status: 500 }
        );
    }
}

export const POST = withLoggingAndErrorHandling(registerHandler);
