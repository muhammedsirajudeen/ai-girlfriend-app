import { NextRequest, NextResponse } from "next/server";
import User, { IUserDocument } from "@/models/User";
import Payment from "@/models/Payment";
import connectDB from "@/helper/connect-db";
import { verifyToken } from "@/helper/jwt-helper";
import { REFERRAL_CONSTANTS } from "@/helper/referral-helper";

export async function POST(req: NextRequest) {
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

        // 2. Check 24h cooldown
        const now = Date.now();
        if (user.lastShareRewardAt) {
            const lastClaimTime = new Date(user.lastShareRewardAt).getTime();
            const elapsed = now - lastClaimTime;
            if (elapsed < REFERRAL_CONSTANTS.SHARE_COOLDOWN_MS) {
                const remainingHours = Math.ceil((REFERRAL_CONSTANTS.SHARE_COOLDOWN_MS - elapsed) / (1000 * 60 * 60));
                const nextShareClaimAt = new Date(lastClaimTime + REFERRAL_CONSTANTS.SHARE_COOLDOWN_MS).toISOString();
                return NextResponse.json(
                    {
                        message: `Daily share reward already claimed. You can claim again in ${remainingHours} hour(s).`,
                        nextShareClaimAt,
                    },
                    { status: 429 }
                );
            }
        }

        // 3. Grant share bonus
        const shareBonus = REFERRAL_CONSTANTS.DAILY_SHARE_BONUS; // 1.0
        user.creditBalance = Number(((user.creditBalance || 0) + shareBonus).toFixed(2));
        user.lastShareRewardAt = new Date();
        await user.save();

        // 4. Audit transaction in Payment history
        await Payment.create({
            userId: user._id,
            username: user.username,
            productId: "daily_share_boost",
            amount: 0,
            currency: "INR",
            status: "confirmed",
            credits: shareBonus,
            metadata: {
                type: "daily_share_reward",
                description: `Shared Arikil with friends (+${shareBonus} credit)`,
                timestamp: new Date(),
            },
        });

        const nextClaim = new Date(Date.now() + REFERRAL_CONSTANTS.SHARE_COOLDOWN_MS).toISOString();

        console.log(`📤 Share reward claimed: User ${user.username} earned ${shareBonus} credit. New balance: ${user.creditBalance}`);

        return NextResponse.json(
            {
                message: `Shared successfully! +${shareBonus} credit added to your balance.`,
                creditsEarned: shareBonus,
                creditBalance: user.creditBalance,
                nextShareClaimAt: nextClaim,
            },
            { status: 200 }
        );
    } catch (error) {
        console.error("Error in [POST /user/referral/claim-share]:", (error as Error).message);
        return NextResponse.json({ message: "Internal Server Error" }, { status: 500 });
    }
}
