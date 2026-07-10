export type ApnsEnvironment = "sandbox" | "production";

export interface AppConfig {
  nodeEnv: string;
  port: number;
  databaseUrl: string;
  sessionSecret: string;
  publicBaseUrl: string;
  allowedOrigins: string[];
  deviceTokenEncryptionKey: string;
  apns: {
    bundleId: string;
    teamId: string;
    keyId: string;
    privateKeyPem: string;
    environment: ApnsEnvironment;
  };
}

function env(name: string, fallback = ""): string {
  return process.env[name] ?? fallback;
}

function required(name: string): string {
  const value = env(name);
  if (!value) {
    throw new Error(`Missing required environment variable: ${name}`);
  }
  return value;
}

function requireStrongSecret(name: string, value: string): string {
  if (Buffer.byteLength(value, "utf8") < 32) {
    throw new Error(`${name} must be at least 32 bytes`);
  }
  return value;
}

export function loadConfig(): AppConfig {
  const nodeEnv = env("NODE_ENV", "development");
  const sessionSecret = requireStrongSecret("SESSION_SECRET", required("SESSION_SECRET"));
  const deviceTokenEncryptionKey = env("DEVICE_TOKEN_ENCRYPTION_KEY", nodeEnv === "production" ? "" : sessionSecret);
  if (!deviceTokenEncryptionKey) {
    throw new Error("Missing required environment variable: DEVICE_TOKEN_ENCRYPTION_KEY");
  }
  requireStrongSecret("DEVICE_TOKEN_ENCRYPTION_KEY", deviceTokenEncryptionKey);

  return {
    nodeEnv,
    port: Number(env("PORT", "8787")),
    databaseUrl: required("DATABASE_URL"),
    sessionSecret,
    publicBaseUrl: env("PUBLIC_BASE_URL", "http://127.0.0.1:8787"),
    allowedOrigins: env("ALLOWED_ORIGINS", "")
      .split(",")
      .map((origin) => origin.trim())
      .filter(Boolean),
    deviceTokenEncryptionKey,
    apns: {
      bundleId: env("APNS_BUNDLE_ID", "com.masudaso.Tsumugi"),
      teamId: env("APNS_TEAM_ID", ""),
      keyId: env("APNS_KEY_ID", ""),
      privateKeyPem: env("APNS_PRIVATE_KEY_PEM", "").replace(/\\n/g, "\n"),
      environment: env("APNS_ENVIRONMENT", "sandbox") === "production" ? "production" : "sandbox",
    },
  };
}
