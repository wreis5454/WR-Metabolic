<?php

declare(strict_types=1);

/**
 * Migration script for the API database.
 * It creates the relational tables and upgrades older installations in place.
 */

require_once __DIR__ . '/config/env.php';
require_once __DIR__ . '/config/database.php';

loadEnv(__DIR__ . '/.env');

function columnExists(PDO $pdo, string $table, string $column): bool
{
    $query = $pdo->prepare(
        'SELECT COUNT(*)
         FROM information_schema.COLUMNS
         WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = :table_name
           AND COLUMN_NAME = :column_name'
    );
    $query->execute([
        'table_name' => $table,
        'column_name' => $column,
    ]);

    return (int)$query->fetchColumn() > 0;
}

function indexExists(PDO $pdo, string $table, string $index): bool
{
    $query = $pdo->prepare(
        'SELECT COUNT(*)
         FROM information_schema.STATISTICS
         WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = :table_name
           AND INDEX_NAME = :index_name'
    );
    $query->execute([
        'table_name' => $table,
        'index_name' => $index,
    ]);

    return (int)$query->fetchColumn() > 0;
}

function foreignKeyExists(PDO $pdo, string $table, string $constraint): bool
{
    $query = $pdo->prepare(
        'SELECT COUNT(*)
         FROM information_schema.TABLE_CONSTRAINTS
         WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = :table_name
           AND CONSTRAINT_NAME = :constraint_name
           AND CONSTRAINT_TYPE = "FOREIGN KEY"'
    );
    $query->execute([
        'table_name' => $table,
        'constraint_name' => $constraint,
    ]);

    return (int)$query->fetchColumn() > 0;
}

function ensureColumn(PDO $pdo, string $table, string $definition): void
{
    [$columnName] = explode(' ', trim($definition), 2);
    if (!columnExists($pdo, $table, $columnName)) {
        $pdo->exec("ALTER TABLE {$table} ADD COLUMN {$definition}");
    }
}

echo "Conectando ao banco...\n";
$pdo = db();

echo "Criando tabela usuarios...\n";
$pdo->exec(
    'CREATE TABLE IF NOT EXISTS usuarios (
        id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        nome VARCHAR(190) NOT NULL,
        email VARCHAR(190) NOT NULL UNIQUE,
        password_hash VARCHAR(255) NULL,
        created_at BIGINT NOT NULL,
        updated_at BIGINT NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
);

echo "Criando tabela auth_tokens...\n";
$pdo->exec(
    'CREATE TABLE IF NOT EXISTS auth_tokens (
        id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        user_id BIGINT UNSIGNED NOT NULL,
        purpose ENUM("reset", "change") NOT NULL,
        token_hash VARCHAR(64) NOT NULL,
        pending_password_hash VARCHAR(255) NULL,
        expires_at BIGINT NOT NULL,
        consumed_at BIGINT NULL,
        created_at BIGINT NOT NULL,
        CONSTRAINT fk_auth_tokens_user
            FOREIGN KEY (user_id) REFERENCES usuarios (id)
            ON DELETE CASCADE
            ON UPDATE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
);

echo "Criando tabela historico...\n";
$pdo->exec(
    'CREATE TABLE IF NOT EXISTS historico (
        id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        user_id BIGINT UNSIGNED NULL,
        user_uid VARCHAR(190) NULL,
        user_email VARCHAR(190) NULL,
        peso DOUBLE NOT NULL,
        altura DOUBLE NOT NULL,
        idade INT NOT NULL,
        genero VARCHAR(32) NOT NULL,
        resultado DOUBLE NOT NULL,
        fator_atividade DOUBLE NULL,
        tmb DOUBLE NULL,
        tdee DOUBLE NULL,
        deficit_diario DOUBLE NULL,
        meta_calorica_diaria DOUBLE NULL,
        meta_perda_semanal_kg DOUBLE NULL,
        agua_ml_dia DOUBLE NULL,
        exercicio_minutos_semanais INT NULL,
        treino_forca_dias INT NULL,
        proteina_gramas_dia DOUBLE NULL,
        gordura_gramas_dia DOUBLE NULL,
        carboidratos_gramas_dia DOUBLE NULL,
        alerta TEXT NULL,
        orientacoes TEXT NULL,
        plano_json LONGTEXT NULL,
        criado_em BIGINT NOT NULL,
        atualizado_em BIGINT NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
);

echo "Garantindo colunas e relacoes...\n";
ensureColumn($pdo, 'usuarios', 'password_hash VARCHAR(255) NULL');
ensureColumn($pdo, 'usuarios', 'updated_at BIGINT NULL');
ensureColumn($pdo, 'historico', 'user_id BIGINT UNSIGNED NULL');
ensureColumn($pdo, 'historico', 'fator_atividade DOUBLE NULL');
ensureColumn($pdo, 'historico', 'tmb DOUBLE NULL');
ensureColumn($pdo, 'historico', 'tdee DOUBLE NULL');
ensureColumn($pdo, 'historico', 'deficit_diario DOUBLE NULL');
ensureColumn($pdo, 'historico', 'meta_calorica_diaria DOUBLE NULL');
ensureColumn($pdo, 'historico', 'meta_perda_semanal_kg DOUBLE NULL');
ensureColumn($pdo, 'historico', 'agua_ml_dia DOUBLE NULL');
ensureColumn($pdo, 'historico', 'exercicio_minutos_semanais INT NULL');
ensureColumn($pdo, 'historico', 'treino_forca_dias INT NULL');
ensureColumn($pdo, 'historico', 'proteina_gramas_dia DOUBLE NULL');
ensureColumn($pdo, 'historico', 'gordura_gramas_dia DOUBLE NULL');
ensureColumn($pdo, 'historico', 'carboidratos_gramas_dia DOUBLE NULL');
ensureColumn($pdo, 'historico', 'alerta TEXT NULL');
ensureColumn($pdo, 'historico', 'orientacoes TEXT NULL');
ensureColumn($pdo, 'historico', 'plano_json LONGTEXT NULL');
ensureColumn($pdo, 'historico', 'atualizado_em BIGINT NULL');

if (!indexExists($pdo, 'historico', 'idx_historico_user_id')) {
    $pdo->exec('CREATE INDEX idx_historico_user_id ON historico (user_id)');
}

if (!indexExists($pdo, 'historico', 'idx_historico_user_email')) {
    $pdo->exec('CREATE INDEX idx_historico_user_email ON historico (user_email)');
}

if (!indexExists($pdo, 'historico', 'idx_historico_user_uid')) {
    $pdo->exec('CREATE INDEX idx_historico_user_uid ON historico (user_uid)');
}

if (!indexExists($pdo, 'historico', 'idx_historico_atualizado_em')) {
    $pdo->exec('CREATE INDEX idx_historico_atualizado_em ON historico (atualizado_em)');
}

if (!indexExists($pdo, 'auth_tokens', 'idx_auth_tokens_user_id')) {
    $pdo->exec('CREATE INDEX idx_auth_tokens_user_id ON auth_tokens (user_id)');
}

if (!indexExists($pdo, 'auth_tokens', 'idx_auth_tokens_purpose')) {
    $pdo->exec('CREATE INDEX idx_auth_tokens_purpose ON auth_tokens (purpose)');
}

if (!indexExists($pdo, 'auth_tokens', 'idx_auth_tokens_token_hash')) {
    $pdo->exec('CREATE UNIQUE INDEX idx_auth_tokens_token_hash ON auth_tokens (token_hash)');
}

if (!foreignKeyExists($pdo, 'auth_tokens', 'fk_auth_tokens_user')) {
    $pdo->exec(
        'ALTER TABLE auth_tokens
         ADD CONSTRAINT fk_auth_tokens_user
         FOREIGN KEY (user_id) REFERENCES usuarios (id)
         ON DELETE CASCADE
         ON UPDATE CASCADE'
    );
}

if (!foreignKeyExists($pdo, 'historico', 'fk_historico_user')) {
    $pdo->exec(
        'ALTER TABLE historico
         ADD CONSTRAINT fk_historico_user
         FOREIGN KEY (user_id) REFERENCES usuarios (id)
         ON DELETE SET NULL
         ON UPDATE CASCADE'
    );
}

echo "Migracao concluida com sucesso!\n";
