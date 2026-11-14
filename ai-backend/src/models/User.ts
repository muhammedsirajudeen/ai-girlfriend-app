import mongoose, { Document, Model } from "mongoose";

export interface IUser {
    email?: string;
    isEmailVerified?: boolean;
    username: string;
    password: string;
    creditBalance: number;
    paymentProcessing: boolean;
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
    },
    { timestamps: true }
);

// 👇 This way your User model is strongly typed
const User: Model<IUserDocument> =
    mongoose.models.User || mongoose.model<IUserDocument>("User", userSchema);

export default User;
