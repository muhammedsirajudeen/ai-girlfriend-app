import mongoose, { Document, Schema } from 'mongoose';

// Interface for the document
export interface IUserCharacter extends Document {
    userid: mongoose.Types.ObjectId;
    characterName: string;
    characterPhoto: string;
    tags: string[];
    createdAt?: Date;
    updatedAt?: Date;
}

// Schema definition
const UserCharacterSchema: Schema<IUserCharacter> = new Schema(
    {
        userid: {
            type: mongoose.Schema.Types.ObjectId,
            required: true,
            ref: 'User', // Assuming you have a User model
            index: true
        },
        characterName: {
            type: String,
            required: true,
            trim: true,
            maxlength: 100
        },
        characterPhoto: {
            type: String,
            required: true,
            trim: true
        },
        tags: {
            type: [String],
            default: [],
            validate: {
                validator: function (tags: string[]) {
                    return tags.length <= 20; // Limit number of tags
                },
                message: 'Maximum 20 tags allowed'
            }
        }
    },
    {
        timestamps: true, // Automatically adds createdAt and updatedAt
        versionKey: false
    }
);

// Indexes for better query performance
UserCharacterSchema.index({ userid: 1, characterName: 1 });
UserCharacterSchema.index({ tags: 1 });

// Model
const UserCharacter = mongoose.models.UserCharacter || mongoose.model<IUserCharacter>('UserCharacter', UserCharacterSchema);

// Optional: Type for creating new documents (without _id and timestamps)
export interface IUserCharacterInput {
    userid: string | mongoose.Types.ObjectId;
    characterName: string;
    characterPhoto: string;
    tags?: string[];
}
export default UserCharacter