import { NextRequest, NextResponse } from "next/server";
import User, { IUserDocument } from "@/models/User";
import connectDB from "@/helper/connect-db";
import { verifyToken } from "@/helper/jwt-helper";
import { ensureUserReferralCode, REFERRAL_CONSTANTS } from "@/helper/referral-helper";

export async function GET(req: NextRequest) {
    try {
        await connectDB();

        // 1. Verify token
        const authHeader = req.headers.get("authorization");
        if (!authHeader) {
            return NextResponse.json({ message: "Token is required" }, { status: 401 });
        }

        const token = authHeader.split("Bearer ")[1];
        if (!token) {
            return NextResponse.json({ message: "Token is required" }, { status: 401 });
        }

        const decoded = await verifyToken(token);
        if (!decoded) {
            return NextResponse.json({ message: "Invalid token" }, { status: 401 });
        }

        const userId = (decoded as IUserDocument).id;
        const user = await User.findById(userId);
        if (!user) {
            return NextResponse.json({ message: "User not found" }, { status: 404 });
        }

        // 2. Ensure referral code exists for this user
        const referralCode = await ensureUserReferralCode(user);

        // 3. Fetch referred friends
        const referredFriends = await User.find({ referredBy: user._id })
            .select("username createdAt isEmailVerified")
            .sort({ createdAt: -1 })
            .limit(20);

        // 4. Calculate daily share reward eligibility (24h cooldown)
        const now = Date.now();
        let canClaimDailyShare = true;
        let nextShareClaimAt: string | null = null;

        if (user.lastShareRewardAt) {
            const lastClaimTime = new Date(user.lastShareRewardAt).getTime();
            const elapsed = now - lastClaimTime;
            if (elapsed < REFERRAL_CONSTANTS.SHARE_COOLDOWN_MS) {
                canClaimDailyShare = false;
                nextShareClaimAt = new Date(lastClaimTime + REFERRAL_CONSTANTS.SHARE_COOLDOWN_MS).toISOString();
            }
        }

        const appBaseUrl = process.env.APP_BASE_URL || "https://arikil.ai";
        const referralLink = `${appBaseUrl}/invite?ref=${referralCode}`;

        return NextResponse.json(
            {
                referralCode,
                referralLink,
                creditBalance: user.creditBalance,
                referralCount: user.referralCount || 0,
                totalReferralCreditsEarned: user.totalReferralCreditsEarned || 0,
                rewardPerReferral: REFERRAL_CONSTANTS.REFERRER_BONUS,
                inviteeBonus: REFERRAL_CONSTANTS.INVITEE_BONUS,
                dailyShareBonus: REFERRAL_CONSTANTS.DAILY_SHARE_BONUS,
                canClaimDailyShare,
                nextShareClaimAt,
                recentReferrals: referredFriends.map((friend) => ({
                    username: friend.username,
                    isVerified: friend.isEmailVerified,
                    joinedAt: friend.createdAt,
                    creditsEarned: friend.isEmailVerified ? REFERRAL_CONSTANTS.REFERRER_BONUS : 0,
                })),
            },
            { status: 200 }
        );
    } catch (error) {
        console.error("Error in [GET /user/referral]:", (error as Error).message);
        return NextResponse.json({ message: "Internal Server Error" }, { status: 500 });
    }
}
