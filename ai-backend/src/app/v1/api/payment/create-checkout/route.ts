import { NextRequest, NextResponse } from "next/server";
import User, { IUserDocument } from "@/models/User";
import connectDB from "@/helper/connect-db";
import { verifyToken } from "@/helper/jwt-helper";

const DODO_PAYMENTS_API_URL = "https://live.dodopayments.com/checkouts";
const DODO_PAYMENTS_KEY = process.env.DODO_PAYMENTS_KEY;

// Valid product IDs
const VALID_PRODUCT_IDS = [
    "pdt_0NUZKUv5mk29axcAcecLT",  // 39 rupee plan
    "pdt_0NUZKar5kN26VvqoSCPW7",  // 99 rupee plan
    "pdt_0NUZKhBEJFZfVhgzJVwD0",  // 199 rupee plan
];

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

        // Add metadata with username for tracking
        if (username && username.trim() !== "") {
            checkoutPayload.metadata = {
                username: username,
                user_id: String(user._id),
            };
        }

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
            return NextResponse.json(
                { message: "Failed to create checkout session", error: errorData },
                { status: response.status }
            );
        }

        const checkoutData = await response.json();

        // Return checkout URL and session ID
        return NextResponse.json({
            checkout_url: checkoutData.checkout_url,
            session_id: checkoutData.session_id,
        }, { status: 200 });

    } catch (error) {
        console.error("Error in [create-checkout]:", (error as Error).message);
        return NextResponse.json({ message: "Internal Server Error" }, { status: 500 });
    }
}
