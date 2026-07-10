import { createCipheriv, createDecipheriv, createHash, createSign, randomBytes } from "node:crypto";
import type { AppConfig } from "./config.js";

export interface NotificationEnvelope {
  title: string;
  body: string;
  conversationId?: string;
}

function base64url(value: string | Buffer): string {
  return Buffer.from(value).toString("base64url");
}

export function createApnsAuthorizationToken(config: AppConfig["apns"]): string {
  const header = base64url(JSON.stringify({ alg: "ES256", kid: config.keyId }));
  const payload = base64url(JSON.stringify({ iss: config.teamId, iat: Math.floor(Date.now() / 1000) }));
  const signingInput = `${header}.${payload}`;
  const signer = createSign("sha256");
  signer.update(signingInput);
  signer.end();
  const signature = signer.sign({ key: config.privateKeyPem, dsaEncoding: "ieee-p1363" });
  return `${signingInput}.${base64url(signature)}`;
}

export function hashDeviceToken(deviceToken: string): string {
  return createHash("sha256").update(deviceToken).digest("hex");
}

export function encryptDeviceToken(deviceToken: string, secret: string): string {
  const iv = randomBytes(12);
  const cipher = createCipheriv("aes-256-gcm", deviceTokenKey(secret), iv);
  const ciphertext = Buffer.concat([cipher.update(deviceToken, "utf8"), cipher.final()]);
  const tag = cipher.getAuthTag();
  return ["v1", base64url(iv), base64url(tag), base64url(ciphertext)].join(".");
}

export function decryptDeviceToken(encrypted: string, secret: string): string {
  const [version, ivRaw, tagRaw, ciphertextRaw] = encrypted.split(".");
  if (version !== "v1" || !ivRaw || !tagRaw || !ciphertextRaw) {
    throw new Error("Invalid encrypted device token");
  }
  const decipher = createDecipheriv("aes-256-gcm", deviceTokenKey(secret), Buffer.from(ivRaw, "base64url"));
  decipher.setAuthTag(Buffer.from(tagRaw, "base64url"));
  return Buffer.concat([
    decipher.update(Buffer.from(ciphertextRaw, "base64url")),
    decipher.final(),
  ]).toString("utf8");
}

function deviceTokenKey(secret: string): Buffer {
  return createHash("sha256").update(secret).digest();
}

export function safeMessageNotification(conversationId?: string): NotificationEnvelope {
  return {
    title: "Tsumugi",
    body: "新しいメッセージがあります",
    conversationId,
  };
}

export class ApnsClient {
  constructor(private readonly config: AppConfig["apns"]) {}

  get isConfigured(): boolean {
    return Boolean(this.config.teamId && this.config.keyId && this.config.privateKeyPem && this.config.bundleId);
  }

  async sendAlert(
    deviceToken: string,
    notification: NotificationEnvelope,
    environment: AppConfig["apns"]["environment"] = this.config.environment,
  ): Promise<void> {
    if (!this.isConfigured) {
      return;
    }

    const host = environment === "production" ? "https://api.push.apple.com" : "https://api.sandbox.push.apple.com";
    const payload = {
      aps: {
        alert: {
          title: notification.title,
          body: notification.body,
        },
        sound: "default",
      },
      conversationId: notification.conversationId,
    };

    const response = await fetch(`${host}/3/device/${deviceToken}`, {
      method: "POST",
      headers: {
        authorization: `bearer ${createApnsAuthorizationToken(this.config)}`,
        "apns-topic": this.config.bundleId,
        "apns-push-type": "alert",
        "apns-priority": "10",
        "content-type": "application/json",
      },
      body: JSON.stringify(payload),
    });

    if (!response.ok) {
      const body = await response.text();
      throw new Error(`APNs rejected notification: ${response.status} ${body}`);
    }
  }
}
