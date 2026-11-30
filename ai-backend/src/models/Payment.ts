import mongoose, { Document, Model } from "mongoose";

export interface IPayment {
    userId: mongoose.Types.ObjectId;
    username: string;
    productId: string;
    sessionId?: string;
    paymentId?: string;
    amount: number;
    currency: string;
    status: "created" | "processing" | "failed" | "cancelled" | "confirmed";
    credits: number;
    expiresAt?: Date;
    metadata?: Record<string, unknown>;
}

export interface IPaymentDocument extends IPayment, Document {
    createdAt: Date;
    updatedAt: Date;
}

const paymentSchema = new mongoose.Schema<IPaymentDocument>(
    {
        userId: {
            type: mongoose.Schema.Types.ObjectId,
            ref: "User",
            required: true,
            index: true,
        },
        username: {
            type: String,
            required: true,
        },
        productId: {
            type: String,
            required: true,
        },
        sessionId: {
            type: String,
            required: false,
            index: true,
        },
        paymentId: {
            type: String,
            index: true,
        },
        amount: {
            type: Number,
            required: true,
        },
        currency: {
            type: String,
            default: "INR",
        },
        status: {
            type: String,
            enum: ["created", "processing", "failed", "cancelled", "confirmed"],
            default: "created",
            required: true,
        },
        credits: {
            type: Number,
            required: true,
        },
        expiresAt: {
            type: Date,
            index: true,
        },
        metadata: {
            type: mongoose.Schema.Types.Mixed,
        },
    },
    { timestamps: true }
);

const Payment: Model<IPaymentDocument> =
    mongoose.models.Payment || mongoose.model<IPaymentDocument>("Payment", paymentSchema);

export default Payment;
