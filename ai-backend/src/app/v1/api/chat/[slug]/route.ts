import { NextRequest, NextResponse } from "next/server"
import Message from "@/models/Chat"
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator"
import getUserGivenAccessToken from "@/helper/userHelper"

async function getChat(req: NextRequest) {
    try {
        const user = await getUserGivenAccessToken(req)
        if (!user) {
            return NextResponse.json({ message: "user is unauthorized" }, { status: 401 })
        }

        // --- extract slug (characterId) from URL ---
        const { pathname } = req.nextUrl
        const parts = pathname.split("/").filter(Boolean)
        const characterId = parts[parts.length - 1]

        if (!characterId) {
            return NextResponse.json({ message: "characterId is required" }, { status: 400 })
        }

        // --- fetch messages for that character ---
        const messages = await Message.find({ characterId, userId: user.id })
            .sort({ createdAt: 1 })
            .lean()
            .exec()

        return NextResponse.json({ message: "success", chats: messages }, { status: 200 })
    } catch (error) {
        const controllerError = error as Error
        console.log(`Error in [chat] get ${controllerError.message}`)
        return NextResponse.json({ message: "Internal server error" }, { status: 500 })
    }
}

export const GET = withLoggingAndErrorHandling(getChat)
