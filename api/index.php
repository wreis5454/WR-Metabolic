<?php

declare(strict_types=1);

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

require_once __DIR__ . '/config/env.php';
require_once __DIR__ . '/config/database.php';
require_once __DIR__ . '/core/Response.php';
require_once __DIR__ . '/core/SmtpMailer.php';
require_once __DIR__ . '/controllers/AuthController.php';
require_once __DIR__ . '/controllers/TmbController.php';

loadEnv(__DIR__ . '/.env');

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
$path = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?? '/';
$scriptDir = rtrim(str_replace('\\', '/', dirname($_SERVER['SCRIPT_NAME'] ?? '')), '/');
if ($scriptDir !== '' && $scriptDir !== '/' && str_starts_with($path, $scriptDir)) {
    $path = substr($path, strlen($scriptDir));
}
$path = rtrim($path, '/');
if ($path === '') {
    $path = '/';
}

try {
    $pdo = db();

    if ($method === 'GET' && $path === '/health') {
        jsonResponse(200, ['ok' => true]);
    }

    if ($method === 'POST' && $path === '/auth/register') {
        authRegister($pdo);
    }

    if ($method === 'GET' && preg_match('#^/auth/user/(.+)$#', $path, $matches) === 1) {
        authUserByUid($pdo, urldecode($matches[1]));
    }

    if ($method === 'POST' && $path === '/auth/login') {
        authLogin($pdo);
    }

    if ($method === 'POST' && $path === '/auth/password/reset-request') {
        authResetRequest($pdo);
    }

    if ($method === 'POST' && $path === '/auth/password/reset-confirm') {
        authResetConfirm($pdo);
    }

    if ($method === 'POST' && $path === '/auth/password/change-request') {
        authChangeRequest($pdo);
    }

    if ($method === 'POST' && $path === '/auth/password/change-confirm') {
        authChangeConfirm($pdo);
    }

    if ($method === 'POST' && $path === '/tmb') {
        tmbSave($pdo);
    }

    if ($method === 'GET' && preg_match('#^/tmb/(.+)$#', $path, $matches) === 1) {
        tmbHistory($pdo, urldecode($matches[1]));
    }

    if ($method === 'PUT' && preg_match('#^/tmb/history/(\d+)$#', $path, $matches) === 1) {
        tmbUpdate($pdo, $matches[1]);
    }

    if ($method === 'DELETE' && preg_match('#^/tmb/history/(\d+)$#', $path, $matches) === 1) {
        tmbDelete($pdo, $matches[1]);
    }

    jsonResponse(404, ['message' => 'Rota nao encontrada']);
} catch (Throwable $error) {
    jsonResponse(500, ['message' => 'Erro interno', 'detail' => $error->getMessage()]);
}
