require('dotenv').config();
const { GoogleGenerativeAI } = require('@google/generative-ai');
const genAI = new GoogleGenerativeAI(process.env.GEMINI_KEY);
async function run() {
  const models = await genAI.getGenerativeModel({model: "gemini-1.5-flash"}).generateContent("hi");
  console.log(models.response.text());
}
run().catch(console.error);
