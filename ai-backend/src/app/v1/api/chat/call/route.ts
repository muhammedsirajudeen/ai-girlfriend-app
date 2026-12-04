import { NextRequest, NextResponse } from "next/server";
import getUserGivenAccessToken from "@/helper/userHelper";
import { withLoggingAndErrorHandling } from "@/decorator/dbDecorator";
import Call from "@/models/Call";
import { expireCreditsIfNeeded } from "@/helper/credit-helper";

const MIN_CALL_CREDITS = 10;

function normalizePhoneNumber(rawNumber: string): string {
    let cleaned = rawNumber.trim().replace(/[\s\-\(\)]/g, "");

    // If starts with 00, replace with +
    if (cleaned.startsWith("00")) {
        cleaned = "+" + cleaned.slice(2);
    }
    // If starts with single 0 and 10 digits follow, assume India (+91)
    else if (cleaned.startsWith("0") && cleaned.length === 11) {
        cleaned = "+91" + cleaned.slice(1);
    }
    // If 10 digits without prefix, assume India (+91)
    else if (/^\d{10}$/.test(cleaned)) {
        cleaned = "+91" + cleaned;
    }
    // If doesn't have leading +, add it
    else if (!cleaned.startsWith("+")) {
        cleaned = "+" + cleaned;
    }

    return cleaned;
}

async function callHandler(req: NextRequest) {
    const apiKey = process.env.BOLNA_API_KEY;
    const agentId = process.env.BOLNA_AGENT_ID;

    if (!apiKey || !agentId) {
        return NextResponse.json(
            { message: "Bolna call service is not configured on server" },
            { status: 500 }
        );
    }

    const user = await getUserGivenAccessToken(req);
    if (!user) {
        return NextResponse.json({ message: "Unauthorized" }, { status: 401 });
    }

    await expireCreditsIfNeeded(user);

    // Minimum 10 credits check
    const currentCredits = user.creditBalance ?? 0;
    if (currentCredits < MIN_CALL_CREDITS) {
        return NextResponse.json(
            {
                message: `Inadequate credits 💔 Minimum ${MIN_CALL_CREDITS} credits are needed to initiate a call. Current balance: ${currentCredits}`,
                creditBalance: currentCredits,
                requiredCredits: MIN_CALL_CREDITS,
            },
            { status: 402 }
        );
    }

    const body = await req.json();
    const { phoneNumber, characterId, characterName } = body;

    if (!phoneNumber || typeof phoneNumber !== "string" || !phoneNumber.trim()) {
        return NextResponse.json(
            { message: "Recipient phone number is required" },
            { status: 400 }
        );
    }

    const normalizedPhone = normalizePhoneNumber(phoneNumber);
    // E.164 phone validation: + followed by 8 to 15 digits
    const e164Regex = /^\+[1-9]\d{7,14}$/;
    if (!e164Regex.test(normalizedPhone)) {
        return NextResponse.json(
            {
                message:
                    "Invalid phone number format. Please provide a valid phone number with country code (e.g. +91 9876543210)",
            },
            { status: 400 }
        );
    }

    try {
        // Send request to Bolna to initiate the call
        const bolnaResponse = await fetch("https://api.bolna.dev/call", {
            method: "POST",
            headers: {
                Authorization: `Bearer ${apiKey}`,
                "Content-Type": "application/json",
            },
            body: JSON.stringify({
                agent_id: agentId,
                recipient_phone_number: normalizedPhone,
                user_data: {
                    user_id: user.id || user._id?.toString(),
                    user_name: user.username,
                    character_name: characterName || "Maya",
                    character_id: characterId || "",
                },
            }),
        });

        const bolnaData = await bolnaResponse.json().catch(() => ({}));

        if (!bolnaResponse.ok) {
            console.error("Bolna call error:", bolnaResponse.status, bolnaData);
            const errorMsg =
                bolnaData.message ||
                bolnaData.detail?.[0]?.msg ||
                "Failed to initiate call via Bolna";

            return NextResponse.json(
                { message: errorMsg },
                { status: bolnaResponse.status >= 400 && bolnaResponse.status < 500 ? 400 : 502 }
            );
        }

        const executionId =
            bolnaData.execution_id || bolnaData.id || bolnaData.call_id || null;

        // Log the call in Calls collection for per-minute reconciliation later
        const callRecord = await Call.create({
            userId: user._id,
            username: user.username,
            characterId: characterId || null,
            characterName: characterName || null,
            recipientPhoneNumber: normalizedPhone,
            bolnaAgentId: agentId,
            bolnaExecutionId: executionId,
            status: "initiated",
            startedAt: new Date(),
            creditsDeducted: 0,
            ratePerMinute: 2,
            metadata: {
                bolnaResponse: bolnaData,
                initiatedBy: user.username,
            },
        });

        console.log(
            `📞 Call initiated: User ${user.username} -> ${normalizedPhone} (Call ID: ${callRecord._id}, Execution: ${executionId})`
        );

        return NextResponse.json(
            {
                success: true,
                message: `Calling ${normalizedPhone}... You will receive a call shortly!`,
                callId: callRecord._id,
                executionId: executionId,
                creditBalance: user.creditBalance,
            },
            { status: 200 }
        );
    } catch (error) {
        console.error("Error triggering Bolna call:", error);
        return NextResponse.json(
            { message: "An unexpected error occurred while initiating the call" },
            { status: 500 }
        );
    }
}

export const POST = withLoggingAndErrorHandling(callHandler);
