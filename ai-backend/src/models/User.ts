import mongoose, { Document, Model } from "mongoose";

export interface IUser {
    email?: string;
    isEmailVerified?: boolean;
    username: string;
    password: string;
    creditBalance: number;
    paymentProcessing: boolean;
    gender?: "male" | "female" | string;
    referralCode?: string;
    referredBy?: mongoose.Types.ObjectId;
    referralCount?: number;
    totalReferralCreditsEarned?: number;
    lastShareRewardAt?: Date;
}

// extend mongoose Document to include timestamps too
export interface IUserDocument extends IUser, Document {
    createdAt: Date;
    updatedAt: Date;
}

const userSchema = new mongoose.Schema<IUserDocument>(
    {
        email: {
            type: String,
            unique: true,
            trim: true,
            lowercase: true,
            sparse: true,
            index: true,
        },
        isEmailVerified: {
            type: Boolean,
            default: false,
        },
        username: {
            type: String,
            required: true,
            unique: true,
            trim: true,
            index: true,
        },
        password: {
            type: String,
            required: true,
        },
        creditBalance: {
            type: Number,
            default: 1.00,
            min: 0,
        },
        paymentProcessing: {
            type: Boolean,
            default: false,
        },
        gender: {
            type: String,
            enum: ["male", "female"],
            lowercase: true,
            trim: true,
            sparse: true,
        },
        referralCode: {
            type: String,
            unique: true,
            sparse: true,
            trim: true,
            uppercase: true,
            index: true,
        },
        referredBy: {
            type: mongoose.Schema.Types.ObjectId,
            ref: "User",
            default: null,
        },
        referralCount: {
            type: Number,
            default: 0,
        },
        totalReferralCreditsEarned: {
            type: Number,
            default: 0,
        },
        lastShareRewardAt: {
            type: Date,
        },
    },
    { timestamps: true }
);

// 👇 This way your User model is strongly typed
const User: Model<IUserDocument> =
    mongoose.models.User || mongoose.model<IUserDocument>("User", userSchema);

export default User;
