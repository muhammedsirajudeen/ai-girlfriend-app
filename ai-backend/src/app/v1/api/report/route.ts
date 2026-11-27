import { NextRequest, NextResponse } from "next/server";
import Report from "@/models/Report";
import Message from "@/models/Chat";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import getUserGivenAccessToken from "@/helper/userHelper";
import mongoose from "mongoose";

async function reportHandler(req: NextRequest) {
  try {
    const user = await getUserGivenAccessToken(req);
    const body = await req.json();

    const {
      type = "offensive_content",
      reason,
      description,
      characterId,
      characterName,
      messageId,
      messageText,
      reaction,
      email,
    } = body;

    // Validate type
    const validTypes = ["offensive_content", "bug", "feedback"];
    const reportType = validTypes.includes(type) ? type : "offensive_content";

    // Validate that some details are provided
    if (!reason && !description && !messageText && !reaction) {
      return NextResponse.json(
        { message: "Report details are required" },
        { status: 400 }
      );
    }

    // If messageId is valid, update Message document if appropriate
    if (messageId && mongoose.Types.ObjectId.isValid(messageId)) {
      const updateData: { isReported?: boolean; reaction?: string } = {};
      if (reportType === "offensive_content") {
        updateData.isReported = true;
      }
      if (reaction !== undefined) {
        updateData.reaction = reaction;
      }
      if (Object.keys(updateData).length > 0) {
        await Message.findByIdAndUpdate(messageId, updateData).catch((err) =>
          console.warn("Could not update message metadata:", err)
        );
      }
    }

    const report = await Report.create({
      userId: user?._id || user?.id || null,
      username: user?.username || null,
      userEmail: email || user?.email || null,
      type: reportType,
      reason: reason || (reportType === "bug" ? "Bug Report" : "Offensive AI Content"),
      description: description || "",
      characterId: characterId || null,
      characterName: characterName || null,
      messageId: messageId || null,
      messageText: messageText || null,
      reaction: reaction || null,
      status: "pending",
    });

    return NextResponse.json(
      {
        message: "Report submitted successfully",
        reportId: report._id,
      },
      { status: 201 }
    );
  } catch (error) {
    console.error("Error submitting report:", error);
    return NextResponse.json(
      { message: "Failed to submit report" },
      { status: 500 }
    );
  }
}

export const POST = withLoggingAndErrorHandling(reportHandler);
