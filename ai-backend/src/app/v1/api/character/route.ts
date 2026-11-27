import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import getUserGivenAccessToken from "@/helper/userHelper";
import UserCharacter from "@/models/UserCharacter";
import { NextRequest, NextResponse } from "next/server";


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