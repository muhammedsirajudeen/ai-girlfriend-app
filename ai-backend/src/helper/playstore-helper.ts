import Payment, { IPaymentDocument } from "@/models/Payment";

export interface PlayStoreProductConfig {
    productId: string;
    credits: number;
    amount: number;
    title: string;
}

export const PLAYSTORE_PRODUCTS: Record<string, { credits: number; amount: number; title: string }> = {
    "credits_50": { credits: 50, amount: 50, title: "50 Credits Pack" },
    "credits_100": { credits: 100, amount: 100, title: "100 Credits Pack" },
    "credits_200": { credits: 200, amount: 200, title: "200 Credits Pack" },
    // Amount-based aliases (50, 100, 200 and legacy 39, 99, 199)
    "credits_50_plan": { credits: 50, amount: 50, title: "50 Credits Pack" },
    "credits_100_plan": { credits: 100, amount: 100, title: "100 Credits Pack" },
    "credits_200_plan": { credits: 200, amount: 200, title: "200 Credits Pack" },
    "credits_39": { credits: 50, amount: 50, title: "50 Credits Pack" },
    "credits_99": { credits: 100, amount: 100, title: "100 Credits Pack" },
    "credits_199": { credits: 200, amount: 200, title: "200 Credits Pack" },
    // Package-prefixed aliases
    "com.ciltriq.arikil.credits_50": { credits: 50, amount: 50, title: "50 Credits Pack" },
    "com.ciltriq.arikil.credits_100": { credits: 100, amount: 100, title: "100 Credits Pack" },
    "com.ciltriq.arikil.credits_200": { credits: 200, amount: 200, title: "200 Credits Pack" },
    // Legacy Dodo IDs mapping for backward compatibility
    "pdt_0NUZKUv5mk29axcAcecLT": { credits: 50, amount: 50, title: "50 Credits Pack" },
    "pdt_0NUZKar5kN26VvqoSCPW7": { credits: 100, amount: 100, title: "100 Credits Pack" },
    "pdt_0NUZKhBEJFZfVhgzJVwD0": { credits: 200, amount: 200, title: "200 Credits Pack" },
};

/**
 * Resolves a product identifier to its standardized configuration.
 */
export function resolvePlayStoreProduct(productId: string): PlayStoreProductConfig | null {
    const config = PLAYSTORE_PRODUCTS[productId];
    if (!config) return null;
    return {
        productId,
        credits: config.credits,
        amount: config.amount,
        title: config.title,
    };
}

/**
 * Checks if a purchase token or order ID has already been verified and credited.
 * Prevents double crediting / replay attacks.
 */
export async function findExistingPurchase(
    orderId?: string,
    purchaseToken?: string
): Promise<IPaymentDocument | null> {
    if (orderId) {
        const byOrderId = await Payment.findOne({
            $or: [
                { paymentId: orderId, status: "confirmed" },
                { "metadata.orderId": orderId, status: "confirmed" },
            ],
        });
        if (byOrderId) return byOrderId;
    }

    if (purchaseToken) {
        const byToken = await Payment.findOne({
            $or: [
                { sessionId: purchaseToken, status: "confirmed" },
                { "metadata.purchaseToken": purchaseToken, status: "confirmed" },
            ],
        });
        if (byToken) return byToken;
    }

    return null;
}
