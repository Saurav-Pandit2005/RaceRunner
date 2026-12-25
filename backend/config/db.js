import mongoose from 'mongoose';

export default async function connectDB() {
  if (!process.env.MONGODB_URI) throw new Error('MONGODB_URI is required');
  await mongoose.connect(process.env.MONGODB_URI, {
    dbName: 'racerunner',
    serverSelectionTimeoutMS: 10000,
  });
  console.log('MongoDB connected: racerunner');
}
