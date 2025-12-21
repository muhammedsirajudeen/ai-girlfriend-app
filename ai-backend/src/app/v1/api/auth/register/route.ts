// app/api/auth/register/route.ts
import { NextRequest, NextResponse } from "next/server";
import User from "@/models/User";            // mongoose model
import { hashPassword } from "@/helper/bcrypt-helper";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import UserCharacter from "@/models/UserCharacter";

async function registerHandler(req: NextRequest) {
  try {

    const body = await req.json();
    const { username, password } = body;

    if (!username) {
      return NextResponse.json({ message: "username is required" }, { status: 400 });
    }
    if (!password) {
      return NextResponse.json({ message: "password is required" }, { status: 400 });
    }

    // check if user exists
    const existingUser = await User.findOne({ username });
    if (existingUser) {
      return NextResponse.json({ message: "user already exists" }, { status: 409 });
    }

    // hash password
    const hashedPassword = await hashPassword(password);

    // create user
    const user = await User.create({ username, password: hashedPassword });
    //create the characters here
    const characters = [
      {
        characterName: "Maya",
        characterPhoto: "https://muhammedsirajudeen.github.io/static-assets/Maya.jpg",
        tags: ["Beautiful"]
      },
      {
        characterName: "Keerthi",
        characterPhoto: "https://muhammedsirajudeen.github.io/static-assets/Keerthi.jpg",
        tags: ["Soft", "Caring"]
      },
      {
        characterName: "Anjali",
        characterPhoto: "https://muhammedsirajudeen.github.io/static-assets/Anjali.jpg",
        tags: ["Bold", "Dominant"]
      },
      {
        characterName: "Arjun",
        characterPhoto: "https://muhammedsirajudeen.github.io/static-assets/Arjun.png",
        tags: ["Bold", "Dominant"]
      }
    ]
    for (const character of characters) {
      await UserCharacter.create({ ...character, userid: user.id })
    }
    // you can also create token here (jwt or similar)
    return NextResponse.json({ message: "User Registered successfully" }, { status: 201 });
  } catch (error) {
    const controllerError = error as Error;
    console.log(`error in [register] ${controllerError.message}`);
    return NextResponse.json(
      { message: "Internal server error" },
      { status: 500 }
    );
  }
}


export const POST = withLoggingAndErrorHandling(registerHandler)
