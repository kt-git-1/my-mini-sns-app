# 📘 miniSNS 設計書（MVP版）

## 1. システム概要

### 1.1 システム名
**miniSNS**

### 1.2 目的
ユーザーがサインアップ／ログインし、短文投稿（最大280文字）やフォロー・タイムライン表示を行えるシンプルなSNSアプリ。  
MVPとして**認証・投稿・フォロー・タイムライン表示**を実装対象とする。

### 1.3 構成概要
| 要素 | 使用技術 | 補足 |
|------|-----------|------|
| フロントエンド | Next.js 14 (App Router, TypeScript, Tailwind CSS) | JWTを使用してAPIと通信 |
| バックエンド | Spring Boot 3.3 (Java 21) | REST API, Spring Security, JPA |
| データベース | PostgreSQL 16 | Dockerでローカル起動 |
| インフラ | Docker Compose | DBのみDocker管理 |

---

## 2. システム構成図

```mermaid
flowchart LR
  A[Next.js Frontend] -->|HTTP/JSON + JWT| B[Spring Boot Backend]
  B -->|JPA| C[(PostgreSQL)]
```

---

## 3. 機能一覧

| 機能名 | 概要 | 主担当 |
|---------|-------|--------|
| ユーザー登録 | username + password で新規作成 | `/auth/signup` |
| ログイン | JWTトークンを発行 | `/auth/login` |
| 投稿 | 認証済ユーザーがテキスト投稿 | `/posts` |
| タイムライン表示 | 自分＋フォロー中ユーザーの投稿一覧 | `/timeline` |
| フォロー | 他ユーザーをフォロー／解除 | `/follows/{userId}` |

---

## 4. 画面設計（フロント）

| 画面 | パス | 主な要素 |
|------|------|-----------|
| Signup | `/signup` | username, password 入力フォーム |
| Login | `/login` | username, password 入力フォーム |
| Timeline | `/timeline` | 投稿一覧 + 投稿リンク + ログアウト |
| Compose | `/compose` | 投稿フォーム（280文字まで） |

---

## 5. API設計

| No | Method | Path | Request Body | Response | Auth | 概要 |
|----|---------|------|---------------|-----------|------|------|
| 1 | POST | `/auth/signup` | `{username, password}` | `{token, userId, username}` | × | 新規ユーザー登録 |
| 2 | POST | `/auth/login` | `{username, password}` | `{token, userId, username}` | × | JWT発行 |
| 3 | POST | `/posts` | `{content}` | `{id, content, createdAt}` | ○ | 投稿作成 |
| 4 | GET | `/timeline?cursor&size` | なし | `{items:[...], nextCursor}` | ○ | 投稿取得（ページング） |
| 5 | POST | `/follows/{userId}` | なし | 204 No Content | ○ | フォロー |
| 6 | DELETE | `/follows/{userId}` | なし | 204 No Content | ○ | アンフォロー |

---

## 6. ER図

```mermaid
erDiagram
  users {
    BIGSERIAL id PK
    VARCHAR(30) username
    VARCHAR password
    TIMESTAMPTZ created_at
  }

  posts {
    BIGSERIAL id PK
    BIGINT user_id FK
    VARCHAR(280) content
    TIMESTAMPTZ created_at
  }

  follows {
    BIGINT follower_id FK
    BIGINT followee_id FK
    TIMESTAMPTZ created_at
  }

  users ||--o{ posts : has
  users ||--o{ follows : follows
```

---

## 7. アーキテクチャ設計（バックエンド）

### 7.1 パッケージ構成
```
com.example.backend
├─ config/          # Security, JWT設定
├─ controller/      # RESTコントローラ層
├─ service/         # ビジネスロジック層
├─ repository/      # JPA Repository層
├─ entity/          # JPAエンティティ
└─ dto/             # API入出力DTO
```

### 7.2 層間関係
```
Controller → Service → Repository → DB
                  ↑
                 Entity ↔ DTO
```

### 7.3 認証構成
- 認証方式：JWT（HS256）
- ヘッダ形式：`Authorization: Bearer <token>`
- Security設定：
  - `/auth/**`：PermitAll
  - `/posts`, `/timeline`, `/follows/**`：認証必須

---

## 8. 主要クラス構成（例）

| 層 | クラス | 役割 |
|----|--------|------|
| Controller | `AuthController`, `PostController`, `TimelineController`, `FollowController` | APIエンドポイント実装 |
| Service | `AuthService`, `PostService`, `TimelineService`, `FollowService` | ビジネスロジック |
| Repository | `UserRepository`, `PostRepository`, `FollowRepository` | データアクセス |
| Entity | `User`, `Post`, `Follow` | JPAマッピング |
| Config | `SecurityConfig`, `JwtAuthFilter`, `JwtService` | 認証・認可設定 |

---

## 9. 認証・認可設計

| 項目 | 内容 |
|------|------|
| トークン発行 | `/auth/login` 時にHS256署名でJWT発行 |
| ペイロード | `{ user_id, username, roles, exp }` |
| 有効期限 | 1時間 |
| 検証方法 | `JwtAuthFilter` にて Authorization ヘッダを検証 |
| Principal | `@AuthenticationPrincipal AuthUser me` で利用可能 |

---

## 10. エラーレスポンス設計

| 状況 | HTTP | 例 |
|------|------|----|
| バリデーションエラー | 400 | `{ "message": "username must not be blank" }` |
| 認証失敗 | 401 | `{ "message": "invalid token" }` |
| 権限不足 | 403 | `{ "message": "forbidden" }` |
| 対象未存在 | 404 | `{ "message": "post not found" }` |
| サーバー内部エラー | 500 | `{ "message": "internal server error" }` |

---

## 11. テスト設計（概要）

| 種類 | 対象 | 使用ツール | 内容 |
|------|------|-------------|------|
| 単体テスト | Service層 | JUnit5, Mockito | 認証ロジック・投稿保存など |
| 統合テスト | Controller層 | SpringBootTest + Testcontainers | DB込みのAPI動作検証 |
| E2Eテスト | フロント | Playwright | サインアップ〜投稿までの流れ |

---

## 12. デプロイ・実行手順（ローカル）

1. PostgreSQL 起動  
   ```bash
   docker compose -f infra/docker-compose.yml up -d
   ```

2. バックエンド起動  
   ```bash
   cd backend
   ./gradlew bootRun
   ```

3. フロントエンド起動  
   ```bash
   cd frontend
   npm run dev
   ```

---

## 13. 今後の拡張予定（MVP後）

| 優先度 | 機能 | 概要 |
|---------|------|------|
| ★★★ | 画像投稿 | S3アップロード対応 |
| ★★☆ | コメント機能 | 投稿に対する返信スレッド |
| ★★☆ | 通知機能 | フォロー／返信／いいね通知 |
| ★☆☆ | プロフィール画面 | ユーザー別タイムライン |

---

## 14. 変更履歴

| 日付 | 作成／更新者 | 内容 |
|------|----------------|------|
| 2025-10-18 | 金沢花男 | MVP版 設計書作成 |

---

💡 **実務的ポイント**
- このドキュメントを `/docs/design.md` に置く  
- API部分は **OpenAPI(Swagger)** に自動変換しても良い  
- ER図・構成図は Mermaidで維持（コードと一緒に管理できる）
