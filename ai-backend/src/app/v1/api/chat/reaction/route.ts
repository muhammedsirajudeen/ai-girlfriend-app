import { NextRequest, NextResponse } from "next/server";
import Message from "@/models/Chat";
import Report from "@/models/Report";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import getUserGivenAccessToken from "@/helper/userHelper";
import mongoose from "mongoose";

async function reactionHandler(req: NextRequest) {
  try {
    const user = await getUserGivenAccessToken(req);
    const body = await req.json();

    const { messageId, reaction, characterId, characterName, messageText } = body;

    if (!reaction && reaction !== null) {
      return NextResponse.json(
        { message: "Reaction is required" },
        { status: 400 }
      );
    }

    if (reaction && !["like", "dislike"].includes(reaction)) {
      return NextResponse.json(
        { message: "Reaction must be 'like' or 'dislike'" },
        { status: 400 }
      );
    }

    if (messageId && mongoose.Types.ObjectId.isValid(messageId)) {
      await Message.findByIdAndUpdate(messageId, { reaction }).catch((err) =>
        console.warn("Could not update message reaction:", err)
      );
    }

    // Also record feedback entry in Report/Feedback model for analytics & improvement
    if (reaction) {
      await Report.create({
        userId: user?._id || user?.id || null,
        username: user?.username || null,
        userEmail: user?.email || null,
        type: "feedback",
        reason: `Message ${reaction}`,
        reaction: reaction,
        messageId: messageId || null,
        messageText: messageText || null,
        characterId: characterId || null,
        characterName: characterName || null,
        status: "reviewed",
      }).catch((err) => console.warn("Could not record reaction feedback:", err));
    }

    return NextResponse.json(
      { message: "Reaction recorded successfully", reaction },
      { status: 200 }
    );
  } catch (error) {
    console.error("Error recording reaction:", error);
    return NextResponse.json(
      { message: "Failed to record reaction" },
      { status: 500 }
    );
  }
}

export const POST = withLoggingAndErrorHandling(reactionHandler);
