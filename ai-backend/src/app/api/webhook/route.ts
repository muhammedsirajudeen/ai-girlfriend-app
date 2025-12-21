import { NextRequest, NextResponse } from "next/server";
import crypto from "crypto";
import User from "@/models/User";
import connectDB from "@/helper/connect-db";

const WEBHOOK_SECRET = process.env.DODO_WEBHOOK_SECRET;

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
    line_items?: Array<{
        product_id: string;
        quantity: number;
    }>;
}

export async function POST(req: NextRequest) {
    try {
        // Check if webhook secret is configured
        if (!WEBHOOK_SECRET) {
            console.error("DODO_WEBHOOK_SECRET is not configured");
            return NextResponse.json({ error: "Webhook not configured" }, { status: 500 });
        }

        // Get webhook headers
        const webhookId = req.headers.get("webhook-id");
        const webhookTimestamp = req.headers.get("webhook-timestamp");
        const webhookSignature = req.headers.get("webhook-signature");

        if (!webhookId || !webhookTimestamp || !webhookSignature) {
            console.error("Missing webhook headers");
            return NextResponse.json({ error: "Missing headers" }, { status: 401 });
        }

        // Get raw body
        const payload = await req.text();

        // Construct signed message: webhook-id.webhook-timestamp.payload
        const signedMessage = `${webhookId}.${webhookTimestamp}.${payload}`;

        // Compute HMAC SHA256 signature
        const expectedSignature = crypto
            .createHmac("sha256", WEBHOOK_SECRET)
            .update(signedMessage)
            .digest("base64");

        // Extract signature from header (format: "v1,signature")
        const signatureParts = webhookSignature.split(",");
        const receivedSignature = signatureParts.length > 1 ? signatureParts[1] : webhookSignature;

        // Verify signature
        if (receivedSignature !== expectedSignature) {
            console.error("Invalid webhook signature");
            return NextResponse.json({ error: "Invalid signature" }, { status: 401 });
        }

        // Parse webhook payload
        const event = JSON.parse(payload);

        // Handle payment.succeeded event
        if (event.event === "payment.succeeded") {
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
        await connectDB();

        // Extract product_id from line_items
        const lineItems = data.line_items || [];
        if (lineItems.length === 0) {
            console.error("No line items in payment");
            return;
        }

        const productId = lineItems[0].product_id;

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
