# データモデル

## エンティティ概要

```text
users
profiles
sessions
friend_requests
friendships
blocks
conversations
conversation_members
messages
message_receipts
notifications
devices
audit_logs
```

## users

認証の主体です。

| カラム | 型 | 説明 |
| --- | --- | --- |
| id | uuid | ユーザー ID |
| email | text | メールアドレス |
| password_hash | text | パスワードハッシュ |
| email_verified_at | timestamp | メール認証日時 |
| status | enum | active, suspended, deleted |
| created_at | timestamp | 作成日時 |
| updated_at | timestamp | 更新日時 |

## profiles

ユーザーの表示情報です。

| カラム | 型 | 説明 |
| --- | --- | --- |
| user_id | uuid | users.id |
| tsumugi_id | text | 検索用 ID |
| display_name | text | 表示名 |
| avatar_url | text | アイコン URL |
| bio | text | 自己紹介 |
| visibility | enum | public, friends, private |
| updated_at | timestamp | 更新日時 |

## friend_requests

友だち申請です。

| カラム | 型 | 説明 |
| --- | --- | --- |
| id | uuid | 申請 ID |
| requester_id | uuid | 申請者 |
| recipient_id | uuid | 受信者 |
| status | enum | pending, accepted, rejected, canceled |
| created_at | timestamp | 作成日時 |
| resolved_at | timestamp | 解決日時 |

## friendships

承認済みの友だち関係です。

| カラム | 型 | 説明 |
| --- | --- | --- |
| id | uuid | 友だち関係 ID |
| user_id | uuid | ユーザー |
| friend_id | uuid | 相手ユーザー |
| created_at | timestamp | 作成日時 |

`user_id` と `friend_id` は双方向検索しやすいように正規化方針を決めます。MVP では 2 行保存して読み取りを単純化する設計が実装しやすいです。

## blocks

ブロック関係です。

| カラム | 型 | 説明 |
| --- | --- | --- |
| blocker_id | uuid | ブロックしたユーザー |
| blocked_id | uuid | ブロックされたユーザー |
| created_at | timestamp | 作成日時 |

## conversations

1 対 1 またはグループ会話です。

| カラム | 型 | 説明 |
| --- | --- | --- |
| id | uuid | 会話 ID |
| type | enum | direct, group |
| title | text | グループ名 |
| avatar_url | text | グループアイコン |
| created_by | uuid | 作成者 |
| created_at | timestamp | 作成日時 |
| updated_at | timestamp | 更新日時 |

## conversation_members

会話の参加者と権限です。

| カラム | 型 | 説明 |
| --- | --- | --- |
| conversation_id | uuid | conversations.id |
| user_id | uuid | users.id |
| role | enum | owner, admin, member |
| joined_at | timestamp | 参加日時 |
| left_at | timestamp | 退出日時 |
| muted_until | timestamp | ミュート期限 |

## messages

メッセージ本文です。

| カラム | 型 | 説明 |
| --- | --- | --- |
| id | uuid | メッセージ ID |
| conversation_id | uuid | 会話 ID |
| sender_id | uuid | 送信者 |
| type | enum | text |
| body | text | 本文 |
| status | enum | active, deleted |
| created_at | timestamp | 作成日時 |
| edited_at | timestamp | 編集日時 |
| deleted_at | timestamp | 削除日時 |

将来の E2EE では `body` を暗号化ペイロードに置き換え、検索や通報対応の仕様を別途定義します。

## message_receipts

既読・配信状態です。

| カラム | 型 | 説明 |
| --- | --- | --- |
| message_id | uuid | messages.id |
| user_id | uuid | 受信者 |
| delivered_at | timestamp | 配信日時 |
| read_at | timestamp | 既読日時 |

## notifications

アプリ内通知です。

| カラム | 型 | 説明 |
| --- | --- | --- |
| id | uuid | 通知 ID |
| user_id | uuid | 宛先 |
| type | enum | message, friend_request, group_invite |
| payload | jsonb | 通知データ |
| read_at | timestamp | 既読日時 |
| created_at | timestamp | 作成日時 |

## devices

Push 通知対象デバイスです。

| カラム | 型 | 説明 |
| --- | --- | --- |
| id | uuid | デバイス ID |
| user_id | uuid | 所有者 |
| platform | enum | ios, android, web |
| push_token | text | Push トークン |
| last_seen_at | timestamp | 最終利用日時 |
| created_at | timestamp | 作成日時 |
