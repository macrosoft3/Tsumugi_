import { URL } from "node:url";
import type { IncomingMessage, Server } from "node:http";
import { WebSocket, WebSocketServer } from "ws";

export interface RealtimeEvent {
  type: "message.created" | "conversation.read" | "public_post.created";
  payload: Record<string, unknown>;
}

type Authenticator = (token: string) => Promise<string | null>;

export class RealtimeHub {
  private readonly clients = new Map<string, Set<WebSocket>>();

  attach(server: Server, authenticate: Authenticator): void {
    const wss = new WebSocketServer({ noServer: true });

    server.on("upgrade", (request, socket, head) => {
      void this.handleUpgrade(wss, request, socket, head, authenticate);
    });
  }

  private async handleUpgrade(
    wss: WebSocketServer,
    request: IncomingMessage,
    socket: import("node:stream").Duplex,
    head: Buffer,
    authenticate: Authenticator,
  ): Promise<void> {
    try {
      const url = new URL(request.url ?? "/", "http://localhost");
      if (url.pathname !== "/v1/realtime") {
        socket.destroy();
        return;
      }
      const token = bearerToken(request) ?? "";
      const userId = await authenticate(token);
      if (!userId) {
        socket.write("HTTP/1.1 401 Unauthorized\r\n\r\n");
        socket.destroy();
        return;
      }

      wss.handleUpgrade(request, socket, head, (ws) => {
        this.add(userId, ws);
        ws.send(JSON.stringify({ type: "connected", payload: { userId } }));
      });
    } catch {
      socket.destroy();
    }
  }

  broadcast(userIds: string[], event: RealtimeEvent): void {
    const serialized = JSON.stringify(event);
    for (const userId of new Set(userIds)) {
      for (const client of this.clients.get(userId) ?? []) {
        if (client.readyState === WebSocket.OPEN) {
          client.send(serialized);
        }
      }
    }
  }

  private add(userId: string, ws: WebSocket): void {
    const set = this.clients.get(userId) ?? new Set<WebSocket>();
    set.add(ws);
    this.clients.set(userId, set);
    ws.on("close", () => {
      set.delete(ws);
      if (set.size === 0) {
        this.clients.delete(userId);
      }
    });
  }
}

function bearerToken(request: IncomingMessage): string | null {
  const header = request.headers.authorization;
  if (!header?.startsWith("Bearer ")) {
    return null;
  }
  return header.slice("Bearer ".length);
}
