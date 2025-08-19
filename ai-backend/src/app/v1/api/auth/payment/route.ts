import { NextRequest, NextResponse } from "next/server";
import User, { IUserDocument } from "@/models/User"; // adjust import path
import connectDB from "@/helper/connect-db";
import { verifyToken } from "@/helper/jwt-helper";

export async function PUT(req: NextRequest) {
    try {
        await connectDB();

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

        const user = await User.findById((decoded as IUserDocument).id);
        if (!user) {
            return NextResponse.json({ message: "User not found" }, { status: 404 });
        }

        user.paymentProcessing = true;
        await user.save();

        return NextResponse.json({ message: "success" }, { status: 200 });
    } catch (error) {
        console.error("Error in [payment]", (error as Error).message);
        return NextResponse.json({ message: "Internal Server Error" }, { status: 500 });
    }
}
