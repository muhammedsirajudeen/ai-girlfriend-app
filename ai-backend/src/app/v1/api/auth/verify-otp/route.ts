// app/v1/api/auth/verify-otp/route.ts
import { NextRequest, NextResponse } from "next/server";
import User from "@/models/User";
import OtpVerification from "@/models/OtpVerification";
import UserCharacter from "@/models/UserCharacter";
import Payment from "@/models/Payment";
import { verifyPassword } from "@/helper/bcrypt-helper";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import { ensureUserReferralCode, REFERRAL_CONSTANTS } from "@/helper/referral-helper";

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
            $or: [
                { purpose: "email_verification" },
                { purpose: { $exists: false } },
                { purpose: null },
            ],
            used: { $ne: true },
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

        // 7. Activate user & guarantee referral code
        user.isEmailVerified = true;
        await ensureUserReferralCode(user);

        // Check if user was invited via a referral link/code (Network Loop)
        let referralRewardApplied = false;
        if (user.referredBy) {
            const referrer = await User.findById(user.referredBy);
            if (referrer) {
                const referrerBonus = REFERRAL_CONSTANTS.REFERRER_BONUS; // 5.0
                const inviteeBonus = REFERRAL_CONSTANTS.INVITEE_BONUS; // 5.0

                // Award Referrer
                referrer.creditBalance = Number(((referrer.creditBalance || 0) + referrerBonus).toFixed(2));
                referrer.referralCount = (referrer.referralCount || 0) + 1;
                referrer.totalReferralCreditsEarned = Number(
                    ((referrer.totalReferralCreditsEarned || 0) + referrerBonus).toFixed(2)
                );
                await referrer.save();

                // Award Invitee (Bonus welcome credits)
                user.creditBalance = Number(((user.creditBalance || 1.0) + inviteeBonus).toFixed(2));
                referralRewardApplied = true;

                // Record Payment transactions for audit trail
                await Payment.create({
                    userId: referrer._id,
                    username: referrer.username,
                    productId: "referral_network_bonus",
                    amount: 0,
                    currency: "INR",
                    status: "confirmed",
                    credits: referrerBonus,
                    metadata: {
                        type: "referral_referrer_reward",
                        description: `Referral reward: friend ${user.username} joined via your invite link (+${referrerBonus} credits)`,
                        invitedUserId: user._id,
                        invitedUsername: user.username,
                        timestamp: new Date(),
                    },
                });

                await Payment.create({
                    userId: user._id,
                    username: user.username,
                    productId: "referral_welcome_bonus",
                    amount: 0,
                    currency: "INR",
                    status: "confirmed",
                    credits: inviteeBonus,
                    metadata: {
                        type: "referral_invitee_reward",
                        description: `Welcome bonus: joined via invite code from ${referrer.username} (+${inviteeBonus} credits)`,
                        referrerUserId: referrer._id,
                        referrerUsername: referrer.username,
                        timestamp: new Date(),
                    },
                });

                console.log(
                    `🎉 Referral network loop: Referrer ${referrer.username} earned +${referrerBonus} credits, Invitee ${user.username} earned +${inviteeBonus} credits.`
                );
            }
        }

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
                creditBalance: user.creditBalance,
                gender: user.gender,
                referralRewardApplied,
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
