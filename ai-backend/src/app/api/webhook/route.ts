import { NextRequest, NextResponse } from "next/server";
import User from "@/models/User";
import Payment from "@/models/Payment";
import connectDB from "@/helper/connect-db";
import { addRechargeCredits } from "@/helper/credit-helper";

// Type definitions for webhook payload
interface WebhookPaymentData {
    payment_id?: string;
    session_id?: string;
    amount?: number;
    currency?: string;
    status?: string;
    metadata?: {
        username?: string;
        user_id?: string;
        payment_id?: string;
    };
    product_cart?: Array<{
        product_id: string;
        quantity: number;
    }>;
}

export async function POST(req: NextRequest) {
    try {
        await connectDB();

        console.log("📥 Webhook received");

        // Get raw body
        const payload = await req.text();
        console.log("📦 Payload length:", payload.length);

        // Parse webhook payload
        const event = JSON.parse(payload);
        console.log("📋 Event type:", event.type);
        console.log("📋 Event data:", JSON.stringify(event.data, null, 2));

        // Handle different payment events
        switch (event.type) {
            case "payment.cancelled":
                await handlePaymentCancelled(event.data);
                break;
            case "payment.processing":
                await handlePaymentProcessing(event.data);
                break;
            case "payment.failed":
                await handlePaymentFailed(event.data);
                break;
            case "payment.succeeded":
                await handlePaymentSuccess(event.data);
                break;
            default:
                console.log(`ℹ️ Unhandled event type: ${event.type}`);
        }

        // Always return 200 to acknowledge receipt
        return NextResponse.json({ received: true }, { status: 200 });

    } catch (error) {
        console.error("Error processing webhook:", (error as Error).message);
        // Return 200 even on error to prevent retries
        return NextResponse.json({ received: true }, { status: 200 });
    }
}

async function handlePaymentCancelled(data: WebhookPaymentData) {
    try {
        // Try to get payment_id from metadata first, then fallback to other identifiers
        const metadata = data.metadata || {};
        const paymentIdFromMetadata = metadata.payment_id;
        const sessionId = data.session_id;
        const paymentId = data.payment_id;

        let payment;

        // Priority: metadata payment_id > payment_id > session_id
        if (paymentIdFromMetadata) {
            payment = await Payment.findById(paymentIdFromMetadata);
        } else if (paymentId) {
            payment = await Payment.findOne({ paymentId: paymentId });
        } else if (sessionId) {
            payment = await Payment.findOne({ sessionId: sessionId });
        }

        if (!payment) {
            console.error(`Payment not found for cancelled event`);
            return;
        }

        payment.status = "cancelled";
        if (paymentId) payment.paymentId = paymentId;
        await payment.save();

        // Update user's paymentProcessing flag to false
        await User.findByIdAndUpdate(payment.userId, {
            paymentProcessing: false
        });

        console.log(`❌ Payment cancelled: ${payment._id}`);

    } catch (error) {
        console.error("Error handling payment cancelled:", (error as Error).message);
    }
}

async function handlePaymentProcessing(data: WebhookPaymentData) {
    try {
        // Try to get payment_id from metadata first, then fallback to other identifiers
        const metadata = data.metadata || {};
        const paymentIdFromMetadata = metadata.payment_id;
        const sessionId = data.session_id;
        const paymentId = data.payment_id;

        let payment;

        // Priority: metadata payment_id > payment_id > session_id
        if (paymentIdFromMetadata) {
            payment = await Payment.findById(paymentIdFromMetadata);
        } else if (paymentId) {
            payment = await Payment.findOne({ paymentId: paymentId });
        } else if (sessionId) {
            payment = await Payment.findOne({ sessionId: sessionId });
        }

        if (!payment) {
            console.error(`Payment not found for processing event`);
            return;
        }

        payment.status = "processing";
        if (paymentId) payment.paymentId = paymentId;
        await payment.save();

        // Update user's paymentProcessing flag to TRUE
        await User.findByIdAndUpdate(payment.userId, {
            paymentProcessing: true
        });

        console.log(`⏳ Payment processing: ${payment._id}`);

    } catch (error) {
        console.error("Error handling payment processing:", (error as Error).message);
    }
}

async function handlePaymentFailed(data: WebhookPaymentData) {
    try {
        // Try to get payment_id from metadata first, then fallback to other identifiers
        const metadata = data.metadata || {};
        const paymentIdFromMetadata = metadata.payment_id;
        const sessionId = data.session_id;
        const paymentId = data.payment_id;

        let payment;

        // Priority: metadata payment_id > payment_id > session_id
        if (paymentIdFromMetadata) {
            payment = await Payment.findById(paymentIdFromMetadata);
        } else if (paymentId) {
            payment = await Payment.findOne({ paymentId: paymentId });
        } else if (sessionId) {
            payment = await Payment.findOne({ sessionId: sessionId });
        }

        if (!payment) {
            console.error(`Payment not found for failed event`);
            return;
        }

        payment.status = "failed";
        if (paymentId) payment.paymentId = paymentId;
        await payment.save();

        // Update user's paymentProcessing flag to false
        await User.findByIdAndUpdate(payment.userId, {
            paymentProcessing: false
        });

        console.log(`❌ Payment failed: ${payment._id}`);

    } catch (error) {
        console.error("Error handling payment failed:", (error as Error).message);
    }
}

async function handlePaymentSuccess(data: WebhookPaymentData) {
    try {
        // Try to get payment_id from metadata first, then fallback to other identifiers
        const metadata = data.metadata || {};
        const paymentIdFromMetadata = metadata.payment_id;
        const sessionId = data.session_id;
        const paymentId = data.payment_id;

        let payment;

        // Priority: metadata payment_id > payment_id > session_id
        if (paymentIdFromMetadata) {
            payment = await Payment.findById(paymentIdFromMetadata);
        } else if (paymentId) {
            payment = await Payment.findOne({ paymentId: paymentId });
        } else if (sessionId) {
            payment = await Payment.findOne({ sessionId: sessionId });
        }

        if (!payment) {
            console.error(`Payment not found for success event`);
            return;
        }

        // Find and update user
        const user = await User.findById(payment.userId);
        if (!user) {
            console.error(`User not found: ${payment.userId}`);
            return;
        }

        // Add 30-day expiring recharge credits
        const rechargeResult = addRechargeCredits(user, payment.credits, payment.paymentId, 30);
        user.paymentProcessing = false;
        await user.save();

        // Update payment status and expiresAt
        payment.status = "confirmed";
        payment.expiresAt = rechargeResult.expiresAt;
        if (paymentId) payment.paymentId = paymentId;
        await payment.save();

        console.log(`✅ Payment success: User ${payment.username} (${payment.userId}) received ${payment.credits} credits (Valid for 30 days)`);

    } catch (error) {
        console.error("Error handling payment success:", (error as Error).message);
    }
}
