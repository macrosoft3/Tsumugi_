# API 設計

## 基本方針

- REST API を基本とし、リアルタイム配信は WebSocket を使う
- API は JSON を返す
- 認証は Bearer Token
- ID は UUID
- 時刻は ISO 8601 UTC
- エラーは一貫した形式で返す

## エラー形式

```json
{
  "error": {
    "code": "friend_request_already_exists",
    "message": "Friend request already exists.",
    "details": {}
  }
}
```

## Auth

| Method | Path | 説明 |
| --- | --- | --- |
| POST | `/v1/auth/register` | ユーザー登録 |
| POST | `/v1/auth/login` | ログイン |
| POST | `/v1/auth/logout` | ログアウト |
| POST | `/v1/auth/refresh` | トークン更新 |
| POST | `/v1/auth/password/reset-request` | パスワード再設定開始 |
| POST | `/v1/auth/password/reset` | パスワード再設定 |
| POST | `/v1/auth/email/verify` | メール認証 |

## Profile

| Method | Path | 説明 |
| --- | --- | --- |
| GET | `/v1/me` | 自分のアカウント取得 |
| PATCH | `/v1/me/profile` | プロフィール更新 |
| GET | `/v1/users/{tsumugiId}` | 公開プロフィール取得 |
| DELETE | `/v1/account` | アカウント削除・識別情報の匿名化 |

## Friendship

| Method | Path | 説明 |
| --- | --- | --- |
| GET | `/v1/friends` | 友だち一覧 |
| POST | `/v1/friend-requests` | 友だち申請 |
| GET | `/v1/friend-requests` | 受信・送信申請一覧 |
| POST | `/v1/friend-requests/{id}/accept` | 申請承認 |
| POST | `/v1/friend-requests/{id}/reject` | 申請拒否 |
| DELETE | `/v1/friends/{userId}` | 友だち削除 |
| POST | `/v1/blocks` | ブロック |
| DELETE | `/v1/blocks/{userId}` | ブロック解除 |

## Conversation

| Method | Path | 説明 |
| --- | --- | --- |
| GET | `/v1/conversations` | 会話一覧 |
| POST | `/v1/conversations/direct` | 1 対 1 会話作成または取得 |
| POST | `/v1/conversations/groups` | グループ作成 |
| GET | `/v1/conversations/{id}` | 会話詳細 |
| PATCH | `/v1/conversations/{id}` | グループ情報更新 |
| POST | `/v1/conversations/{id}/members` | メンバー追加 |
| DELETE | `/v1/conversations/{id}/members/{userId}` | メンバー削除 |
| POST | `/v1/conversations/{id}/leave` | 退出 |

## Message

| Method | Path | 説明 |
| --- | --- | --- |
| GET | `/v1/conversations/{id}/messages` | メッセージ一覧 |
| POST | `/v1/conversations/{id}/messages` | メッセージ送信 |
| DELETE | `/v1/messages/{id}` | メッセージ削除 |
| POST | `/v1/messages/{id}/read` | 既読登録 |

## Notification

| Method | Path | 説明 |
| --- | --- | --- |
| GET | `/v1/notifications` | 通知一覧 |
| POST | `/v1/notifications/{id}/read` | 通知既読 |
| PATCH | `/v1/conversations/{id}/notification-settings` | 会話通知設定 |
| POST | `/v1/devices` | Push デバイス登録 |
| DELETE | `/v1/devices/{id}` | Push デバイス削除 |

## WebSocket

### 接続

```http
GET /v1/realtime HTTP/1.1
Host: api.example.jp
Upgrade: websocket
Authorization: Bearer {accessToken}
```

認証トークンはアクセスログや履歴へ残り得るURL・クエリ文字列には含めない。

### クライアントからのイベント

```json
{
  "type": "conversation.subscribe",
  "conversationId": "uuid"
}
```

```json
{
  "type": "typing.started",
  "conversationId": "uuid"
}
```

### サーバーからのイベント

```json
{
  "type": "message.created",
  "conversationId": "uuid",
  "message": {
    "id": "uuid",
    "senderId": "uuid",
    "type": "text",
    "body": "こんにちは",
    "createdAt": "2026-06-15T10:00:00Z"
  }
}
```

```json
{
  "type": "message.read",
  "conversationId": "uuid",
  "messageId": "uuid",
  "userId": "uuid",
  "readAt": "2026-06-15T10:01:00Z"
}
```

## 権限チェック

- 会話 API は `conversation_members` に存在するユーザーのみ許可
- グループ編集は owner または admin のみ許可
- 友だち申請はブロック関係がある場合に拒否
- メッセージ送信は退出済み・停止中ユーザーを拒否
- 運用者 API はユーザー API と完全に分離
