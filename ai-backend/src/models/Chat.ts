import mongoose, { Schema, Document, Model } from "mongoose";

export interface IMessage extends Document {
    userId: mongoose.Types.ObjectId; // user who sent the message
    from: string;                    // sender's name/username/email
    text: string;                    // text content
    createdAt: Date;
    characterId: mongoose.Types.ObjectId;
    reaction?: string;
    isReported?: boolean;
}



const MessageSchema: Schema<IMessage> = new Schema(
    {
        userId: {
            type: Schema.Types.ObjectId,
            ref: "User",
            required: true,
        },
        from: {
            type: String,
            required: true,
            trim: true,
        },
        text: {
            type: String,
            required: true,
            trim: true,
        },
        characterId: {
            type: Schema.Types.ObjectId,
            ref: "UserCharacter",
            required: true
        },
        reaction: {
            type: String,
            enum: ["like", "dislike", null],
            default: null,
        },
        isReported: {
            type: Boolean,
            default: false,
        }
    },
    { timestamps: { createdAt: true, updatedAt: false } } // only createdAt
);

MessageSchema.index({ userId: 1, characterId: 1, createdAt: 1 });
MessageSchema.index({ userId: 1, characterId: 1, createdAt: -1 });

const Message: Model<IMessage> =
    mongoose.models.Message || mongoose.model<IMessage>("Message", MessageSchema);

export default Message;
