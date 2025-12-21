import { NextRequest, NextResponse } from "next/server";
import Payment from "@/models/Payment";
import connectDB from "@/helper/connect-db";
import { verifyToken } from "@/helper/jwt-helper";
import { IUserDocument } from "@/models/User";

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

        // Get pagination parameters
        const { searchParams } = new URL(req.url);
        const limit = parseInt(searchParams.get("limit") || "20");
        const offset = parseInt(searchParams.get("offset") || "0");

        // Fetch payments for the user
        const payments = await Payment.find({ userId })
            .sort({ createdAt: -1 })
            .skip(offset)
            .limit(limit)
            .select("-__v");

        // Get total count
        const total = await Payment.countDocuments({ userId });

        return NextResponse.json({
            payments,
            pagination: {
                total,
                limit,
                offset,
                hasMore: offset + limit < total,
            },
        }, { status: 200 });

    } catch (error) {
        console.error("Error fetching transactions:", (error as Error).message);
        return NextResponse.json({ message: "Internal Server Error" }, { status: 500 });
    }
}
