import mongoose from "mongoose";

const DEFAULT_MONGO_URI = "mongodb://root:example@localhost:27018/girlfriend?authSource=admin";

const connectDB = async () => {
  if (mongoose.connection.readyState >= 1) {
    return;
  }
  try {
    const uri = process.env.MONGODB_URI || DEFAULT_MONGO_URI;
    await mongoose.connect(uri, {
      authSource: "admin", // Needed when using root user
    });
    console.log("✅ MongoDB Connected...");
  } catch (err) {
    console.error("❌ MongoDB Connection Failed:", err);
    process.exit(1);
  }
};

export default connectDB;
