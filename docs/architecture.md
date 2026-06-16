# 技術アーキテクチャ

## 推奨構成

初期は、Web API とモバイルアプリを分離したクライアント・サーバー構成を推奨します。

```text
Mobile App / Web App
        |
        | HTTPS / WebSocket
        v
API Gateway / Backend
        |
        +-- Auth Service
        +-- User/Profile Service
        +-- Friendship Service
        +-- Conversation Service
        +-- Notification Service
        |
        +-- Relational Database
        +-- Object Storage
        +-- Cache / PubSub
        +-- Push Provider
```

## クライアント

### 初期候補

- モバイル: React Native または Flutter
- Web 管理・検証画面: Next.js

MVP でモバイル体験を重視する場合は React Native または Flutter を主軸にします。Web 版は初期検証・管理画面・サポート用途から始めるのが現実的です。

## バックエンド

### 推奨

- API: TypeScript / Node.js、または Go
- 通信: REST + WebSocket
- DB: PostgreSQL
- Cache / PubSub: Redis
- Object Storage: S3 互換ストレージ

### 理由

- PostgreSQL はユーザー、友だち、会話、メッセージ、権限の整合性を扱いやすい
- WebSocket によりリアルタイム受信を実現しやすい
- Redis PubSub により複数 API インスタンス間のメッセージ配信を拡張できる

## サービス境界

MVP では物理的にはモジュラーモノリスで開始し、論理境界を分けます。

- Auth: 認証、セッション、トークン
- User/Profile: 表示名、アイコン、公開範囲
- Friendship: 友だち申請、承認、ブロック
- Conversation: 1 対 1、グループ、メンバー権限
- Message: メッセージ送受信、既読、削除
- Notification: Push、アプリ内通知、ミュート設定

ユーザー数や組織要件が増えた段階で、通知やメッセージ配信を独立サービス化します。

## リアルタイム通信

### MVP

- WebSocket で会話単位の購読を行う
- 送信成功時にメッセージ ID を返す
- 受信側へ `message.created` イベントを配信する
- 接続断時は REST API で差分取得する

### 将来

- メッセージ配信キュー
- デバイスごとの配信状態
- オフライン同期
- E2EE 用の鍵配布・ローテーション

## 国内運用

初期から次を前提にします。

- 本番データは日本国内リージョンに保存
- バックアップも国内リージョンを優先
- 運用者アクセスは監査ログ必須
- 本番 DB への直接アクセスを原則禁止
- 障害対応手順とデータ開示手順を文書化

## 可用性

MVP では単一リージョンの冗長構成から始めます。

- API は複数インスタンス
- DB は自動バックアップとリードレプリカ
- Redis はマネージド冗長構成
- Push 通知は外部プロバイダ障害時に再送できるようキュー化

## 監査性

次の操作は監査ログに残します。

- ログイン・ログアウト
- パスワード変更
- メールアドレス変更
- 友だち申請・承認・ブロック
- グループ権限変更
- 運用者による管理操作

メッセージ本文は監査ログに保存しません。
