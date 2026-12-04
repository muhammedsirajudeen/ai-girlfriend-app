import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import getUserGivenAccessToken from "@/helper/userHelper";
import UserCharacter from "@/models/UserCharacter";
import { deductCredits, expireCreditsIfNeeded } from "@/helper/credit-helper";
import { NextRequest, NextResponse } from "next/server";

async function updateCharacterTraits(req: NextRequest) {
    try {
        const user = await getUserGivenAccessToken(req)
        if (!user) {
            return NextResponse.json({ message: "Unauthorized user" }, { status: 401 })
        }
        await expireCreditsIfNeeded(user);
        if (!user.creditBalance || user.creditBalance < 1) {
            return NextResponse.json({ message: "Recharge your credits" }, { status: 402 })
        }
        const { pathname } = req.nextUrl
        const parts = pathname.split("/") // e.g. /api/chat/123
        const characterId = parts[parts.length - 1] // "123"
        console.log("the character is", characterId)
        // Access the slug here 👇

        const body = await req.json()
        console.log("Body:", body)

        const character = await UserCharacter.findById(characterId)
        if (!character) {
            return NextResponse.json({ message: "character not found" }, { status: 404 })
        }
        if (character.userid.toHexString() !== user.id) {
            return NextResponse.json({ message: "character does not belong to user" }, { status: 401 })
        }
        character.characterName = body.characterName
        character.tags = body.tags ?? character.tags
        if (!deductCredits(user, 1)) {
            return NextResponse.json({ message: "Recharge your credits" }, { status: 402 })
        }
        await user.save()
        await character.save()
        return NextResponse.json({ message: "success" }, { status: 200 })
    } catch (error) {
        console.log("error in [CharacterUpdate]", error)
        return NextResponse.json({ message: "Internal Server error" }, { status: 500 })
    }
}

// export handlers
export const PUT = withLoggingAndErrorHandling(updateCharacterTraits);
