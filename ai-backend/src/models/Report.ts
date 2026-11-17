import mongoose, { Schema, Document, Model } from "mongoose";

export interface IReport extends Document {
  userId?: mongoose.Types.ObjectId;
  username?: string;
  userEmail?: string;
  type: "offensive_content" | "bug" | "feedback";
  reason?: string;
  description?: string;
  characterId?: string;
  characterName?: string;
  messageId?: string;
  messageText?: string;
  reaction?: string;
  status: "pending" | "reviewed" | "resolved" | "dismissed";
  createdAt: Date;
  updatedAt: Date;
}

const ReportSchema: Schema<IReport> = new Schema(
  {
    userId: {
      type: Schema.Types.ObjectId,
      ref: "User",
      required: false,
    },
    username: {
      type: String,
      trim: true,
    },
    userEmail: {
      type: String,
      trim: true,
    },
    type: {
      type: String,
      enum: ["offensive_content", "bug", "feedback"],
      default: "offensive_content",
      required: true,
    },
    reason: {
      type: String,
      trim: true,
    },
    description: {
      type: String,
      trim: true,
    },
    characterId: {
      type: String,
      trim: true,
    },
    characterName: {
      type: String,
      trim: true,
    },
    messageId: {
      type: String,
      trim: true,
    },
    messageText: {
      type: String,
      trim: true,
    },
    reaction: {
      type: String,
      enum: ["like", "dislike", null],
    },
    status: {
      type: String,
      enum: ["pending", "reviewed", "resolved", "dismissed"],
      default: "pending",
    },
  },
  { timestamps: true }
);

const Report: Model<IReport> =
  mongoose.models.Report || mongoose.model<IReport>("Report", ReportSchema);

export default Report;
