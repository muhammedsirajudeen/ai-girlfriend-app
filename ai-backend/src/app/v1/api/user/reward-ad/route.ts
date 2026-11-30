import { NextRequest, NextResponse } from "next/server";
import User, { IUserDocument } from "@/models/User";
import Payment from "@/models/Payment";
import connectDB from "@/helper/connect-db";
import { verifyToken } from "@/helper/jwt-helper";

export async function POST(req: NextRequest) {
    try {
        await connectDB();

        // 1. Verify authentication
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

        // 2. Fetch user
        const user = await User.findById(userId);
        if (!user) {
            return NextResponse.json({ message: "User not found" }, { status: 404 });
        }

        // 3. Grant 0.5 credits for watching an ad
        const rewardCredits = 0.5;
        user.creditBalance = Number(((user.creditBalance || 0) + rewardCredits).toFixed(2));
        await user.save();

        // 4. Record transaction in Payment history for visibility
        await Payment.create({
            userId: user._id,
            username: user.username,
            productId: "rewarded_ad",
            amount: 0,
            currency: "INR",
            status: "confirmed",
            credits: rewardCredits,
            metadata: {
                type: "ad_reward",
                description: "Watched rewarded ad (+0.5 credits)",
                timestamp: new Date(),
            },
        });

        console.log(`🎬 Ad reward granted: User ${user.username} (${user._id}) earned ${rewardCredits} credits. New balance: ${user.creditBalance}`);

        return NextResponse.json(
            {
                message: "Ad reward granted! +0.5 credits added.",
                creditsEarned: rewardCredits,
                creditBalance: user.creditBalance,
            },
            { status: 200 }
        );
    } catch (error) {
        console.error("Error in [reward-ad]:", (error as Error).message);
        return NextResponse.json(
            { message: "Internal server error" },
            { status: 500 }
        );
    }
}
