import test from "node:test";
import assert from "node:assert/strict";
import { generateKeyPairSync, verify } from "node:crypto";
import { hashPassword, issueSessionToken, verifyPassword, verifySessionToken } from "../src/auth.js";
import {
  createApnsAuthorizationToken,
  decryptDeviceToken,
  encryptDeviceToken,
  hashDeviceToken,
  safeMessageNotification,
} from "../src/apns.js";
import { loadConfig } from "../src/config.js";

test("password hashes verify and reject mismatches", () => {
  const hash = hashPassword("quietly-strong-password");
  assert.equal(verifyPassword("quietly-strong-password", hash), true);
  assert.equal(verifyPassword("wrong-password", hash), false);
});

test("session token validates subject and expiry", () => {
  const token = issueSessionToken("user-1", "test-secret", 60);
  assert.equal(verifySessionToken(token, "test-secret"), "user-1");
  assert.equal(verifySessionToken(token, "other-secret"), null);
  const expired = issueSessionToken("user-1", "test-secret", -1);
  assert.equal(verifySessionToken(expired, "test-secret"), null);
});

test("push notification payload keeps message body out", () => {
  const payload = safeMessageNotification("conversation-1");
  assert.equal(payload.body, "新しいメッセージがあります");
  assert.equal(payload.conversationId, "conversation-1");
});

test("device token hashing is deterministic", () => {
  assert.equal(hashDeviceToken("abc"), hashDeviceToken("abc"));
  assert.notEqual(hashDeviceToken("abc"), hashDeviceToken("def"));
});

test("device tokens are encrypted at rest", () => {
  const token = "0123456789abcdef";
  const encrypted = encryptDeviceToken(token, "test-encryption-secret");
  assert.equal(encrypted.includes(token), false);
  assert.equal(decryptDeviceToken(encrypted, "test-encryption-secret"), token);
  assert.throws(() => decryptDeviceToken(encrypted, "wrong-secret"));
});

test("APNs authorization token uses the JOSE ES256 signature format", () => {
  const { privateKey, publicKey } = generateKeyPairSync("ec", { namedCurve: "P-256" });
  const token = createApnsAuthorizationToken({
    bundleId: "com.example.Tsumugi",
    teamId: "TEAMID1234",
    keyId: "KEYID12345",
    privateKeyPem: privateKey.export({ type: "pkcs8", format: "pem" }).toString(),
    environment: "sandbox",
  });
  const [header, payload, signature] = token.split(".");
  const signatureBytes = Buffer.from(signature, "base64url");
  assert.equal(signatureBytes.length, 64);
  assert.equal(
    verify(
      "sha256",
      Buffer.from(`${header}.${payload}`),
      { key: publicKey, dsaEncoding: "ieee-p1363" },
      signatureBytes,
    ),
    true,
  );
});

test("production configuration requires a separate strong device-token encryption key", () => {
  const names = ["NODE_ENV", "DATABASE_URL", "SESSION_SECRET", "DEVICE_TOKEN_ENCRYPTION_KEY"] as const;
  const previous = Object.fromEntries(names.map((name) => [name, process.env[name]]));
  try {
    process.env.NODE_ENV = "production";
    process.env.DATABASE_URL = "postgres://example.invalid/tsumugi";
    process.env.SESSION_SECRET = "s".repeat(32);
    delete process.env.DEVICE_TOKEN_ENCRYPTION_KEY;
    assert.throws(() => loadConfig(), /DEVICE_TOKEN_ENCRYPTION_KEY/);

    process.env.DEVICE_TOKEN_ENCRYPTION_KEY = "d".repeat(32);
    const config = loadConfig();
    assert.equal(config.deviceTokenEncryptionKey, "d".repeat(32));
  } finally {
    for (const name of names) {
      const value = previous[name];
      if (value === undefined) {
        delete process.env[name];
      } else {
        process.env[name] = value;
      }
    }
  }
});
