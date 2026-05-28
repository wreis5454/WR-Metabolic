<?php

declare(strict_types=1);

require_once __DIR__ . '/../core/Response.php';

function tmbNormalizeEmail(string $email): string
{
    return strtolower(trim($email));
}

function tmbJsonEncodeMixed(mixed $value): ?string
{
    if ($value === null) {
        return null;
    }

    if (is_string($value)) {
        return $value;
    }

    return json_encode($value, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES) ?: null;
}

function tmbValidHistoryPayload(array $payload): bool
{
    return is_finite($payload['resultado'])
        && $payload['peso'] >= 20
        && $payload['peso'] <= 350
        && $payload['altura'] >= 80
        && $payload['altura'] <= 250
        && $payload['idade'] >= 10
        && $payload['idade'] <= 120
        && in_array($payload['genero'], ['Masculino', 'Feminino'], true);
}

function tmbColumnExists(PDO $pdo, string $table, string $column): bool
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

function tmbEnsureHistoryColumn(PDO $pdo, string $definition): void
{
    [$columnName] = explode(' ', trim($definition), 2);
    if (!tmbColumnExists($pdo, 'historico', $columnName)) {
        $pdo->exec("ALTER TABLE historico ADD COLUMN {$definition}");
    }
}

function tmbHistoryColumnDefinitions(): array
{
    return [
        'user_id BIGINT UNSIGNED NULL',
        'user_uid VARCHAR(190) NULL',
        'user_email VARCHAR(190) NULL',
        'fator_atividade DOUBLE NULL',
        'tmb DOUBLE NULL',
        'tdee DOUBLE NULL',
        'deficit_diario DOUBLE NULL',
        'meta_calorica_diaria DOUBLE NULL',
        'meta_perda_semanal_kg DOUBLE NULL',
        'agua_ml_dia DOUBLE NULL',
        'exercicio_minutos_semanais INT NULL',
        'treino_forca_dias INT NULL',
        'proteina_gramas_dia DOUBLE NULL',
        'gordura_gramas_dia DOUBLE NULL',
        'carboidratos_gramas_dia DOUBLE NULL',
        'alerta TEXT NULL',
        'orientacoes TEXT NULL',
        'plano_json LONGTEXT NULL',
        'atualizado_em BIGINT NULL',
    ];
}

function tmbEnsureHistoryPlanColumns(PDO $pdo): void
{
    foreach (tmbHistoryColumnDefinitions() as $definition) {
        tmbEnsureHistoryColumn($pdo, $definition);
    }
}

function tmbHistorySelect(PDO $pdo, string $column, string $fallbackSql): string
{
    if (tmbColumnExists($pdo, 'historico', $column)) {
        return "h.{$column}";
    }

    return "{$fallbackSql} AS {$column}";
}

function tmbHistorySelectColumns(PDO $pdo): array
{
    $fallbackByColumn = [
        'user_id' => 'NULL',
        'user_uid' => 'NULL',
        'user_email' => 'NULL',
        'fator_atividade' => 'NULL',
        'tmb' => 'h.resultado',
        'tdee' => '0',
        'deficit_diario' => '0',
        'meta_calorica_diaria' => 'h.resultado',
        'meta_perda_semanal_kg' => '0',
        'agua_ml_dia' => '0',
        'exercicio_minutos_semanais' => '0',
        'treino_forca_dias' => '0',
        'proteina_gramas_dia' => '0',
        'gordura_gramas_dia' => '0',
        'carboidratos_gramas_dia' => '0',
        'alerta' => "''",
        'orientacoes' => "''",
        'plano_json' => 'NULL',
        'atualizado_em' => 'NULL',
    ];

    $columns = [
        'h.id',
        'h.peso',
        'h.altura',
        'h.idade',
        'h.genero',
        'h.resultado',
        'h.criado_em',
    ];

    foreach ($fallbackByColumn as $column => $fallbackSql) {
        $columns[] = tmbHistorySelect($pdo, $column, $fallbackSql);
    }

    return $columns;
}

function tmbHistoryUserWhere(PDO $pdo, array $user): array
{
    $where = [];
    $params = [];

    if (tmbColumnExists($pdo, 'historico', 'user_id')) {
        $where[] = 'h.user_id = :user_id';
        $params['user_id'] = (int)$user['id'];
    }
    if (tmbColumnExists($pdo, 'historico', 'user_email')) {
        $where[] = 'h.user_email = :email';
        $params['email'] = tmbNormalizeEmail((string)$user['email']);
    }
    if (tmbColumnExists($pdo, 'historico', 'user_uid')) {
        $where[] = 'h.user_uid = :legacy_uid';
        $params['legacy_uid'] = (string)$user['id'];
    }

    return [$where, $params];
}

function resolveUserForHistory(PDO $pdo, string $identifier): ?array
{
    $identifier = trim($identifier);
    if ($identifier === '') {
        return null;
    }

    $query = $pdo->prepare(
        'SELECT id, nome, email, created_at
         FROM usuarios
         WHERE id = :identifier
            OR email = :email
         LIMIT 1'
    );
    $query->execute([
        'identifier' => $identifier,
        'email' => tmbNormalizeEmail($identifier),
    ]);
    $user = $query->fetch();

    return $user ?: null;
}

function tmbFetchHistoryById(PDO $pdo, int $id): ?array
{
    $query = $pdo->prepare('SELECT * FROM historico WHERE id = :id LIMIT 1');
    $query->execute(['id' => $id]);
    $row = $query->fetch();

    return $row ?: null;
}

function tmbHistoryMatchesUser(array $history, array $user): bool
{
    $historyEmail = tmbNormalizeEmail((string)($history['user_email'] ?? ''));
    $userEmail = tmbNormalizeEmail((string)($user['email'] ?? ''));
    $historyUserId = (int)($history['user_id'] ?? 0);
    $historyUid = trim((string)($history['user_uid'] ?? ''));
    $userId = (string)($user['id'] ?? '');

    return $historyUserId === (int)($user['id'] ?? 0)
        || ($historyEmail !== '' && $historyEmail === $userEmail)
        || ($userId !== '' && $historyUid === $userId);
}

function tmbNormalizeHistoryPayload(array $data, array $fallback = []): array
{
    $merged = array_merge($fallback, $data);
    $planoJson = $merged['plano_json'] ?? null;

    $planoJson = tmbJsonEncodeMixed($planoJson);
    $orientacoes = $merged['orientacoes'] ?? '';

    return [
        'peso' => (float)($merged['peso'] ?? 0),
        'altura' => (float)($merged['altura'] ?? 0),
        'idade' => (int)($merged['idade'] ?? 0),
        'genero' => trim((string)($merged['genero'] ?? '')),
        'resultado' => (float)($merged['resultado'] ?? 0),
        'fator_atividade' => (float)($merged['fator_atividade'] ?? 0),
        'tmb' => (float)($merged['tmb'] ?? ($merged['resultado'] ?? 0)),
        'tdee' => (float)($merged['tdee'] ?? 0),
        'deficit_diario' => (float)($merged['deficit_diario'] ?? 0),
        'meta_calorica_diaria' => (float)($merged['meta_calorica_diaria'] ?? 0),
        'meta_perda_semanal_kg' => (float)($merged['meta_perda_semanal_kg'] ?? 0),
        'agua_ml_dia' => (float)($merged['agua_ml_dia'] ?? 0),
        'exercicio_minutos_semanais' => (int)($merged['exercicio_minutos_semanais'] ?? 0),
        'treino_forca_dias' => (int)($merged['treino_forca_dias'] ?? 0),
        'proteina_gramas_dia' => (float)($merged['proteina_gramas_dia'] ?? 0),
        'gordura_gramas_dia' => (float)($merged['gordura_gramas_dia'] ?? 0),
        'carboidratos_gramas_dia' => (float)($merged['carboidratos_gramas_dia'] ?? 0),
        'alerta' => trim((string)($merged['alerta'] ?? '')),
        'orientacoes' => tmbJsonEncodeMixed($orientacoes) ?? '',
        'plano_json' => $planoJson,
    ];
}

function tmbSave(PDO $pdo): void
{
    tmbEnsureHistoryPlanColumns($pdo);

    $data = requestBody();
    $identifier = trim((string)($data['user_uid'] ?? $data['uid'] ?? $data['email'] ?? ''));
    $email = tmbNormalizeEmail((string)($data['user_email'] ?? $data['email'] ?? ''));

    $user = resolveUserForHistory($pdo, $identifier !== '' ? $identifier : $email);
    if ($user === null) {
        jsonResponse(404, ['message' => 'Usuario nao encontrado']);
    }

    $payload = tmbNormalizeHistoryPayload($data);
    if (!tmbValidHistoryPayload($payload)) {
        jsonResponse(400, ['message' => 'Dados invalidos']);
    }

    $insert = $pdo->prepare(
        'INSERT INTO historico (
            user_id,
            user_uid,
            user_email,
            peso,
            altura,
            idade,
            genero,
            resultado,
            fator_atividade,
            tmb,
            tdee,
            deficit_diario,
            meta_calorica_diaria,
            meta_perda_semanal_kg,
            agua_ml_dia,
            exercicio_minutos_semanais,
            treino_forca_dias,
            proteina_gramas_dia,
            gordura_gramas_dia,
            carboidratos_gramas_dia,
            alerta,
            orientacoes,
            plano_json,
            criado_em
         ) VALUES (
            :user_id,
            :user_uid,
            :user_email,
            :peso,
            :altura,
            :idade,
            :genero,
            :resultado,
            :fator_atividade,
            :tmb,
            :tdee,
            :deficit_diario,
            :meta_calorica_diaria,
            :meta_perda_semanal_kg,
            :agua_ml_dia,
            :exercicio_minutos_semanais,
            :treino_forca_dias,
            :proteina_gramas_dia,
            :gordura_gramas_dia,
            :carboidratos_gramas_dia,
            :alerta,
            :orientacoes,
            :plano_json,
            :criado_em
         )'
    );
    $insert->execute([
        'user_id' => (int)$user['id'],
        'user_uid' => (string)$user['id'],
        'user_email' => tmbNormalizeEmail((string)$user['email']),
        'peso' => $payload['peso'],
        'altura' => $payload['altura'],
        'idade' => $payload['idade'],
        'genero' => $payload['genero'],
        'resultado' => $payload['resultado'],
        'fator_atividade' => $payload['fator_atividade'],
        'tmb' => $payload['tmb'],
        'tdee' => $payload['tdee'],
        'deficit_diario' => $payload['deficit_diario'],
        'meta_calorica_diaria' => $payload['meta_calorica_diaria'],
        'meta_perda_semanal_kg' => $payload['meta_perda_semanal_kg'],
        'agua_ml_dia' => $payload['agua_ml_dia'],
        'exercicio_minutos_semanais' => $payload['exercicio_minutos_semanais'],
        'treino_forca_dias' => $payload['treino_forca_dias'],
        'proteina_gramas_dia' => $payload['proteina_gramas_dia'],
        'gordura_gramas_dia' => $payload['gordura_gramas_dia'],
        'carboidratos_gramas_dia' => $payload['carboidratos_gramas_dia'],
        'alerta' => $payload['alerta'],
        'orientacoes' => $payload['orientacoes'],
        'plano_json' => $payload['plano_json'],
        'criado_em' => time() * 1000,
    ]);

    jsonResponse(201, ['ok' => true]);
}

function tmbHistory(PDO $pdo, string $identifier): void
{
    tmbEnsureHistoryPlanColumns($pdo);

    $user = resolveUserForHistory($pdo, $identifier);
    if ($user === null) {
        jsonResponse(200, []);
    }

    $columns = tmbHistorySelectColumns($pdo);
    [$where, $params] = tmbHistoryUserWhere($pdo, $user);
    if ($where === []) {
        jsonResponse(200, []);
    }

    $query = $pdo->prepare(
        'SELECT ' . implode(', ', $columns) . '
         FROM historico h
         WHERE ' . implode(' OR ', $where) . '
         ORDER BY h.id DESC'
    );
    $query->execute($params);
    $rows = $query->fetchAll();

    jsonResponse(200, $rows ?: []);
}

function tmbUpdate(PDO $pdo, string $id): void
{
    tmbEnsureHistoryPlanColumns($pdo);

    $historyId = (int)$id;
    if ($historyId <= 0) {
        jsonResponse(400, ['message' => 'Historico invalido']);
    }

    $existing = tmbFetchHistoryById($pdo, $historyId);
    if ($existing === null) {
        jsonResponse(404, ['message' => 'Historico nao encontrado']);
    }

    $data = requestBody();
    $identifier = trim((string)($data['user_uid'] ?? $data['uid'] ?? $data['email'] ?? $data['user_email'] ?? ''));
    $email = tmbNormalizeEmail((string)($data['user_email'] ?? $data['email'] ?? $existing['user_email'] ?? ''));
    $user = resolveUserForHistory($pdo, $identifier !== '' ? $identifier : $email);
    if ($user === null) {
        jsonResponse(404, ['message' => 'Usuario nao encontrado']);
    }

    if (!tmbHistoryMatchesUser($existing, $user)) {
        jsonResponse(404, ['message' => 'Historico nao encontrado']);
    }

    $payload = tmbNormalizeHistoryPayload($data, $existing);
    if (!tmbValidHistoryPayload($payload)) {
        jsonResponse(400, ['message' => 'Dados invalidos']);
    }

    $update = $pdo->prepare(
        'UPDATE historico SET
            user_id = :user_id,
            user_uid = :user_uid,
            user_email = :user_email,
            peso = :peso,
            altura = :altura,
            idade = :idade,
            genero = :genero,
            resultado = :resultado,
            fator_atividade = :fator_atividade,
            tmb = :tmb,
            tdee = :tdee,
            deficit_diario = :deficit_diario,
            meta_calorica_diaria = :meta_calorica_diaria,
            meta_perda_semanal_kg = :meta_perda_semanal_kg,
            agua_ml_dia = :agua_ml_dia,
            exercicio_minutos_semanais = :exercicio_minutos_semanais,
            treino_forca_dias = :treino_forca_dias,
            proteina_gramas_dia = :proteina_gramas_dia,
            gordura_gramas_dia = :gordura_gramas_dia,
            carboidratos_gramas_dia = :carboidratos_gramas_dia,
            alerta = :alerta,
            orientacoes = :orientacoes,
            plano_json = :plano_json,
            atualizado_em = :atualizado_em
         WHERE id = :id'
    );
    $update->execute([
        'user_id' => (int)$user['id'],
        'user_uid' => (string)$user['id'],
        'user_email' => tmbNormalizeEmail((string)$user['email']),
        'peso' => $payload['peso'],
        'altura' => $payload['altura'],
        'idade' => $payload['idade'],
        'genero' => $payload['genero'],
        'resultado' => $payload['resultado'],
        'fator_atividade' => $payload['fator_atividade'],
        'tmb' => $payload['tmb'],
        'tdee' => $payload['tdee'],
        'deficit_diario' => $payload['deficit_diario'],
        'meta_calorica_diaria' => $payload['meta_calorica_diaria'],
        'meta_perda_semanal_kg' => $payload['meta_perda_semanal_kg'],
        'agua_ml_dia' => $payload['agua_ml_dia'],
        'exercicio_minutos_semanais' => $payload['exercicio_minutos_semanais'],
        'treino_forca_dias' => $payload['treino_forca_dias'],
        'proteina_gramas_dia' => $payload['proteina_gramas_dia'],
        'gordura_gramas_dia' => $payload['gordura_gramas_dia'],
        'carboidratos_gramas_dia' => $payload['carboidratos_gramas_dia'],
        'alerta' => $payload['alerta'],
        'orientacoes' => $payload['orientacoes'],
        'plano_json' => $payload['plano_json'],
        'atualizado_em' => time() * 1000,
        'id' => $historyId,
    ]);

    jsonResponse(200, ['ok' => true]);
}

function tmbDelete(PDO $pdo, string $id): void
{
    $historyId = (int)$id;
    if ($historyId <= 0) {
        jsonResponse(400, ['message' => 'Historico invalido']);
    }

    $existing = tmbFetchHistoryById($pdo, $historyId);
    if ($existing === null) {
        jsonResponse(404, ['message' => 'Historico nao encontrado']);
    }

    $data = requestBody();
    $identifier = trim((string)($data['user_uid'] ?? $data['uid'] ?? $data['email'] ?? $data['user_email'] ?? ''));
    $email = tmbNormalizeEmail((string)($data['user_email'] ?? $data['email'] ?? $existing['user_email'] ?? ''));
    $user = resolveUserForHistory($pdo, $identifier !== '' ? $identifier : $email);
    if ($user === null) {
        jsonResponse(404, ['message' => 'Usuario nao encontrado']);
    }

    if (!tmbHistoryMatchesUser($existing, $user)) {
        jsonResponse(404, ['message' => 'Historico nao encontrado']);
    }

    $delete = $pdo->prepare('DELETE FROM historico WHERE id = :id');
    $delete->execute(['id' => $historyId]);

    jsonResponse(200, ['ok' => true]);
}
