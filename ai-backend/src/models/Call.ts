import mongoose, { Document, Schema, Model } from "mongoose";

export interface ICall {
    userId: mongoose.Types.ObjectId;
    username: string;
    characterId?: string;
    characterName?: string;
    recipientPhoneNumber: string;
    bolnaAgentId: string;
    bolnaExecutionId?: string;
    status: "initiated" | "ringing" | "in-progress" | "completed" | "failed";
    startedAt: Date;
    endedAt?: Date;
    durationSeconds?: number;
    durationMinutes?: number;
    creditsDeducted?: number;
    ratePerMinute?: number;
    metadata?: Record<string, unknown>;
}

export interface ICallDocument extends ICall, Document {
    createdAt: Date;
    updatedAt: Date;
}

const callSchema = new Schema<ICallDocument>(
    {
        userId: {
            type: Schema.Types.ObjectId,
            ref: "User",
            required: true,
            index: true,
        },
        username: {
            type: String,
            required: true,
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
        recipientPhoneNumber: {
            type: String,
            required: true,
            trim: true,
            index: true,
        },
        bolnaAgentId: {
            type: String,
            required: true,
            trim: true,
        },
        bolnaExecutionId: {
            type: String,
            trim: true,
            index: true,
        },
        status: {
            type: String,
            enum: ["initiated", "ringing", "in-progress", "completed", "failed"],
            default: "initiated",
            index: true,
        },
        startedAt: {
            type: Date,
            default: Date.now,
        },
        endedAt: {
            type: Date,
        },
        durationSeconds: {
            type: Number,
            default: 0,
        },
        durationMinutes: {
            type: Number,
            default: 0,
        },
        creditsDeducted: {
            type: Number,
            default: 0,
        },
        ratePerMinute: {
            type: Number,
            default: 2, // 2 credits per minute standard
        },
        metadata: {
            type: Schema.Types.Mixed,
            default: {},
        },
    },
    {
        timestamps: true,
    }
);

const Call: Model<ICallDocument> =
    mongoose.models.Call || mongoose.model<ICallDocument>("Call", callSchema);

export default Call;
