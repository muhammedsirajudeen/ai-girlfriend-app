import mongoose, { Document, Model, Schema } from "mongoose";

export interface IOtpVerification {
    email: string;
    purpose?: "email_verification" | "password_reset";
    hashedOtp: string;
    expiresAt: Date;
    attempts: number;
    maxAttempts: number;
    lastResentAt: Date;
    used: boolean;
}

export interface IOtpVerificationDocument extends IOtpVerification, Document {
    createdAt: Date;
    updatedAt: Date;
}

const otpVerificationSchema = new Schema<IOtpVerificationDocument>(
    {
        email: {
            type: String,
            required: true,
            lowercase: true,
            trim: true,
            index: true,
        },
        purpose: {
            type: String,
            enum: ["email_verification", "password_reset"],
            default: "email_verification",
            index: true,
        },
        hashedOtp: {
            type: String,
            required: true,
        },
        expiresAt: {
            type: Date,
            required: true,
            index: { expires: 0 }, // Automatically expire documents when expiresAt is reached
        },
        attempts: {
            type: Number,
            default: 0,
        },
        maxAttempts: {
            type: Number,
            default: 5,
        },
        lastResentAt: {
            type: Date,
            default: Date.now,
        },
        used: {
            type: Boolean,
            default: false,
        },
    },
    { timestamps: true }
);

if (mongoose.models.OtpVerification) {
    delete (mongoose.models as any).OtpVerification;
}

const OtpVerification: Model<IOtpVerificationDocument> =
    mongoose.model<IOtpVerificationDocument>("OtpVerification", otpVerificationSchema);

export default OtpVerification;
