// app/api/auth/verify/route.ts
import { NextRequest, NextResponse } from "next/server";
import { verifyToken } from "@/helper/jwt-helper";
import User, { IUserDocument } from "@/models/User";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import { getCreditExpiryInfo, checkAndExpireCredits } from "@/helper/credit-helper";

async function verifyHandler(req: NextRequest) {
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

    const user = await User.findById((decoded as IUserDocument).id).select("-password");
    if (!user) {
        console.log("user not found")
        return NextResponse.json({ message: "User not found" }, { status: 404 });
    }

    const { hasExpired } = checkAndExpireCredits(user);
    if (hasExpired) {
        await user.save();
    }

    const expiryInfo = getCreditExpiryInfo(user);

    const userObj = user.toObject();
    (userObj as any).expiryDaysRemaining = expiryInfo.expiryDaysRemaining;
    (userObj as any).expiringCredits = expiryInfo.expiringCredits;
    (userObj as any).nextCreditExpiryDate = expiryInfo.nextCreditExpiryDate;
    (userObj as any).expiringBatches = expiryInfo.expiringBatches;

    return NextResponse.json(
        { message: "success", user: userObj },
        { status: 200 }
    );
}

// ✅ must be a named export in Next.js
export const GET = withLoggingAndErrorHandling(verifyHandler);
