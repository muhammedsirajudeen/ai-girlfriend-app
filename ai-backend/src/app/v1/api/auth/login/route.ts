// app/api/auth/login/route.ts
import { NextRequest, NextResponse } from "next/server";
import User from "@/models/User";
import { verifyPassword } from "@/helper/bcrypt-helper";
import { generateToken } from "@/helper/jwt-helper"; // <-- your token generator
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";

async function loginHandler(req: NextRequest) {
    const body = await req.json();
    const { username, password } = body;

    if (!username) {
        return NextResponse.json({ message: "username is required" }, { status: 400 });
    }
    if (!password) {
        return NextResponse.json({ message: "password is required" }, { status: 400 });
    }

    // check if user exists
    const user = await User.findOne({ username });
    if (!user) {
        return NextResponse.json({ message: "user not found" }, { status: 404 });
    }

    // verify password
    const isPasswordValid = await verifyPassword(password, user.password);
    if (!isPasswordValid) {
        return NextResponse.json({ message: "invalid credentials" }, { status: 401 });
    }

    // generate token (exclude sensitive info)
    const token = await generateToken({
        id: user.id,
        username: user.username,
    });

    return NextResponse.json({ message: "success", token }, { status: 200 });
}

// ✅ must be a named export
export const POST = withLoggingAndErrorHandling(loginHandler);
