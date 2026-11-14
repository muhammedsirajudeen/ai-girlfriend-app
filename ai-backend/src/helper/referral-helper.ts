import crypto from "crypto";
import User, { IUserDocument } from "@/models/User";

export const REFERRAL_CONSTANTS = {
    REFERRER_BONUS: 5.0,     // Credits awarded to the person who shared their code
    INVITEE_BONUS: 5.0,      // Welcome bonus credits awarded to the new friend
    DAILY_SHARE_BONUS: 1.0,  // Instant credit awarded when user shares the app (once per 24 hours)
    SHARE_COOLDOWN_MS: 24 * 60 * 60 * 1000, // 24 hours
};

/**
 * Generates a clean, unique uppercase alphanumeric referral code (e.g. REF9B4A).
 */
export async function generateUniqueReferralCode(prefix: string = "REF"): Promise<string> {
    for (let attempt = 0; attempt < 10; attempt++) {
        const randomPart = crypto.randomBytes(3).toString("hex").toUpperCase();
        const code = `${prefix}${randomPart}`;
        const existing = await User.findOne({ referralCode: code });
        if (!existing) {
            return code;
        }
    }
    // Fallback if collision
    return `${prefix}${Date.now().toString(36).toUpperCase()}`;
}

/**
 * Ensures the given user has a referralCode. If not, generates and saves one.
 */
export async function ensureUserReferralCode(user: IUserDocument): Promise<string> {
    if (user.referralCode) {
        return user.referralCode;
    }

    const code = await generateUniqueReferralCode();
    user.referralCode = code;
    await user.save();
    return code;
}
