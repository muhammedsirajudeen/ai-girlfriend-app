import bcrypt from "bcrypt";

const SALT_ROUNDS = 10;

/**
 * Hash a password
 * @param password - plain text password
 * @returns hashed password
 */
export const hashPassword = async (password: string): Promise<string> => {
    const salt = await bcrypt.genSalt(SALT_ROUNDS);
    return bcrypt.hash(password, salt);
};

/**
 * Compare plain password with hashed password
 * @param password - plain text password
 * @param hash - hashed password
 * @returns boolean
 */
export const verifyPassword = async (password: string, hash: string): Promise<boolean> => {
    return bcrypt.compare(password, hash);
};
