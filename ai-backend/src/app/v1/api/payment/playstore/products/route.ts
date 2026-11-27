import { NextResponse } from "next/server";
import { PLAYSTORE_PRODUCTS } from "@/helper/playstore-helper";

export async function GET() {
    const uniqueProducts = [
        {
            productId: "credits_50",
            credits: 50,
            amount: 50,
            title: "50 Credits Pack",
            currency: "INR",
            popular: true,
            discount: "POPULAR",
        },
        {
            productId: "credits_100",
            credits: 100,
            amount: 100,
            title: "100 Credits Pack",
            currency: "INR",
            popular: false,
        },
        {
            productId: "credits_200",
            credits: 200,
            amount: 200,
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
