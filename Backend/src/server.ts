import { createServer, type IncomingMessage, type ServerResponse } from "node:http";
import { randomUUID } from "node:crypto";
import { Database } from "./db.js";
import { hashPassword, issueSessionToken, tokenHash, verifyPassword, verifySessionToken } from "./auth.js";
import {
  ApnsClient,
  decryptDeviceToken,
  encryptDeviceToken,
  hashDeviceToken,
  safeMessageNotification,
} from "./apns.js";
import { loadConfig } from "./config.js";
import { RealtimeHub } from "./realtime.js";

interface RequestContext {
  request: IncomingMessage;
  response: ServerResponse;
  url: URL;
  userId: string | null;
}

interface ProfileRow {
  user_id: string;
  email?: string;
  display_name: string;
  tsumugi_id: string;
  bio: string;
  visibility: string;
}

interface ConversationRow {
  id: string;
  kind: string;
  title: string | null;
}

interface MessageRow {
  id: string;
  conversation_id: string;
  sender_id: string;
  sender_name: string;
  body: string;
  created_at: Date;
}

class RequestError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
  ) {
    super(code);
  }
}

const config = loadConfig();
const db = new Database(config.databaseUrl);
const apns = new ApnsClient(config.apns);
const realtime = new RealtimeHub();

const server = createServer(async (request, response) => {
  try {
    const userId = await authenticate(request);
    await route({
      request,
      response,
      url: new URL(request.url ?? "/", config.publicBaseUrl),
      userId,
    });
  } catch (error) {
    if (error instanceof RequestError) {
      return sendJson(response, error.status, { error: error.code });
    }
    if (databaseErrorCode(error) === "23505") {
      return sendJson(response, 409, { error: "conflict" });
    }
    if (databaseErrorCode(error) === "22P02") {
      return sendJson(response, 422, { error: "invalid_identifier" });
    }
    console.error(error);
    sendJson(response, 500, { error: "internal_server_error" });
  }
});

realtime.attach(server, authenticateToken);

server.listen(config.port, () => {
  console.log(`Tsumugi backend listening on :${config.port}`);
});

async function route(ctx: RequestContext): Promise<void> {
  if (ctx.request.method === "GET" && ctx.url.pathname === "/healthz") {
    return sendJson(ctx.response, 200, { ok: true });
  }

  if (ctx.request.method === "POST" && ctx.url.pathname === "/v1/auth/register") {
    return register(ctx);
  }
  if (ctx.request.method === "POST" && ctx.url.pathname === "/v1/auth/login") {
    return login(ctx);
  }

  if (!ctx.userId) {
    return sendJson(ctx.response, 401, { error: "unauthorized" });
  }

  if (ctx.request.method === "GET" && ctx.url.pathname === "/v1/profile/me") {
    return profileMe(ctx);
  }
  if (ctx.request.method === "POST" && ctx.url.pathname === "/v1/auth/logout") {
    return logout(ctx);
  }
  if (ctx.request.method === "PATCH" && ctx.url.pathname === "/v1/profile/me") {
    return updateProfile(ctx);
  }
  if (ctx.request.method === "DELETE" && ctx.url.pathname === "/v1/account") {
    return deleteAccount(ctx);
  }
  if (ctx.request.method === "GET" && ctx.url.pathname === "/v1/friends") {
    return friends(ctx);
  }
  if (ctx.request.method === "GET" && ctx.url.pathname === "/v1/blocks") {
    return blocks(ctx);
  }
  if (ctx.request.method === "POST" && ctx.url.pathname === "/v1/friend-requests") {
    return createFriendRequest(ctx);
  }
  if (ctx.request.method === "GET" && ctx.url.pathname === "/v1/friend-requests") {
    return friendRequests(ctx);
  }
  if (ctx.request.method === "GET" && ctx.url.pathname === "/v1/conversations") {
    return conversations(ctx);
  }
  if (ctx.request.method === "POST" && ctx.url.pathname === "/v1/conversations") {
    return createConversation(ctx);
  }
  if (ctx.request.method === "POST" && ctx.url.pathname === "/v1/devices") {
    return registerDevice(ctx);
  }
  if (ctx.request.method === "GET" && ctx.url.pathname === "/v1/notification-settings") {
    return notificationSettings(ctx);
  }
  if (ctx.request.method === "PATCH" && ctx.url.pathname === "/v1/notification-settings") {
    return updateNotificationSettings(ctx);
  }
  if (ctx.request.method === "GET" && ctx.url.pathname === "/v1/open/posts") {
    return listOpenPosts(ctx);
  }
  if (ctx.request.method === "POST" && ctx.url.pathname === "/v1/open/posts") {
    return createOpenPost(ctx);
  }

  const messageListMatch = ctx.url.pathname.match(/^\/v1\/conversations\/([^/]+)\/messages$/);
  if (messageListMatch && ctx.request.method === "GET") {
    return messages(ctx, messageListMatch[1]);
  }
  if (messageListMatch && ctx.request.method === "POST") {
    return createMessage(ctx, messageListMatch[1]);
  }

  const readMatch = ctx.url.pathname.match(/^\/v1\/conversations\/([^/]+)\/read$/);
  if (readMatch && ctx.request.method === "POST") {
    return markRead(ctx, readMatch[1]);
  }

  const conversationSettingsMatch = ctx.url.pathname.match(/^\/v1\/conversations\/([^/]+)\/settings$/);
  if (conversationSettingsMatch && ctx.request.method === "PATCH") {
    return updateConversationSettings(ctx, conversationSettingsMatch[1]);
  }

  const conversationMatch = ctx.url.pathname.match(/^\/v1\/conversations\/([^/]+)$/);
  if (conversationMatch && ctx.request.method === "PATCH") {
    return updateConversation(ctx, conversationMatch[1]);
  }

  const conversationMembersMatch = ctx.url.pathname.match(/^\/v1\/conversations\/([^/]+)\/members$/);
  if (conversationMembersMatch && ctx.request.method === "POST") {
    return addConversationMembers(ctx, conversationMembersMatch[1]);
  }

  const leaveConversationMatch = ctx.url.pathname.match(/^\/v1\/conversations\/([^/]+)\/members\/me$/);
  if (leaveConversationMatch && ctx.request.method === "DELETE") {
    return leaveConversation(ctx, leaveConversationMatch[1]);
  }

  const deleteMessageMatch = ctx.url.pathname.match(/^\/v1\/conversations\/([^/]+)\/messages\/([^/]+)$/);
  if (deleteMessageMatch && ctx.request.method === "DELETE") {
    return deleteMessage(ctx, deleteMessageMatch[1], deleteMessageMatch[2]);
  }

  const friendRequestActionMatch = ctx.url.pathname.match(/^\/v1\/friend-requests\/([^/]+)\/(accept|reject)$/);
  if (friendRequestActionMatch && ctx.request.method === "POST") {
    return friendRequestActionMatch[2] === "accept"
      ? acceptFriendRequest(ctx, friendRequestActionMatch[1])
      : rejectFriendRequest(ctx, friendRequestActionMatch[1]);
  }

  const friendRequestMatch = ctx.url.pathname.match(/^\/v1\/friend-requests\/([^/]+)$/);
  if (friendRequestMatch && ctx.request.method === "DELETE") {
    return cancelFriendRequest(ctx, friendRequestMatch[1]);
  }

  const reportPostMatch = ctx.url.pathname.match(/^\/v1\/open\/posts\/([^/]+)\/report$/);
  if (reportPostMatch && ctx.request.method === "POST") {
    return report(ctx, "public_post", reportPostMatch[1]);
  }

  const blockAuthorMatch = ctx.url.pathname.match(/^\/v1\/open\/authors\/([^/]+)\/block$/);
  if (blockAuthorMatch && ctx.request.method === "POST") {
    return blockAuthor(ctx, blockAuthorMatch[1]);
  }

  const userBlockMatch = ctx.url.pathname.match(/^\/v1\/users\/([^/]+)\/block$/);
  if (userBlockMatch && ctx.request.method === "POST") {
    return blockUser(ctx, userBlockMatch[1]);
  }
  if (userBlockMatch && ctx.request.method === "DELETE") {
    return unblockUser(ctx, userBlockMatch[1]);
  }

  const userReportMatch = ctx.url.pathname.match(/^\/v1\/users\/([^/]+)\/report$/);
  if (userReportMatch && ctx.request.method === "POST") {
    return report(ctx, "user", userReportMatch[1]);
  }

  const conversationReportMatch = ctx.url.pathname.match(/^\/v1\/conversations\/([^/]+)\/report$/);
  if (conversationReportMatch && ctx.request.method === "POST") {
    return report(ctx, "conversation", conversationReportMatch[1]);
  }

  const messageReportMatch = ctx.url.pathname.match(/^\/v1\/messages\/([^/]+)\/report$/);
  if (messageReportMatch && ctx.request.method === "POST") {
    return report(ctx, "message", messageReportMatch[1]);
  }

  return sendJson(ctx.response, 404, { error: "not_found" });
}

async function register(ctx: RequestContext): Promise<void> {
  const body = await parseJson<{ email: string; password: string; displayName: string; tsumugiId: string }>(ctx.request);
  const email = normalizeEmail(body.email);
  const tsumugiId = normalizeTsumugiId(body.tsumugiId);
  if (!email || !body.password || body.password.length < 12 || !body.displayName?.trim() || !validTsumugiId(tsumugiId)) {
    return sendJson(ctx.response, 422, { error: "invalid_registration" });
  }

  const userId = randomUUID();
  const password = hashPassword(body.password);
  await db.transaction(async (client) => {
    await client.query("insert into users (id, email, password_hash) values ($1, $2, $3)", [userId, email, password]);
    await client.query(
      "insert into profiles (user_id, display_name, tsumugi_id, bio, visibility) values ($1, $2, $3, '', 'friends_only')",
      [userId, body.displayName.trim(), tsumugiId],
    );
  });

  const token = issueSessionToken(userId, config.sessionSecret);
  await persistSession(userId, token);
  return sendJson(ctx.response, 201, { token, profile: await getProfile(userId) });
}

async function login(ctx: RequestContext): Promise<void> {
  const body = await parseJson<{ email: string; password: string }>(ctx.request);
  const email = normalizeEmail(body.email);
  const user = await db.one<{ id: string; password_hash: string }>(
    "select id, password_hash from users where email = $1 and deleted_at is null",
    [email],
  );
  if (!user || !verifyPassword(body.password ?? "", user.password_hash)) {
    return sendJson(ctx.response, 401, { error: "invalid_credentials" });
  }
  const token = issueSessionToken(user.id, config.sessionSecret);
  await persistSession(user.id, token);
  return sendJson(ctx.response, 200, { token, profile: await getProfile(user.id) });
}

async function logout(ctx: RequestContext): Promise<void> {
  const token = bearerToken(ctx.request);
  if (!token) {
    return sendJson(ctx.response, 401, { error: "unauthorized" });
  }
  await db.query(
    "update sessions set revoked_at = now() where user_id = $1 and token_hash = $2 and revoked_at is null",
    [ctx.userId!, tokenHash(token, config.sessionSecret)],
  );
  return sendJson(ctx.response, 200, { ok: true });
}

async function profileMe(ctx: RequestContext): Promise<void> {
  return sendJson(ctx.response, 200, { profile: await getProfile(ctx.userId!) });
}

async function updateProfile(ctx: RequestContext): Promise<void> {
  const body = await parseJson<{ displayName: string; tsumugiId: string; bio: string; visibility: string }>(ctx.request);
  const displayName = body.displayName?.trim();
  const tsumugiId = normalizeTsumugiId(body.tsumugiId);
  const visibility = visibilityToDb(body.visibility);
  if (!displayName || !validTsumugiId(tsumugiId) || !visibility) {
    return sendJson(ctx.response, 422, { error: "invalid_profile" });
  }
  await db.query(
    "update profiles set display_name = $1, tsumugi_id = $2, bio = $3, visibility = $4, updated_at = now() where user_id = $5",
    [displayName, tsumugiId, body.bio?.trim() ?? "", visibility, ctx.userId!],
  );
  return sendJson(ctx.response, 200, { profile: await getProfile(ctx.userId!) });
}

async function deleteAccount(ctx: RequestContext): Promise<void> {
  await db.transaction(async (client) => {
    await client.query(
      `insert into audit_logs (actor_id, action, subject_type, subject_id)
       values (null, 'account.deleted', 'user', $1)`,
      [ctx.userId!],
    );
    await client.query("update sessions set revoked_at = now() where user_id = $1 and revoked_at is null", [ctx.userId!]);
    await client.query("update devices set disabled_at = now() where user_id = $1 and disabled_at is null", [ctx.userId!]);
    await client.query("update public_posts set deleted_at = now() where author_id = $1 and deleted_at is null", [ctx.userId!]);
    await client.query("delete from friendships where user_id = $1 or friend_id = $1", [ctx.userId!]);
    await client.query(
      "update friend_requests set status = 'cancelled', updated_at = now() where (requester_id = $1 or recipient_id = $1) and status = 'pending'",
      [ctx.userId!],
    );
    await client.query(
      "update conversation_members set left_at = now() where user_id = $1 and left_at is null",
      [ctx.userId!],
    );
    await client.query(
      `update profiles
          set display_name = '退会済み',
              tsumugi_id = 'deleted_' || replace(user_id::text, '-', ''),
              bio = '',
              visibility = 'private',
              updated_at = now()
        where user_id = $1`,
      [ctx.userId!],
    );
    await client.query(
      `update users
          set email = 'deleted+' || replace(id::text, '-', '') || '@deleted.invalid',
              password_hash = 'deleted',
              deleted_at = now(),
              updated_at = now()
        where id = $1 and deleted_at is null`,
      [ctx.userId!],
    );
  });
  return sendJson(ctx.response, 200, { ok: true });
}

async function friends(ctx: RequestContext): Promise<void> {
  const rows = await db.query<ProfileRow>(
    `select p.user_id, p.display_name, p.tsumugi_id, p.bio, p.visibility
       from friendships f
       join users u on u.id = f.friend_id and u.deleted_at is null
       join profiles p on p.user_id = f.friend_id
      where f.user_id = $1
        and not exists (
          select 1 from blocks b
           where (b.blocker_id = $1 and b.blocked_id = f.friend_id)
              or (b.blocker_id = f.friend_id and b.blocked_id = $1)
        )
      order by p.display_name asc`,
    [ctx.userId!],
  );
  return sendJson(ctx.response, 200, { friends: rows.map(profileJson) });
}

async function blocks(ctx: RequestContext): Promise<void> {
  const rows = await db.query<ProfileRow>(
    `select p.user_id, p.display_name, p.tsumugi_id, p.bio, p.visibility
       from blocks b
       join profiles p on p.user_id = b.blocked_id
      where b.blocker_id = $1
      order by b.created_at desc`,
    [ctx.userId!],
  );
  return sendJson(ctx.response, 200, { blocked: rows.map(profileJson) });
}

async function createFriendRequest(ctx: RequestContext): Promise<void> {
  const body = await parseJson<{ tsumugiId: string }>(ctx.request);
  const tsumugiId = normalizeTsumugiId(body.tsumugiId);
  const recipient = await db.one<{ user_id: string }>("select user_id from profiles where tsumugi_id = $1", [tsumugiId]);
  if (!recipient || recipient.user_id === ctx.userId) {
    return sendJson(ctx.response, 404, { error: "recipient_not_found" });
  }
  const blocked = await db.one<{ blocked: boolean }>(
    `select exists(
       select 1 from blocks
        where (blocker_id = $1 and blocked_id = $2)
           or (blocker_id = $2 and blocked_id = $1)
     ) as blocked`,
    [ctx.userId!, recipient.user_id],
  );
  if (blocked?.blocked) {
    return sendJson(ctx.response, 404, { error: "recipient_not_found" });
  }
  const row = await db.one<{ id: string }>(
    `insert into friend_requests (requester_id, recipient_id)
      values ($1, $2)
      on conflict (requester_id, recipient_id) do update set status = 'pending', updated_at = now()
      returning id`,
    [ctx.userId!, recipient.user_id],
  );
  return sendJson(ctx.response, 201, { requestId: row?.id });
}

async function friendRequests(ctx: RequestContext): Promise<void> {
  const received = await db.query(
    `select fr.id, fr.status, fr.created_at, p.user_id, p.display_name, p.tsumugi_id, p.bio, p.visibility
       from friend_requests fr
       join profiles p on p.user_id = fr.requester_id
      where fr.recipient_id = $1 and fr.status = 'pending'
      order by fr.created_at desc`,
    [ctx.userId!],
  );
  const sent = await db.query(
    `select fr.id, fr.status, fr.created_at, p.user_id, p.display_name, p.tsumugi_id, p.bio, p.visibility
       from friend_requests fr
       join profiles p on p.user_id = fr.recipient_id
      where fr.requester_id = $1 and fr.status = 'pending'
      order by fr.created_at desc`,
    [ctx.userId!],
  );
  return sendJson(ctx.response, 200, {
    received: received.map(friendRequestJson),
    sent: sent.map(friendRequestJson),
  });
}

async function acceptFriendRequest(ctx: RequestContext, requestId: string): Promise<void> {
  const accepted = await db.transaction(async (client) => {
    const result = await client.query<{ requester_id: string }>(
      `select requester_id
         from friend_requests
        where id = $1 and recipient_id = $2 and status = 'pending'
        for update`,
      [requestId, ctx.userId!],
    );
    const requesterId = result.rows[0]?.requester_id;
    if (!requesterId) {
      return false;
    }
    await client.query("update friend_requests set status = 'accepted', updated_at = now() where id = $1", [requestId]);
    await client.query(
      `insert into friendships (user_id, friend_id)
       values ($1, $2), ($2, $1)
       on conflict (user_id, friend_id) do nothing`,
      [ctx.userId!, requesterId],
    );
    return true;
  });
  return accepted
    ? sendJson(ctx.response, 200, { ok: true })
    : sendJson(ctx.response, 404, { error: "friend_request_not_found" });
}

async function rejectFriendRequest(ctx: RequestContext, requestId: string): Promise<void> {
  const rows = await db.query<{ id: string }>(
    `update friend_requests
        set status = 'rejected', updated_at = now()
      where id = $1 and recipient_id = $2 and status = 'pending'
      returning id`,
    [requestId, ctx.userId!],
  );
  return rows.length > 0
    ? sendJson(ctx.response, 200, { ok: true })
    : sendJson(ctx.response, 404, { error: "friend_request_not_found" });
}

async function cancelFriendRequest(ctx: RequestContext, requestId: string): Promise<void> {
  const rows = await db.query<{ id: string }>(
    `update friend_requests
        set status = 'cancelled', updated_at = now()
      where id = $1 and requester_id = $2 and status = 'pending'
      returning id`,
    [requestId, ctx.userId!],
  );
  return rows.length > 0
    ? sendJson(ctx.response, 200, { ok: true })
    : sendJson(ctx.response, 404, { error: "friend_request_not_found" });
}

async function conversations(ctx: RequestContext): Promise<void> {
  const rows = await db.query<ConversationRow & { members: string[]; unread_count: number; is_muted: boolean }>(
    `select c.id,
            c.kind,
            coalesce(c.title, max(p.display_name) filter (where member.user_id <> $1), '') as title,
            array_agg(distinct p.display_name order by p.display_name) as members,
            count(distinct message.id) filter (
              where message.sender_id <> $1
                and message.deleted_at is null
                and message.created_at > coalesce(last_read.created_at, '-infinity'::timestamptz)
            )::int as unread_count,
            (self_member.muted_until is not null and self_member.muted_until > now()) as is_muted
       from conversations c
       join conversation_members self_member on self_member.conversation_id = c.id and self_member.user_id = $1 and self_member.left_at is null
       join conversation_members member on member.conversation_id = c.id and member.left_at is null
       join profiles p on p.user_id = member.user_id
       left join messages last_read on last_read.id = self_member.last_read_message_id
       left join messages message on message.conversation_id = c.id
      group by c.id, self_member.muted_until, last_read.created_at
      order by c.updated_at desc`,
    [ctx.userId!],
  );
  return sendJson(ctx.response, 200, {
    conversations: rows.map((row) => ({
      id: row.id,
      kind: row.kind,
      title: row.title ?? "",
      members: row.members,
      unreadCount: row.unread_count,
      isMuted: row.is_muted,
    })),
  });
}

async function createConversation(ctx: RequestContext): Promise<void> {
  const body = await parseJson<{ kind: "direct" | "group"; title?: string; memberIds: string[] }>(ctx.request);
  if (!["direct", "group"].includes(body.kind) || !Array.isArray(body.memberIds)) {
    return sendJson(ctx.response, 422, { error: "invalid_conversation" });
  }
  const memberIds = [...new Set(body.memberIds)].filter((memberId) => memberId !== ctx.userId);
  const expectedCount = body.kind === "direct" ? 1 : 2;
  if (memberIds.length < expectedCount || (body.kind === "direct" && memberIds.length !== 1)) {
    return sendJson(ctx.response, 422, { error: "invalid_conversation_members" });
  }
  const title = body.kind === "group" ? body.title?.trim() ?? "" : null;
  if (body.kind === "group" && !title) {
    return sendJson(ctx.response, 422, { error: "invalid_conversation_title" });
  }

  const eligibleMembers = await db.query<{ friend_id: string }>(
    `select f.friend_id
       from friendships f
       join users u on u.id = f.friend_id and u.deleted_at is null
      where f.user_id = $1
        and f.friend_id = any($2::uuid[])
        and not exists (
          select 1 from blocks b
           where (b.blocker_id = $1 and b.blocked_id = f.friend_id)
              or (b.blocker_id = f.friend_id and b.blocked_id = $1)
        )`,
    [ctx.userId!, memberIds],
  );
  if (eligibleMembers.length !== memberIds.length) {
    return sendJson(ctx.response, 422, { error: "ineligible_conversation_member" });
  }

  const directKey = body.kind === "direct" ? [ctx.userId!, memberIds[0]].sort().join(":") : null;
  if (directKey) {
    const existing = await db.one<{ id: string }>(
      "select id from conversations where kind = 'direct' and direct_key = $1",
      [directKey],
    );
    if (existing) {
      return sendJson(ctx.response, 200, { id: existing.id });
    }
  }

  const conversationId = randomUUID();
  await db.transaction(async (client) => {
    await client.query("insert into conversations (id, kind, title, direct_key, created_by) values ($1, $2, $3, $4, $5)", [
      conversationId,
      body.kind,
      title,
      directKey,
      ctx.userId!,
    ]);
    const uniqueMemberIds = [ctx.userId!, ...memberIds];
    for (const memberId of uniqueMemberIds) {
      await client.query("insert into conversation_members (conversation_id, user_id) values ($1, $2)", [conversationId, memberId]);
    }
  });
  return sendJson(ctx.response, 201, { id: conversationId });
}

async function messages(ctx: RequestContext, conversationId: string): Promise<void> {
  if (!(await isConversationMember(ctx.userId!, conversationId))) {
    return sendJson(ctx.response, 404, { error: "conversation_not_found" });
  }
  const rows = await db.query<MessageRow>(
    `select m.id, m.conversation_id, m.sender_id, p.display_name as sender_name, m.body, m.created_at
       from messages m
       join profiles p on p.user_id = m.sender_id
      where m.conversation_id = $1 and m.deleted_at is null
      order by m.created_at asc
      limit 200`,
    [conversationId],
  );
  return sendJson(ctx.response, 200, { messages: rows.map(messageJson) });
}

async function createMessage(ctx: RequestContext, conversationId: string): Promise<void> {
  if (!(await isConversationMember(ctx.userId!, conversationId))) {
    return sendJson(ctx.response, 404, { error: "conversation_not_found" });
  }
  const body = await parseJson<{ body: string }>(ctx.request);
  const messageBody = body.body?.trim();
  if (!messageBody || messageBody.length > 4000) {
    return sendJson(ctx.response, 422, { error: "invalid_message" });
  }
  const row = await db.one<MessageRow>(
    `with inserted as (
       insert into messages (conversation_id, sender_id, body)
       values ($1, $2, $3)
       returning id, conversation_id, sender_id, body, created_at
     )
     select i.id, i.conversation_id, i.sender_id, p.display_name as sender_name, i.body, i.created_at
       from inserted i
       join profiles p on p.user_id = i.sender_id`,
    [conversationId, ctx.userId!, messageBody],
  );
  await db.query("update conversations set updated_at = now() where id = $1", [conversationId]);
  const memberRows = await db.query<{ user_id: string }>(
    "select user_id from conversation_members where conversation_id = $1 and left_at is null",
    [conversationId],
  );
  const message = row ? messageJson(row) : null;
  realtime.broadcast(
    memberRows.map((member) => member.user_id),
    { type: "message.created", payload: { conversationId, message } },
  );
  await notifyConversationMembers(conversationId, ctx.userId!);
  return sendJson(ctx.response, 201, { message });
}

async function markRead(ctx: RequestContext, conversationId: string): Promise<void> {
  if (!(await isConversationMember(ctx.userId!, conversationId))) {
    return sendJson(ctx.response, 404, { error: "conversation_not_found" });
  }
  const latest = await db.one<{ id: string }>(
    "select id from messages where conversation_id = $1 and deleted_at is null order by created_at desc limit 1",
    [conversationId],
  );
  if (latest) {
    await db.query(
      "insert into message_receipts (message_id, user_id) values ($1, $2) on conflict (message_id, user_id) do update set read_at = now()",
      [latest.id, ctx.userId!],
    );
    await db.query("update conversation_members set last_read_message_id = $1 where conversation_id = $2 and user_id = $3", [
      latest.id,
      conversationId,
      ctx.userId!,
    ]);
  }
  const members = await db.query<{ user_id: string }>(
    "select user_id from conversation_members where conversation_id = $1 and left_at is null",
    [conversationId],
  );
  realtime.broadcast(
    members.map((member) => member.user_id),
    { type: "conversation.read", payload: { conversationId, userId: ctx.userId!, messageId: latest?.id ?? null } },
  );
  return sendJson(ctx.response, 200, { ok: true });
}

async function updateConversationSettings(ctx: RequestContext, conversationId: string): Promise<void> {
  const body = await parseJson<{ muted: boolean }>(ctx.request);
  if (typeof body.muted !== "boolean") {
    return sendJson(ctx.response, 422, { error: "invalid_conversation_settings" });
  }
  const rows = await db.query<{ conversation_id: string }>(
    `update conversation_members
        set muted_until = case when $1 then 'infinity'::timestamptz else null end
      where conversation_id = $2 and user_id = $3 and left_at is null
      returning conversation_id`,
    [body.muted, conversationId, ctx.userId!],
  );
  return rows.length > 0
    ? sendJson(ctx.response, 200, { ok: true })
    : sendJson(ctx.response, 404, { error: "conversation_not_found" });
}

async function updateConversation(ctx: RequestContext, conversationId: string): Promise<void> {
  const body = await parseJson<{ title: string }>(ctx.request);
  const title = body.title?.trim();
  if (!title || title.length > 100 || !(await isConversationMember(ctx.userId!, conversationId))) {
    return sendJson(ctx.response, 422, { error: "invalid_conversation" });
  }
  const rows = await db.query<{ id: string }>(
    "update conversations set title = $1, updated_at = now() where id = $2 and kind = 'group' returning id",
    [title, conversationId],
  );
  return rows.length > 0
    ? sendJson(ctx.response, 200, { ok: true })
    : sendJson(ctx.response, 404, { error: "conversation_not_found" });
}

async function addConversationMembers(ctx: RequestContext, conversationId: string): Promise<void> {
  const body = await parseJson<{ memberIds: string[] }>(ctx.request);
  const memberIds = [...new Set(body.memberIds ?? [])].filter((id) => id !== ctx.userId);
  if (memberIds.length === 0 || !(await isConversationMember(ctx.userId!, conversationId))) {
    return sendJson(ctx.response, 422, { error: "invalid_conversation_members" });
  }
  const eligible = await db.query<{ friend_id: string }>(
    `select f.friend_id
       from friendships f
       join users u on u.id = f.friend_id and u.deleted_at is null
      where f.user_id = $1 and f.friend_id = any($2::uuid[])
        and not exists (
          select 1 from blocks b
           where (b.blocker_id = $1 and b.blocked_id = f.friend_id)
              or (b.blocker_id = f.friend_id and b.blocked_id = $1)
        )`,
    [ctx.userId!, memberIds],
  );
  if (eligible.length !== memberIds.length) {
    return sendJson(ctx.response, 422, { error: "ineligible_conversation_member" });
  }
  await db.transaction(async (client) => {
    for (const memberId of memberIds) {
      await client.query(
        `insert into conversation_members (conversation_id, user_id)
         values ($1, $2)
         on conflict (conversation_id, user_id) do update set left_at = null, joined_at = now()`,
        [conversationId, memberId],
      );
    }
    await client.query("update conversations set updated_at = now() where id = $1", [conversationId]);
  });
  return sendJson(ctx.response, 200, { ok: true });
}

async function leaveConversation(ctx: RequestContext, conversationId: string): Promise<void> {
  const rows = await db.query<{ conversation_id: string }>(
    `update conversation_members set left_at = now()
      where conversation_id = $1 and user_id = $2 and left_at is null
      returning conversation_id`,
    [conversationId, ctx.userId!],
  );
  return rows.length > 0
    ? sendJson(ctx.response, 200, { ok: true })
    : sendJson(ctx.response, 404, { error: "conversation_not_found" });
}

async function deleteMessage(ctx: RequestContext, conversationId: string, messageId: string): Promise<void> {
  const rows = await db.query<{ id: string }>(
    `update messages set deleted_at = now()
      where id = $1 and conversation_id = $2 and sender_id = $3 and deleted_at is null
      returning id`,
    [messageId, conversationId, ctx.userId!],
  );
  return rows.length > 0
    ? sendJson(ctx.response, 200, { ok: true })
    : sendJson(ctx.response, 404, { error: "message_not_found" });
}

async function registerDevice(ctx: RequestContext): Promise<void> {
  const body = await parseJson<{ apnsToken: string; environment: "sandbox" | "production" }>(ctx.request);
  if (!body.apnsToken || !["sandbox", "production"].includes(body.environment)) {
    return sendJson(ctx.response, 422, { error: "invalid_device" });
  }
  await db.query(
    `insert into devices (user_id, apns_token_hash, apns_token_ciphertext, environment, last_seen_at)
      values ($1, $2, $3, $4, now())
      on conflict (user_id, apns_token_hash)
      do update set apns_token_ciphertext = excluded.apns_token_ciphertext, environment = excluded.environment, last_seen_at = now(), disabled_at = null`,
    [
      ctx.userId!,
      hashDeviceToken(body.apnsToken),
      encryptDeviceToken(body.apnsToken, config.deviceTokenEncryptionKey),
      body.environment,
    ],
  );
  return sendJson(ctx.response, 201, { ok: true });
}

async function notificationSettings(ctx: RequestContext): Promise<void> {
  const row = await db.one<{
    messages_enabled: boolean;
    friend_requests_enabled: boolean;
    group_invites_enabled: boolean;
    show_message_preview: boolean;
  }>(
    `select messages_enabled, friend_requests_enabled, group_invites_enabled, show_message_preview
       from notification_settings where user_id = $1`,
    [ctx.userId!],
  );
  return sendJson(ctx.response, 200, {
    settings: {
      messagesEnabled: row?.messages_enabled ?? true,
      friendRequestsEnabled: row?.friend_requests_enabled ?? true,
      groupInvitesEnabled: row?.group_invites_enabled ?? true,
      showMessagePreview: row?.show_message_preview ?? false,
    },
  });
}

async function updateNotificationSettings(ctx: RequestContext): Promise<void> {
  const body = await parseJson<{
    messagesEnabled: boolean;
    friendRequestsEnabled: boolean;
    groupInvitesEnabled: boolean;
    showMessagePreview: boolean;
  }>(ctx.request);
  if (
    typeof body.messagesEnabled !== "boolean" ||
    typeof body.friendRequestsEnabled !== "boolean" ||
    typeof body.groupInvitesEnabled !== "boolean" ||
    typeof body.showMessagePreview !== "boolean"
  ) {
    return sendJson(ctx.response, 422, { error: "invalid_notification_settings" });
  }
  await db.query(
    `insert into notification_settings
      (user_id, messages_enabled, friend_requests_enabled, group_invites_enabled, show_message_preview)
     values ($1, $2, $3, $4, $5)
     on conflict (user_id) do update set
       messages_enabled = excluded.messages_enabled,
       friend_requests_enabled = excluded.friend_requests_enabled,
       group_invites_enabled = excluded.group_invites_enabled,
       show_message_preview = excluded.show_message_preview,
       updated_at = now()`,
    [
      ctx.userId!,
      body.messagesEnabled,
      body.friendRequestsEnabled,
      body.groupInvitesEnabled,
      body.showMessagePreview && body.messagesEnabled,
    ],
  );
  return sendJson(ctx.response, 200, { ok: true });
}

async function listOpenPosts(ctx: RequestContext): Promise<void> {
  const rows = await db.query(
    `select pp.id, pp.author_id, p.display_name as author_name, p.tsumugi_id as author_tsumugi_id, pp.body, pp.created_at
       from public_posts pp
       join profiles p on p.user_id = pp.author_id
      where pp.deleted_at is null
        and not exists (
          select 1 from blocks b where b.blocker_id = $1 and b.blocked_id = pp.author_id
        )
      order by pp.created_at desc
      limit 100`,
    [ctx.userId!],
  );
  return sendJson(ctx.response, 200, { posts: rows.map(openPostJson) });
}

async function createOpenPost(ctx: RequestContext): Promise<void> {
  const body = await parseJson<{ body: string }>(ctx.request);
  const postBody = body.body?.trim();
  if (!postBody || postBody.length > 280) {
    return sendJson(ctx.response, 422, { error: "invalid_post" });
  }
  const row = await db.one(
    `with inserted as (
       insert into public_posts (author_id, body)
       values ($1, $2)
       returning id, author_id, body, created_at
     )
     select i.id, i.author_id, p.display_name as author_name, p.tsumugi_id as author_tsumugi_id, i.body, i.created_at
       from inserted i
       join profiles p on p.user_id = i.author_id`,
    [ctx.userId!, postBody],
  );
  const post = row ? openPostJson(row) : null;
  realtime.broadcast([ctx.userId!], { type: "public_post.created", payload: { post } });
  return sendJson(ctx.response, 201, { post });
}

async function report(ctx: RequestContext, targetType: string, targetId: string): Promise<void> {
  const body = await parseJson<{ reason: string; detail?: string }>(ctx.request);
  await db.query(
    "insert into safety_reports (reporter_id, target_type, target_id, reason, detail) values ($1, $2, $3, $4, $5)",
    [ctx.userId!, targetType, targetId, body.reason ?? "other", body.detail?.trim() ?? ""],
  );
  return sendJson(ctx.response, 201, { ok: true });
}

async function blockAuthor(ctx: RequestContext, authorId: string): Promise<void> {
  await db.query(
    "insert into blocks (blocker_id, blocked_id) values ($1, $2) on conflict (blocker_id, blocked_id) do nothing",
    [ctx.userId!, authorId],
  );
  return sendJson(ctx.response, 201, { ok: true });
}

async function blockUser(ctx: RequestContext, userId: string): Promise<void> {
  if (userId === ctx.userId) {
    return sendJson(ctx.response, 422, { error: "cannot_block_self" });
  }
  await db.transaction(async (client) => {
    await client.query(
      "insert into blocks (blocker_id, blocked_id) values ($1, $2) on conflict (blocker_id, blocked_id) do nothing",
      [ctx.userId!, userId],
    );
    await client.query("delete from friendships where (user_id = $1 and friend_id = $2) or (user_id = $2 and friend_id = $1)", [
      ctx.userId!,
      userId,
    ]);
    await client.query(
      "update friend_requests set status = 'cancelled', updated_at = now() where ((requester_id = $1 and recipient_id = $2) or (requester_id = $2 and recipient_id = $1)) and status = 'pending'",
      [ctx.userId!, userId],
    );
  });
  return sendJson(ctx.response, 201, { ok: true });
}

async function unblockUser(ctx: RequestContext, userId: string): Promise<void> {
  await db.query("delete from blocks where blocker_id = $1 and blocked_id = $2", [ctx.userId!, userId]);
  return sendJson(ctx.response, 200, { ok: true });
}

async function getProfile(userId: string): Promise<ReturnType<typeof profileJson> | null> {
  const row = await db.one<ProfileRow & { email: string }>(
    `select p.user_id, u.email, p.display_name, p.tsumugi_id, p.bio, p.visibility
       from profiles p
       join users u on u.id = p.user_id
      where p.user_id = $1`,
    [userId],
  );
  return row ? profileJson(row) : null;
}

async function persistSession(userId: string, token: string): Promise<void> {
  await db.query("insert into sessions (user_id, token_hash, expires_at) values ($1, $2, now() + interval '30 days')", [
    userId,
    tokenHash(token, config.sessionSecret),
  ]);
}

async function isConversationMember(userId: string, conversationId: string): Promise<boolean> {
  const row = await db.one<{ exists: boolean }>(
    "select exists(select 1 from conversation_members where user_id = $1 and conversation_id = $2 and left_at is null)",
    [userId, conversationId],
  );
  return row?.exists ?? false;
}

async function notifyConversationMembers(conversationId: string, senderId: string): Promise<void> {
  const rows = await db.query<{ apns_token_ciphertext: string; environment: "sandbox" | "production" }>(
    `select d.apns_token_ciphertext, d.environment
       from devices d
       join conversation_members cm on cm.user_id = d.user_id
       left join notification_settings ns on ns.user_id = d.user_id
      where cm.conversation_id = $1
        and cm.user_id <> $2
        and cm.left_at is null
        and (cm.muted_until is null or cm.muted_until <= now())
        and coalesce(ns.messages_enabled, true)
        and d.disabled_at is null`,
    [conversationId, senderId],
  );
  const results = await Promise.allSettled(
    rows.map(async (row) => {
      const deviceToken = decryptDeviceToken(row.apns_token_ciphertext, config.deviceTokenEncryptionKey);
      await apns.sendAlert(deviceToken, safeMessageNotification(conversationId), row.environment);
    }),
  );
  const failureCount = results.filter((result) => result.status === "rejected").length;
  if (failureCount > 0) {
    console.error(`Failed to deliver ${failureCount} APNs notification(s)`);
  }
}

async function authenticate(request: IncomingMessage): Promise<string | null> {
  const token = bearerToken(request);
  if (!token) {
    return null;
  }
  return authenticateToken(token);
}

async function authenticateToken(token: string): Promise<string | null> {
  const userId = verifySessionToken(token, config.sessionSecret);
  if (!userId) {
    return null;
  }
  const session = await db.one<{ valid: boolean }>(
    `select exists(
       select 1
         from sessions s
         join users u on u.id = s.user_id
        where s.user_id = $1
          and s.token_hash = $2
          and s.revoked_at is null
          and s.expires_at > now()
          and u.deleted_at is null
     ) as valid`,
    [userId, tokenHash(token, config.sessionSecret)],
  );
  return session?.valid ? userId : null;
}

function sendJson(response: ServerResponse, status: number, body: unknown): void {
  response.statusCode = status;
  response.setHeader("content-type", "application/json; charset=utf-8");
  response.end(JSON.stringify(body));
}

async function parseJson<T>(request: IncomingMessage): Promise<T> {
  const chunks: Buffer[] = [];
  let byteCount = 0;
  for await (const chunk of request) {
    const buffer = Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk);
    byteCount += buffer.length;
    if (byteCount > 64 * 1024) {
      throw new RequestError(413, "request_body_too_large");
    }
    chunks.push(buffer);
  }
  const raw = Buffer.concat(chunks).toString("utf8");
  if (!raw) {
    return {} as T;
  }
  try {
    return JSON.parse(raw) as T;
  } catch {
    throw new RequestError(400, "invalid_json");
  }
}

function profileJson(row: ProfileRow) {
  return {
    id: row.user_id,
    email: row.email,
    displayName: row.display_name,
    tsumugiId: row.tsumugi_id,
    bio: row.bio,
    visibility: row.visibility,
  };
}

function messageJson(row: MessageRow) {
  return {
    id: row.id,
    conversationId: row.conversation_id,
    senderId: row.sender_id,
    senderName: row.sender_name,
    body: row.body,
    createdAt: row.created_at,
  };
}

function openPostJson(row: Record<string, unknown>) {
  return {
    id: row.id,
    authorId: row.author_id,
    authorName: row.author_name,
    authorTsumugiId: row.author_tsumugi_id,
    body: row.body,
    createdAt: row.created_at,
  };
}

function friendRequestJson(row: Record<string, unknown>) {
  return {
    id: row.id,
    status: row.status,
    createdAt: row.created_at,
    profile: {
      id: row.user_id,
      displayName: row.display_name,
      tsumugiId: row.tsumugi_id,
      bio: row.bio,
      visibility: row.visibility,
    },
  };
}

function normalizeEmail(value: string): string {
  return String(value ?? "").trim().toLowerCase();
}

function normalizeTsumugiId(value: string): string {
  const trimmed = String(value ?? "").trim();
  return (trimmed.startsWith("@") ? trimmed.slice(1) : trimmed).toLowerCase();
}

function validTsumugiId(value: string): boolean {
  return /^[a-z0-9][a-z0-9._-]{2,31}$/.test(value);
}

function visibilityToDb(value: string): "public" | "friends_only" | "private" | null {
  if (value === "everyone" || value === "public") return "public";
  if (value === "friendsOnly" || value === "friends_only") return "friends_only";
  if (value === "privateProfile" || value === "private") return "private";
  return null;
}

function bearerToken(request: IncomingMessage): string | null {
  const header = request.headers.authorization;
  return header?.startsWith("Bearer ") ? header.slice("Bearer ".length) : null;
}

function databaseErrorCode(error: unknown): string | null {
  return typeof error === "object" && error !== null && "code" in error && typeof error.code === "string"
    ? error.code
    : null;
}
