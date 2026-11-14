import nodemailer from "nodemailer";

export async function sendOtpEmail(email: string, otp: string, username?: string): Promise<boolean> {
    const smtpHost = process.env.SMTP_HOST;
    const smtpPort = process.env.SMTP_PORT ? parseInt(process.env.SMTP_PORT, 10) : 587;
    const smtpUser = process.env.SMTP_USER;
    const smtpPass = process.env.SMTP_PASS;
    const smtpFrom = process.env.SMTP_FROM || '"Arikil AI" <noreply@arikil.com>';
    const smtpSecure = process.env.SMTP_SECURE === "true" || smtpPort === 465;

    // In development or test environments without SMTP credentials, log OTP for testing
    if (!smtpHost || !smtpUser || !smtpPass) {
        console.log("=================================================");
        console.log(`📧 [EMAIL SERVICE - DEV MODE]`);
        console.log(`To: ${email}`);
        console.log(`Recipient: ${username || "User"}`);
        console.log(`Verification Code (OTP): ${otp}`);
        console.log(`Expiration: 10 minutes`);
        console.log("=================================================");
        return true;
    }

    try {
        const transporter = nodemailer.createTransport({
            host: smtpHost,
            port: smtpPort,
            secure: smtpSecure,
            auth: {
                user: smtpUser,
                pass: smtpPass,
            },
        });

        const subject = "Your Arikil Verification Code";
        const textContent = `Hello ${username || "there"},\n\nYour 6-digit email verification code is: ${otp}\n\nThis code will expire in 10 minutes. If you did not create an account, please disregard this email.\n\nWarm regards,\nThe Arikil Team`;

        const htmlContent = `
        <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; max-width: 500px; margin: 0 auto; padding: 24px; background-color: #121212; color: #FFFFFF; border-radius: 12px;">
            <h2 style="color: #E91E63; margin-bottom: 8px;">Arikil AI ✨</h2>
            <p style="font-size: 16px; color: #E0E0E0; margin-bottom: 24px;">Hello ${username || "there"},</p>
            <p style="font-size: 15px; color: #B0B0B0; margin-bottom: 24px;">Thank you for registering. Use the verification code below to activate your account:</p>
            <div style="background-color: #1C1C1C; border: 1px solid #333333; border-radius: 8px; padding: 16px 24px; text-align: center; margin-bottom: 24px;">
                <span style="font-size: 32px; font-weight: bold; letter-spacing: 8px; color: #E91E63; font-family: monospace;">${otp}</span>
            </div>
            <p style="font-size: 13px; color: #888888; margin-bottom: 16px;">⏱️ This code will expire in <strong>10 minutes</strong>. Do not share this code with anyone.</p>
            <p style="font-size: 13px; color: #666666; margin-top: 24px; border-top: 1px solid #2A2A2A; padding-top: 16px;">If you did not request this registration, please safely ignore this message.</p>
        </div>
        `;

        await transporter.sendMail({
            from: smtpFrom,
            to: email,
            subject,
            text: textContent,
            html: htmlContent,
        });

        console.log(`✅ [EMAIL SERVICE] Verification email sent to ${email}`);
        return true;
    } catch (error) {
        console.error("❌ [EMAIL SERVICE ERROR]:", (error as Error).message);
        // Do not crash, report failure
        return false;
    }
}
