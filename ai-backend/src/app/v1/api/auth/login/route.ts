// app/api/auth/login/route.ts
import { NextRequest, NextResponse } from "next/server";
import User from "@/models/User";
import { verifyPassword } from "@/helper/bcrypt-helper";
import { generateToken } from "@/helper/jwt-helper";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import { expireCreditsIfNeeded } from "@/helper/credit-helper";

function escapeRegex(text: string): string {
    return text.replace(/[-[\]{}()*+?.,\\^$|#\s]/g, "\\$&");
}

async function loginHandler(req: NextRequest) {
    const body = await req.json();
    const { identifier, email, username, password } = body;

    const rawIdentifier = identifier || email || username;

    if (!rawIdentifier || typeof rawIdentifier !== "string" || !rawIdentifier.trim()) {
        return NextResponse.json({ message: "Username or email is required" }, { status: 400 });
    }
    if (!password || typeof password !== "string") {
        return NextResponse.json({ message: "Password is required" }, { status: 400 });
    }

    const trimmedIdentifier = rawIdentifier.trim();
    const normalizedEmail = trimmedIdentifier.toLowerCase();

    // Check if user exists by email (case-insensitive) or username (case-insensitive)
    const user = await User.findOne({
        $or: [
            { email: normalizedEmail },
            { username: { $regex: new RegExp(`^${escapeRegex(trimmedIdentifier)}$`, "i") } },
        ],
    });

    if (!user) {
        return NextResponse.json({ message: "User not found" }, { status: 404 });
    }

    // Verify password
    const isPasswordValid = await verifyPassword(password, user.password);
    if (!isPasswordValid) {
        return NextResponse.json({ message: "Invalid credentials" }, { status: 401 });
    }

    // Verification check for new/email users:
    // Existing users without an email record (legacy users) are exempt and can log in directly.
    // Users with an email MUST have verified their email.
    if (user.email && user.isEmailVerified === false) {
        return NextResponse.json(
            {
                message: "Please verify your email before logging in",
                isEmailVerified: false,
                email: user.email,
            },
            { status: 403 }
        );
    }

    await expireCreditsIfNeeded(user);

    // Generate token
    const token = await generateToken({
        id: user.id,
        email: user.email,
        username: user.username,
    });

    return NextResponse.json(
        {
            message: "success",
            token,
            user: {
                id: user.id,
                email: user.email,
                username: user.username,
                creditBalance: user.creditBalance,
                isEmailVerified: user.isEmailVerified,
                gender: user.gender,
            },
        },
        { status: 200 }
    );
}

// ✅ must be a named export
export const POST = withLoggingAndErrorHandling(loginHandler);
