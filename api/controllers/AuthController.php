<?php

declare(strict_types=1);

require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../core/SmtpMailer.php';

function normalizeEmail(string $email): string
{
    return strtolower(trim($email));
}

function isValidEmail(string $email): bool
{
    return filter_var($email, FILTER_VALIDATE_EMAIL) !== false;
}

function isValidPassword(string $password): bool
{
    return strlen(trim($password)) >= 6;
}

function tokenHash(string $token): string
{
    return hash('sha256', $token);
}

function userFromRow(array $row): array
{
    $id = (string)($row['id'] ?? '');
    $name = trim((string)($row['nome'] ?? ''));
    $email = normalizeEmail((string)($row['email'] ?? ''));

    return [
        'ok' => true,
        'id' => $id,
        'uid' => $id,
        'nome' => $name,
        'name' => $name,
        'email' => $email,
        'created_at' => (int)($row['created_at'] ?? 0),
    ];
}

function findUserByEmail(PDO $pdo, string $email): ?array
{
    $query = $pdo->prepare(
        'SELECT id, nome, email, password_hash, created_at
         FROM usuarios
         WHERE email = :email
         LIMIT 1'
    );
    $query->execute(['email' => normalizeEmail($email)]);
    $row = $query->fetch();

    return $row ?: null;
}

function findUserByIdentifier(PDO $pdo, string $identifier): ?array
{
    $identifier = trim($identifier);
    if ($identifier === '') {
        return null;
    }

    $query = $pdo->prepare(
        'SELECT id, nome, email, password_hash, created_at
         FROM usuarios
         WHERE id = :identifier
            OR email = :email
         LIMIT 1'
    );
    $query->execute([
        'identifier' => $identifier,
        'email' => normalizeEmail($identifier),
    ]);
    $row = $query->fetch();

    return $row ?: null;
}

function authRegister(PDO $pdo): void
{
    $data = requestBody();
    $nome = trim((string)($data['nome'] ?? $data['name'] ?? ''));
    $email = normalizeEmail((string)($data['email'] ?? ''));
    $password = trim((string)($data['password'] ?? ''));

    if ($nome === '' || !isValidEmail($email) || !isValidPassword($password)) {
        jsonResponse(400, ['message' => 'Dados invalidos']);
    }

    if (findUserByEmail($pdo, $email) !== null) {
        jsonResponse(409, ['message' => 'Email ja cadastrado']);
    }

    $hash = password_hash($password, PASSWORD_BCRYPT);
    $insert = $pdo->prepare(
        'INSERT INTO usuarios (nome, email, password_hash, created_at)
         VALUES (:nome, :email, :password_hash, :created_at)'
    );
    $insert->execute([
        'nome' => $nome,
        'email' => $email,
        'password_hash' => $hash,
        'created_at' => time() * 1000,
    ]);

    $user = findUserByEmail($pdo, $email);
    if ($user === null) {
        jsonResponse(500, ['message' => 'Nao foi possivel criar a conta']);
    }

    jsonResponse(201, userFromRow($user));
}

function authLogin(PDO $pdo): void
{
    $data = requestBody();
    $email = normalizeEmail((string)($data['email'] ?? ''));
    $password = trim((string)($data['password'] ?? ''));

    if (!isValidEmail($email) || $password === '') {
        jsonResponse(400, ['message' => 'Dados invalidos']);
    }

    $user = findUserByEmail($pdo, $email);
    if (
        $user === null ||
        empty($user['password_hash']) ||
        !password_verify($password, (string)$user['password_hash'])
    ) {
        jsonResponse(401, ['message' => 'Email ou senha invalidos']);
    }

    jsonResponse(200, userFromRow($user));
}

function authUserByUid(PDO $pdo, string $identifier): void
{
    $user = findUserByIdentifier($pdo, $identifier);
    if ($user === null) {
        jsonResponse(404, ['message' => 'Usuario nao encontrado']);
    }

    jsonResponse(200, userFromRow($user));
}

function upsertAuthToken(
    PDO $pdo,
    int $userId,
    string $purpose,
    ?string $pendingPasswordHash = null
): string {
    $insert = $pdo->prepare(
        'INSERT INTO auth_tokens (
            user_id,
            purpose,
            token_hash,
            pending_password_hash,
            expires_at,
            created_at
         ) VALUES (
            :user_id,
            :purpose,
            :token_hash,
            :pending_password_hash,
            :expires_at,
            :created_at
         )'
    );

    for ($attempt = 0; $attempt < 10; $attempt++) {
        $token = str_pad((string)random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        try {
            $insert->execute([
                'user_id' => $userId,
                'purpose' => $purpose,
                'token_hash' => tokenHash($token),
                'pending_password_hash' => $pendingPasswordHash,
                'expires_at' => (time() + 1800) * 1000,
                'created_at' => time() * 1000,
            ]);

            return $token;
        } catch (PDOException $exception) {
            if ((int)$exception->getCode() !== 23000) {
                throw $exception;
            }
        }
    }

    throw new RuntimeException('Nao foi possivel gerar o codigo de recuperacao');
}

function consumeAuthToken(
    PDO $pdo,
    string $email,
    string $token,
    string $purpose
): ?array {
    if (!preg_match('/^\d{6}$/', $token)) {
        return null;
    }

    $query = $pdo->prepare(
        'SELECT at.id, at.user_id, at.pending_password_hash, at.expires_at, at.consumed_at
         FROM auth_tokens at
         INNER JOIN usuarios u ON u.id = at.user_id
         WHERE u.email = :email
           AND at.purpose = :purpose
           AND at.token_hash = :token_hash
         LIMIT 1'
    );
    $query->execute([
        'email' => normalizeEmail($email),
        'purpose' => $purpose,
        'token_hash' => tokenHash($token),
    ]);
    $row = $query->fetch();
    if ($row === false) {
        return null;
    }

    if (
        !empty($row['consumed_at']) ||
        (int)($row['expires_at'] ?? 0) < (time() * 1000)
    ) {
        return null;
    }

    return $row;
}

function authResetRequest(PDO $pdo): void
{
    $data = requestBody();
    $email = normalizeEmail((string)($data['email'] ?? ''));
    if (!isValidEmail($email)) {
        jsonResponse(400, ['message' => 'Dados invalidos']);
    }

    $user = findUserByEmail($pdo, $email);
    if ($user === null) {
        jsonResponse(200, ['ok' => true, 'token' => null]);
    }

    $token = upsertAuthToken($pdo, (int)$user['id'], 'reset');
    smtpSendMail(
        (string)$user['email'],
        (string)$user['nome'],
        'Recuperacao de senha',
        buildRecoveryEmailBody((string)$user['nome'], (string)$user['email'], $token)
    );

    jsonResponse(200, ['ok' => true, 'token' => $token]);
}

function authResetConfirm(PDO $pdo): void
{
    $data = requestBody();
    $email = normalizeEmail((string)($data['email'] ?? ''));
    $token = trim((string)($data['token'] ?? ''));
    $novaSenha = trim((string)($data['novaSenha'] ?? ''));

    if (!isValidEmail($email) || $token === '' || !isValidPassword($novaSenha)) {
        jsonResponse(400, ['ok' => false]);
    }

    $tokenRow = consumeAuthToken($pdo, $email, $token, 'reset');
    if ($tokenRow === null) {
        jsonResponse(200, ['ok' => false]);
    }

    $hash = password_hash($novaSenha, PASSWORD_BCRYPT);
    $update = $pdo->prepare(
        'UPDATE usuarios
         SET password_hash = :password_hash
         WHERE id = :id'
    );
    $update->execute([
        'password_hash' => $hash,
        'id' => (int)$tokenRow['user_id'],
    ]);

    $markConsumed = $pdo->prepare(
        'UPDATE auth_tokens
         SET consumed_at = :consumed_at
         WHERE id = :id'
    );
    $markConsumed->execute([
        'consumed_at' => time() * 1000,
        'id' => (int)$tokenRow['id'],
    ]);

    jsonResponse(200, ['ok' => true]);
}

function authChangeRequest(PDO $pdo): void
{
    $data = requestBody();
    $email = normalizeEmail((string)($data['email'] ?? ''));
    $novaSenha = trim((string)($data['novaSenha'] ?? ''));
    if (!isValidEmail($email) || !isValidPassword($novaSenha)) {
        jsonResponse(400, ['ok' => false, 'token' => null]);
    }

    $user = findUserByEmail($pdo, $email);
    if ($user === null) {
        jsonResponse(200, ['ok' => false, 'token' => null]);
    }

    $pendingHash = password_hash($novaSenha, PASSWORD_BCRYPT);
    $token = upsertAuthToken($pdo, (int)$user['id'], 'change', $pendingHash);
    smtpSendMail(
        (string)$user['email'],
        (string)$user['nome'],
        'Confirmacao de troca de senha',
        buildChangeEmailBody((string)$user['nome'], (string)$user['email'], $token)
    );

    jsonResponse(200, ['ok' => true, 'token' => $token]);
}

function authChangeConfirm(PDO $pdo): void
{
    $data = requestBody();
    $email = normalizeEmail((string)($data['email'] ?? ''));
    $token = trim((string)($data['token'] ?? ''));
    if (!isValidEmail($email) || $token === '') {
        jsonResponse(400, ['ok' => false]);
    }

    $tokenRow = consumeAuthToken($pdo, $email, $token, 'change');
    if ($tokenRow === null || empty($tokenRow['pending_password_hash'])) {
        jsonResponse(200, ['ok' => false]);
    }

    $update = $pdo->prepare(
        'UPDATE usuarios
         SET password_hash = :password_hash
         WHERE id = :id'
    );
    $update->execute([
        'password_hash' => (string)$tokenRow['pending_password_hash'],
        'id' => (int)$tokenRow['user_id'],
    ]);

    $markConsumed = $pdo->prepare(
        'UPDATE auth_tokens
         SET consumed_at = :consumed_at
         WHERE id = :id'
    );
    $markConsumed->execute([
        'consumed_at' => time() * 1000,
        'id' => (int)$tokenRow['id'],
    ]);

    jsonResponse(200, ['ok' => true]);
}
