import { NextRequest, NextResponse } from "next/server";
import User from "@/models/User";
import connectDB from "@/helper/connect-db";
import { verifyToken } from "@/helper/jwt-helper";
import { IUserDocument } from "@/models/User";
import { getCreditExpiryInfo, checkAndExpireCredits } from "@/helper/credit-helper";

export async function GET(req: NextRequest) {
    try {
        await connectDB();

        // Verify authentication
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

        // Fetch user from database
        const user = await User.findById(userId).select("creditBalance paymentProcessing creditBatches");
        if (!user) {
            return NextResponse.json({ message: "User not found" }, { status: 404 });
        }

        const { hasExpired } = checkAndExpireCredits(user);
        if (hasExpired) {
            await user.save();
        }

        const expiryInfo = getCreditExpiryInfo(user);

        return NextResponse.json({
            creditBalance: user.creditBalance,
            paymentProcessing: user.paymentProcessing,
            expiryDaysRemaining: expiryInfo.expiryDaysRemaining,
            expiringCredits: expiryInfo.expiringCredits,
            nextCreditExpiryDate: expiryInfo.nextCreditExpiryDate,
            expiringBatches: expiryInfo.expiringBatches,
        }, { status: 200 });

    } catch (error) {
        console.error("Error refreshing credits:", (error as Error).message);
        return NextResponse.json({ message: "Internal Server Error" }, { status: 500 });
    }
}
