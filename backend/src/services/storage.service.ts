import { GetObjectCommand, PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { firebaseStorage } from './firebase-admin';

let cachedS3Client: S3Client | null = null;

export function isS3Configured(): boolean {
  return Boolean(
    process.env.S3_ENDPOINT &&
      process.env.S3_BUCKET &&
      process.env.S3_ACCESS_KEY_ID &&
      process.env.S3_SECRET_ACCESS_KEY
  );
}

function getS3Client(): S3Client {
  if (!cachedS3Client) {
    cachedS3Client = new S3Client({
      region: process.env.S3_REGION || 'auto',
      endpoint: process.env.S3_ENDPOINT,
      forcePathStyle: true,
      credentials: {
        accessKeyId: process.env.S3_ACCESS_KEY_ID!,
        secretAccessKey: process.env.S3_SECRET_ACCESS_KEY!,
      },
    });
  }
  return cachedS3Client;
}

function isFirebaseStorageConfigured(): boolean {
  return Boolean(
    process.env.FIREBASE_CLIENT_EMAIL && process.env.FIREBASE_PRIVATE_KEY
  );
}

function buildPublicObjectUrl(key: string): string {
  const bucket = process.env.S3_BUCKET!;
  const publicBase = (
    process.env.S3_PUBLIC_URL ||
    `${process.env.S3_ENDPOINT!.replace(/\/$/, '')}/${bucket}`
  ).replace(/\/$/, '');
  return `${publicBase}/${key}`;
}

export async function uploadBufferToStorage(params: {
  key: string;
  body: Buffer;
  contentType: string;
}): Promise<{ key: string; publicUrl: string; provider: 'r2' } | null> {
  if (!isS3Configured()) {
    return null;
  }

  const bucket = process.env.S3_BUCKET!;
  await getS3Client().send(
    new PutObjectCommand({
      Bucket: bucket,
      Key: params.key,
      Body: params.body,
      ContentType: params.contentType || 'application/octet-stream',
    })
  );

  return {
    key: params.key,
    publicUrl: buildPublicObjectUrl(params.key),
    provider: 'r2',
  };
}

export async function createPresignedUploadTarget(params: {
  key: string;
  mimeType: string;
  baseUrl?: string;
}): Promise<{ uploadUrl: string; publicUrl: string; provider: 'r2' | 'firebase' | 'local' }> {
  const { key, mimeType, baseUrl = '' } = params;

  if (isS3Configured()) {
    const bucket = process.env.S3_BUCKET!;
    const command = new PutObjectCommand({
      Bucket: bucket,
      Key: key,
      ContentType: mimeType,
    });
    const uploadUrl = await getSignedUrl(getS3Client(), command, {
      expiresIn: 900,
    });

    return {
      uploadUrl,
      publicUrl: buildPublicObjectUrl(key),
      provider: 'r2',
    };
  }

  if (isFirebaseStorageConfigured()) {
    const bucket = firebaseStorage.bucket();
    const file = bucket.file(key);
    const [signedUrl] = await file.getSignedUrl({
      version: 'v4',
      action: 'write',
      expires: Date.now() + 15 * 60 * 1000,
      contentType: mimeType,
    });

    return {
      uploadUrl: signedUrl,
      publicUrl: `https://storage.googleapis.com/${bucket.name}/${key}`,
      provider: 'firebase',
    };
  }

  const normalizedBase = baseUrl.replace(/\/$/, '');
  return {
    uploadUrl: `${normalizedBase}/api/upload/mock-s3?key=${encodeURIComponent(key)}`,
    publicUrl: `${normalizedBase}/upload/${key}`,
    provider: 'local',
  };
}

export async function resolveSignedReadUrl(
  url?: string | null,
  explicitKey?: string | null
): Promise<string | null> {
  if (!url && !explicitKey) return null;
  if (!isS3Configured() || process.env.S3_PUBLIC_URL) {
    return url || null;
  }

  const bucket = process.env.S3_BUCKET!;
  const endpointBase = `${process.env.S3_ENDPOINT!.replace(/\/$/, '')}/${bucket}/`;
  let key = explicitKey?.trim() || '';
  if (!key && url && url.startsWith(endpointBase)) {
    key = decodeURIComponent(url.slice(endpointBase.length).split('?')[0]);
  }
  if (!key) return url || null;

  try {
    const command = new GetObjectCommand({ Bucket: bucket, Key: key });
    return await getSignedUrl(getS3Client(), command, { expiresIn: 3600 });
  } catch {
    return url || null;
  }
}
