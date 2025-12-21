import { NextRequest, NextResponse } from "next/server";
import User from "@/models/User";
import connectDB from "@/helper/connect-db";

// Credit mapping based on product IDs
const CREDIT_MAPPING: Record<string, number> = {
    "pdt_0NUZKUv5mk29axcAcecLT": 50,   // 39 rupee plan
    "pdt_0NUZKar5kN26VvqoSCPW7": 100,  // 99 rupee plan
    "pdt_0NUZKhBEJFZfVhgzJVwD0": 200,  // 199 rupee plan
};

// Type definitions for webhook payload
interface WebhookPaymentData {
    payment_id?: string;
    amount?: number;
    currency?: string;
    status?: string;
    metadata?: {
        username?: string;
        user_id?: string;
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
        console.log("📦 Full payload:", payload);

        // Parse webhook payload
        const event = JSON.parse(payload);
        console.log("📋 Event type:", event.type);
        console.log("📋 Full event data:", JSON.stringify(event, null, 2));

        // Handle payment.succeeded event
        if (event.type === "payment.succeeded") {
            await handlePaymentSuccess(event.data);
        }

        // Always return 200 to acknowledge receipt
        return NextResponse.json({ received: true }, { status: 200 });

    } catch (error) {
        console.error("Error processing webhook:", (error as Error).message);
        // Return 200 even on error to prevent retries
        return NextResponse.json({ received: true }, { status: 200 });
    }
}

async function handlePaymentSuccess(data: WebhookPaymentData) {
    try {
        // Extract product_id from product_cart
        const productCart = data.product_cart || [];
        if (productCart.length === 0) {
            console.error("No product_cart in payment");
            return;
        }

        const productId = productCart[0].product_id;

        // Get credit amount for this product
        const creditAmount = CREDIT_MAPPING[productId];
        if (!creditAmount) {
            console.error(`Unknown product_id: ${productId}`);
            return;
        }

        // Extract metadata
        const metadata = data.metadata || {};
        const userId = metadata.user_id;
        const username = metadata.username;

        if (!userId) {
            console.error("No user_id in metadata");
            return;
        }

        // Find and update user
        const user = await User.findById(userId);
        if (!user) {
            console.error(`User not found: ${userId}`);
            return;
        }

        // Update credits and payment processing flag
        user.creditBalance += creditAmount;
        user.paymentProcessing = false;
        await user.save();

        console.log(`✅ Payment success: User ${username} (${userId}) received ${creditAmount} credits`);

    } catch (error) {
        console.error("Error handling payment success:", (error as Error).message);
    }
}
