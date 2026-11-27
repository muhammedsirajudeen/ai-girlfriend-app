import { NextRequest, NextResponse } from "next/server";
import User, { IUserDocument } from "@/models/User";
import Payment from "@/models/Payment";
import connectDB from "@/helper/connect-db";
import { verifyToken } from "@/helper/jwt-helper";

const DODO_PAYMENTS_API_URL = "https://live.dodopayments.com/checkouts";
const DODO_PAYMENTS_KEY = process.env.DODO_PAYMENTS_KEY;

// Valid product IDs with credit mapping
const PRODUCT_CONFIG: Record<string, { credits: number; amount: number }> = {
    "pdt_0NUZKUv5mk29axcAcecLT": { credits: 50, amount: 50 },   // 50 rupee plan
    "pdt_0NUZKar5kN26VvqoSCPW7": { credits: 100, amount: 100 },  // 100 rupee plan
    "pdt_0NUZKhBEJFZfVhgzJVwD0": { credits: 200, amount: 200 }, // 200 rupee plan
};

const VALID_PRODUCT_IDS = Object.keys(PRODUCT_CONFIG);

export async function POST(req: NextRequest) {
    try {
        await connectDB();

        // Verify authentication
        const authHeader = req.headers.get("authorization");
        if (!authHeader) {
            return NextResponse.json({ message: "Token is required" }, { status: 401 });
        }

        const token = authHeader.split("Bearer ")[1];
        if (!token) {
            return NextResponse.json({ message: "Token is required" }, { status: 401 });
        }

        const decoded = await verifyToken(token);
        if (!decoded) {
            return NextResponse.json({ message: "Invalid token" }, { status: 401 });
        }

        const user = await User.findById((decoded as IUserDocument).id);
        if (!user) {
            return NextResponse.json({ message: "User not found" }, { status: 404 });
        }

        // Parse request body
        const body = await req.json();
        const { product_id, username } = body;

        // Validate product_id
        if (!product_id) {
            return NextResponse.json({ message: "product_id is required" }, { status: 400 });
        }

        if (!VALID_PRODUCT_IDS.includes(product_id)) {
            return NextResponse.json({ message: "Invalid product_id" }, { status: 400 });
        }

        // Check if DODO_PAYMENTS_KEY is configured
        if (!DODO_PAYMENTS_KEY) {
            console.error("DODO_PAYMENTS_KEY is not configured in environment variables");
            return NextResponse.json({ message: "Payment service not configured" }, { status: 500 });
        }

        // Get product configuration
        const productConfig = PRODUCT_CONFIG[product_id];

        // Create payment record in database FIRST (before calling Dodo Payments)
        const payment = await Payment.create({
            userId: user._id,
            username: username || user.username,
            productId: product_id,
            amount: productConfig.amount,
            currency: "INR",
            status: "created",
            credits: productConfig.credits,
            metadata: {},
        });

        console.log(`✅ Payment record created: ${payment._id} for user ${user.username}`);

        // Prepare checkout session payload
        const checkoutPayload: Record<string, unknown> = {
            product_cart: [
                {
                    product_id: product_id,
                    quantity: 1,
                }
            ],
            billing_currency: "INR",
        };

        // Add metadata with username and payment_id for tracking
        checkoutPayload.metadata = {
            username: username || user.username,
            user_id: String(user._id),
            payment_id: String(payment._id), // Include payment ID for webhook tracking
        };

        // Call Dodo Payments API
        const response = await fetch(DODO_PAYMENTS_API_URL, {
            method: "POST",
            headers: {
                "Authorization": `Bearer ${DODO_PAYMENTS_KEY}`,
                "Content-Type": "application/json",
            },
            body: JSON.stringify(checkoutPayload),
        });

        if (!response.ok) {
            const errorData = await response.json();
            console.error("Dodo Payments API error:", errorData);

            // Delete the payment record since checkout creation failed
            await Payment.findByIdAndDelete(payment._id);

            return NextResponse.json(
                { message: "Failed to create checkout session", error: errorData },
                { status: response.status }
            );
        }

        const checkoutData = await response.json();

        // Update payment record with session_id and checkout_url
        payment.sessionId = checkoutData.session_id;
        payment.metadata = {
            checkout_url: checkoutData.checkout_url,
        };
        await payment.save();

        console.log(`✅ Payment updated with session_id: ${checkoutData.session_id}`);

        // Return checkout URL and session ID
        return NextResponse.json({
            checkout_url: checkoutData.checkout_url,
            session_id: checkoutData.session_id,
            payment_id: payment._id,
        }, { status: 200 });

    } catch (error) {
        console.error("Error in [create-checkout]:", (error as Error).message);
        return NextResponse.json({ message: "Internal Server Error" }, { status: 500 });
    }
}
