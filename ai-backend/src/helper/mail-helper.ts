import nodemailer from "nodemailer";

export async function sendOtpEmail(email: string, otp: string, username?: string, purpose: "email_verification" | "password_reset" = "email_verification"): Promise<boolean> {
    const smtpHost = process.env.SMTP_HOST;
    const smtpPort = process.env.SMTP_PORT ? parseInt(process.env.SMTP_PORT, 10) : 587;
    const smtpUser = process.env.SMTP_USER;
    const smtpPass = process.env.SMTP_PASS;
    const smtpFrom = process.env.SMTP_FROM || '"Ciltriq" <noreply@arikil.com>';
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

        const subject = purpose === "password_reset"
            ? `Arikil password reset code by Ciltriq: ${otp}`
            : `Arikil verification code by Ciltriq: ${otp}`;
        const textContent = purpose === "password_reset"
            ? `Your Arikil password reset code by Ciltriq is ${otp}.\n\nIt expires in 10 minutes. Do not share this code.\n\nIf you don't see this email in your inbox, check your spam or junk folder.\n\nIf you didn't request a password reset, you can ignore this email.`
            : `Your Arikil verification code by Ciltriq is ${otp}.\n\nIt expires in 10 minutes. Do not share this code.\n\nIf you don't see this email in your inbox, check your spam or junk folder.\n\nIf you didn't request this code, you can ignore this email.`;

        await transporter.sendMail({
            from: smtpFrom,
            to: email,
            subject,
            text: textContent,
        });

        console.log(`✅ [EMAIL SERVICE] Verification email sent to ${email}`);
        return true;
    } catch (error) {
        console.error("❌ [EMAIL SERVICE ERROR]:", (error as Error).message);
        // Do not crash, report failure
        return false;
    }
}
