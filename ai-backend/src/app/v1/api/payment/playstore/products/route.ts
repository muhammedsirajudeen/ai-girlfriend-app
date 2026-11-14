import { NextResponse } from "next/server";
import { PLAYSTORE_PRODUCTS } from "@/helper/playstore-helper";

export async function GET() {
    const uniqueProducts = [
        {
            productId: "credits_50",
            credits: 50,
            amount: 39,
            title: "50 Credits Pack",
            currency: "INR",
            popular: true,
            discount: "22% OFF",
        },
        {
            productId: "credits_100",
            credits: 100,
            amount: 99,
            title: "100 Credits Pack",
            currency: "INR",
            popular: false,
        },
        {
            productId: "credits_200",
            credits: 200,
            amount: 199,
            title: "200 Credits Pack",
            currency: "INR",
            popular: false,
        },
    ];

    return NextResponse.json(
        {
            products: uniqueProducts,
            supportedProductIds: Object.keys(PLAYSTORE_PRODUCTS),
        },
        { status: 200 }
    );
}
