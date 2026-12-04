import { IUserDocument } from "@/models/User";

export const DEFAULT_RECHARGE_VALIDITY_DAYS = 30;

/**
 * Adds recharge credits to user with an expiry date calculated from recharge time.
 * Only applies to paid recharges, not invite/watch ad rewards.
 */
export function addRechargeCredits(
    user: IUserDocument,
    credits: number,
    paymentId?: string,
    validityDays: number = DEFAULT_RECHARGE_VALIDITY_DAYS
): { expiresAt: Date; validityDays: number; newBalance: number } {
    const now = new Date();
    const expiresAt = new Date(now.getTime() + validityDays * 24 * 60 * 60 * 1000);

    if (!user.creditBatches) {
        user.creditBatches = [];
    }

    // First purge any already-expired batches
    checkAndExpireCredits(user);

    // Add new expiring batch
    user.creditBatches.push({
        credits,
        remaining: credits,
        expiresAt,
        createdAt: now,
        paymentId,
    });

    user.creditBalance = Number(((user.creditBalance || 0) + credits).toFixed(2));

    return {
        expiresAt,
        validityDays,
        newBalance: user.creditBalance,
    };
}

/**
 * Checks for expired recharge batches and adjusts user.creditBalance.
 * Returns the amount of expired credits deducted.
 */
export function checkAndExpireCredits(
    user: IUserDocument,
    referenceDate: Date = new Date()
): { expiredCredits: number; hasExpired: boolean } {
    if (!user.creditBatches || user.creditBatches.length === 0) {
        return { expiredCredits: 0, hasExpired: false };
    }

    let expiredCredits = 0;
    const nowTime = referenceDate.getTime();

    for (const batch of user.creditBatches) {
        if (batch.remaining > 0 && new Date(batch.expiresAt).getTime() <= nowTime) {
            expiredCredits += batch.remaining;
            batch.remaining = 0;
        }
    }

    if (expiredCredits > 0) {
        user.creditBalance = Number(
            Math.max(0, (user.creditBalance || 0) - expiredCredits).toFixed(2)
        );
        return { expiredCredits: Number(expiredCredits.toFixed(2)), hasExpired: true };
    }

    return { expiredCredits: 0, hasExpired: false };
}

/**
 * Checks for expired recharge batches and saves the user document if any credits expired.
 */
export async function expireCreditsIfNeeded(
    user: IUserDocument,
    referenceDate: Date = new Date()
): Promise<{ expiredCredits: number; hasExpired: boolean }> {
    const result = checkAndExpireCredits(user, referenceDate);
    if (result.hasExpired) {
        await user.save();
    }
    return result;
}

/**
 * Deducts credits using FIFO order on expiring recharge batches first,
 * protecting free/non-expiring credits (ad rewards, referrals).
 */
export function deductCredits(
    user: IUserDocument,
    amount: number,
    referenceDate: Date = new Date()
): boolean {
    // Check and expire first
    checkAndExpireCredits(user, referenceDate);

    const currentBalance = user.creditBalance || 0;
    if (currentBalance < amount) {
        return false;
    }

    // Deduct from total balance
    user.creditBalance = Number(Math.max(0, currentBalance - amount).toFixed(2));

    // Deduct from expiring batches in FIFO order (earliest expiring first)
    if (user.creditBatches && user.creditBatches.length > 0) {
        let remainingToDeduct = amount;
        const nowTime = referenceDate.getTime();

        // Sort active batches by expiresAt ascending
        const activeBatches = user.creditBatches
            .filter((b) => b.remaining > 0 && new Date(b.expiresAt).getTime() > nowTime)
            .sort((a, b) => new Date(a.expiresAt).getTime() - new Date(b.expiresAt).getTime());

        for (const batch of activeBatches) {
            if (remainingToDeduct <= 0) break;

            const deductFromBatch = Math.min(batch.remaining, remainingToDeduct);
            batch.remaining = Number((batch.remaining - deductFromBatch).toFixed(2));
            remainingToDeduct = Number((remainingToDeduct - deductFromBatch).toFixed(2));
        }
    }

    return true;
}

export interface IExpiringCreditBatch {
    amount: number;
    expiryDaysRemaining: number;
    expiresAt: string;
}

/**
 * Calculates current credit expiry status:
 * - expiringCredits: total remaining credits that have an expiry date
 * - expiryDaysRemaining: days remaining until the earliest active batch expires
 * - nextCreditExpiryDate: ISO string of the earliest expiration date
 * - expiringBatches: breakdown of all active expiring batches with amount and days remaining
 */
export function getCreditExpiryInfo(
    user: IUserDocument,
    referenceDate: Date = new Date()
): {
    creditBalance: number;
    expiringCredits: number;
    expiryDaysRemaining: number | null;
    nextCreditExpiryDate: string | null;
    hasExpiringCredits: boolean;
    expiringBatches: IExpiringCreditBatch[];
} {
    checkAndExpireCredits(user, referenceDate);

    if (!user.creditBatches || user.creditBatches.length === 0) {
        return {
            creditBalance: user.creditBalance || 0,
            expiringCredits: 0,
            expiryDaysRemaining: null,
            nextCreditExpiryDate: null,
            hasExpiringCredits: false,
            expiringBatches: [],
        };
    }

    const nowTime = referenceDate.getTime();
    const activeBatches = user.creditBatches
        .filter((b) => b.remaining > 0 && new Date(b.expiresAt).getTime() > nowTime)
        .sort((a, b) => new Date(a.expiresAt).getTime() - new Date(b.expiresAt).getTime());

    if (activeBatches.length === 0) {
        return {
            creditBalance: user.creditBalance || 0,
            expiringCredits: 0,
            expiryDaysRemaining: null,
            nextCreditExpiryDate: null,
            hasExpiringCredits: false,
            expiringBatches: [],
        };
    }

    const earliest = activeBatches[0];
    const earliestTime = new Date(earliest.expiresAt).getTime();
    const msDiff = earliestTime - nowTime;
    const daysRemaining = Math.max(1, Math.ceil(msDiff / (1000 * 60 * 60 * 24)));

    const expiringCredits = activeBatches.reduce((sum, b) => sum + b.remaining, 0);

    // Group batches by expiryDaysRemaining so multiple recharges expiring on the same day are cleanly combined
    const batchMap = new Map<number, IExpiringCreditBatch>();
    for (const batch of activeBatches) {
        const batchDiff = new Date(batch.expiresAt).getTime() - nowTime;
        const days = Math.max(1, Math.ceil(batchDiff / (1000 * 60 * 60 * 24)));
        const existing = batchMap.get(days);
        if (existing) {
            existing.amount = Number((existing.amount + batch.remaining).toFixed(2));
        } else {
            batchMap.set(days, {
                amount: Number(batch.remaining.toFixed(2)),
                expiryDaysRemaining: days,
                expiresAt: new Date(batch.expiresAt).toISOString(),
            });
        }
    }

    const expiringBatches = Array.from(batchMap.values()).sort(
        (a, b) => a.expiryDaysRemaining - b.expiryDaysRemaining
    );

    return {
        creditBalance: user.creditBalance || 0,
        expiringCredits: Number(expiringCredits.toFixed(2)),
        expiryDaysRemaining: daysRemaining,
        nextCreditExpiryDate: new Date(earliest.expiresAt).toISOString(),
        hasExpiringCredits: true,
        expiringBatches,
    };
}
