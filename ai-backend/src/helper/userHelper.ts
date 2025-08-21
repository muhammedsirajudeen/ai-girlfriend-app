import User, { IUserDocument } from "@/models/User";
import { NextRequest } from "next/server";
import { verifyToken } from "./jwt-helper";

async function getUserGivenAccessToken(req: NextRequest) {
    const authHeader = req.headers.get("authorization");
    if (!authHeader) {
        return null
    }

    const token = authHeader.split("Bearer ")[1];
    if (!token) {
        return null
    }

    const decoded = await verifyToken(token);
    if (!decoded) {
        return null
    }

    const user = await User.findById((decoded as IUserDocument).id);
    if (!user) {
        return null
    }
    return user

}

export default getUserGivenAccessToken
