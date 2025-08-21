import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import { verifyToken } from "@/helper/jwt-helper";
import User, { IUserDocument } from "@/models/User";
import UserCharacter from "@/models/UserCharacter";
import { NextRequest, NextResponse } from "next/server";

export async function getUserGivenAccessToken(req: NextRequest) {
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

async function getUserCharacters(req: NextRequest) {
    try {
        const user = await getUserGivenAccessToken(req)
        if (!user) {
            return NextResponse.json({ message: "user is unauthorized" }, { status: 401 })
        }
        const characters = await UserCharacter.find({ userid: user.id })
        console.log("the characters are", characters)
        return NextResponse.json({ message: "success", characters: characters }, { status: 200 })
    } catch (error) {
        const controllerError = error as Error
        console.log(`Error in [UserCharacters] [GET] ${controllerError.message}`)
        return NextResponse.json({ message: "Internal server error occured" }, { status: 500 })
    }
}

export const GET = withLoggingAndErrorHandling(getUserCharacters);