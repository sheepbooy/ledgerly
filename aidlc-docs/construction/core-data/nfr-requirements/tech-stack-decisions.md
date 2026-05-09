# Unit 1: 核心数据层 - 技术栈决策

## 已确定技术栈

| 组件 | 技术选择 | 版本 | 理由 |
|------|---------|------|------|
| 本地数据库 | Drift (SQLite ORM) | ^2.0 | 类型安全、编译时SQL检查、迁移支持 |
| 数据库加密 | SQLCipher | - | 本地数据加密存储 |
| 云端服务 | Supabase | ^2.0 | 开源、基于PostgreSQL、实时同步 |
| 认证 | Supabase Auth | ^2.0 | 内置多种登录方式 |
| 状态管理 | BLoC/Cubit | ^8.0 | 事件驱动、可测试性好 |
| 依赖注入 | get_it | ^7.0 | 轻量级服务定位器 |
| 网络检测 | connectivity_plus | ^5.0 | 网络状态检测 |

## PBT框架选择

| 组件 | 技术选择 | 理由 |
|------|---------|------|
| PBT框架 | fast_check | Dart生态PBT支持、自定义生成器、自动缩小 |

## Supabase配置

### 数据库表结构（PostgreSQL）

```sql
-- 用户表
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE,
  phone TEXT UNIQUE,
  display_name TEXT NOT NULL,
  is_anonymous BOOLEAN DEFAULT true,
  avatar_url TEXT,
  preferred_language TEXT DEFAULT 'zh',
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- 交易记录表
CREATE TABLE transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  amount DECIMAL(12,2) NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('income', 'expense', 'transfer')),
  category_id UUID REFERENCES categories(id),
  account_id UUID REFERENCES accounts(id),
  to_account_id UUID REFERENCES accounts(id),
  merchant TEXT,
  note TEXT,
  tags TEXT[] DEFAULT '{}',
  images TEXT[] DEFAULT '{}',
  location JSONB,
  source TEXT NOT NULL CHECK (source IN ('manual', 'nlp', 'notification')),
  status TEXT NOT NULL DEFAULT 'confirmed' CHECK (status IN ('pending', 'confirmed', 'rejected')),
  audit_note TEXT,
  notification_id UUID,
  user_id UUID NOT NULL REFERENCES users(id),
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- 分类表
CREATE TABLE categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  icon TEXT,
  color TEXT,
  parent_id UUID REFERENCES categories(id),
  type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
  is_default BOOLEAN DEFAULT false,
  sort_order INT DEFAULT 0,
  user_id UUID REFERENCES users(id),
  created_at TIMESTAMPTZ DEFAULT now()
);

-- 账户表
CREATE TABLE accounts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  type TEXT NOT NULL,
  balance DECIMAL(12,2) DEFAULT 0,
  currency TEXT DEFAULT 'CNY',
  icon TEXT,
  color TEXT,
  is_default BOOLEAN DEFAULT false,
  is_archived BOOLEAN DEFAULT false,
  credit_limit DECIMAL(12,2),
  billing_day INT,
  user_id UUID NOT NULL REFERENCES users(id),
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- 预算表
CREATE TABLE budgets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  month TEXT NOT NULL,
  category_id UUID REFERENCES categories(id),
  amount DECIMAL(12,2) NOT NULL,
  user_id UUID NOT NULL REFERENCES users(id),
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(month, category_id, user_id)
);

-- NLP偏好表
CREATE TABLE nlp_preferences (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  keyword TEXT NOT NULL,
  category_id UUID NOT NULL REFERENCES categories(id),
  account_id UUID REFERENCES accounts(id),
  hit_count INT DEFAULT 1,
  user_id UUID NOT NULL REFERENCES users(id),
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(keyword, user_id)
);
```

### 行级安全策略（RLS）

```sql
-- 启用RLS
ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE budgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE nlp_preferences ENABLE ROW LEVEL SECURITY;

-- 用户只能访问自己的数据
CREATE POLICY "Users can view own transactions" ON transactions
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can view own categories" ON categories
  FOR ALL USING (auth.uid() = user_id OR user_id IS NULL);

CREATE POLICY "Users can view own accounts" ON accounts
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can view own budgets" ON budgets
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can view own nlp_preferences" ON nlp_preferences
  FOR ALL USING (auth.uid() = user_id);
```

## Drift本地数据库配置

### 加密配置

```dart
// 使用SQLCipher加密本地数据库
final database = AppDatabase.inMemory(
  // 生产环境使用加密
  // AppDatabase(NativeDatabase.createInBackground(
  //   File('ledgerly.db'),
  //   setup: (db) {
  //     db.execute("PRAGMA key = 'encryption-key'");
  //   },
  // ))
);
```

### 迁移策略

```dart
// Drift迁移配置
@DriftDatabase(tables: [Transactions, Categories, Accounts, Budgets, ...])
class AppDatabase extends _$AppDatabase {
  @override
  int get schemaVersion => 1;
  
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // 版本迁移逻辑
    },
  );
}
```
